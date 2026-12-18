import BigMilkTuneCore
import SwiftUI
#if os(iOS)
import UIKit
#endif

struct TunerView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel
    let isActiveTab: Bool

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showTuningSheet = false
    @State private var lastHapticTime: TimeInterval = 0
    @State private var wasInTune = false

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var pitchMatch: PitchMatch? {
        viewModel.currentPitchMatch
    }

    private var clampedCents: Double {
        guard let match = pitchMatch else { return 0.0 }
        return min(50.0, max(-50.0, match.centsOff))
    }

    private var statusColor: Color {
        guard let match = pitchMatch else { return BigMilkColors.textSecondary }
        if match.isInTune { return BigMilkColors.tuneGreen }
        if abs(match.centsOff) <= 18.0 { return BigMilkColors.tuneAmber }
        return BigMilkColors.tuneRed
    }

    private var cueText: String {
        switch viewModel.micPermission {
        case .undetermined, .denied:
            return "Microphone required"
        case .granted:
            if let err = viewModel.tunerAudioReading.error {
                return err
            }
            guard let match = pitchMatch else {
                return "Pluck a string"
            }
            if match.isInTune {
                return "IN TUNE ✓"
            }
            let rounded = Int(match.centsOff.rounded())
            if match.centsOff < 0 {
                return "▲ Tune up (\(rounded)¢)"
            } else {
                return "▼ Tune down (+\(rounded)¢)"
            }
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [BigMilkColors.backgroundTopGlow, BigMilkColors.background],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: isRegularWidth ? 26 : 16) {
                    headerSection
                    instrumentStrip
                    arcGaugeSection
                    stringStripCard
                }
                .frame(maxWidth: isRegularWidth ? 720 : .infinity)
                .padding(.vertical, isRegularWidth ? 20 : 12)
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            viewModel.refreshMicPermission()
            if isActiveTab && viewModel.micPermission == .granted {
                viewModel.startTuner()
            }
        }
        .onDisappear {
            viewModel.stopTuner()
        }
        .onChange(of: isActiveTab) { active in
            if active {
                viewModel.refreshMicPermission()
                if viewModel.micPermission == .granted {
                    viewModel.startTuner()
                }
            } else {
                viewModel.stopTuner()
            }
        }
        .onChange(of: pitchMatch?.isInTune) { newValue in
            let inTuneNow = newValue == true
            let now = Date().timeIntervalSince1970
            if inTuneNow && !wasInTune && now - lastHapticTime > 1.2 {
                viewModel.triggerInTuneHaptic()
                lastHapticTime = now
            }
            wasInTune = inTuneNow
        }
        .sheet(isPresented: $showTuningSheet) {
            InstrumentTuningSheet(
                selectedTuning: viewModel.selectedTuning,
                onSelectTuning: { tuning in
                    viewModel.selectTuning(tuning)
                    showTuningSheet = false
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                Image("GuitarBadge")
                    .resizable()
                    .scaledToFill()
                    .frame(width: isRegularWidth ? 42 : 36, height: isRegularWidth ? 42 : 36)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(BigMilkColors.candyAppleRed, lineWidth: 1.5))

                VStack(alignment: .leading, spacing: 2) {
                    Text("BigMilkTune")
                        .font(.system(size: isRegularWidth ? 20 : 17, weight: .bold))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .lineLimit(1)
                    Text(viewModel.selectedInstrument.displayName)
                        .font(.system(size: isRegularWidth ? 14 : 12, weight: .medium))
                        .foregroundColor(BigMilkColors.mapleWarm)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            Button {
                showTuningSheet = true
            } label: {
                HStack(spacing: 5) {
                    Text(viewModel.selectedTuning.name)
                        .font(.system(size: isRegularWidth ? 14 : 12.5, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(BigMilkColors.mapleWarm)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(BigMilkColors.surfaceDark)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - 1-Tap Instrument Switcher

    private var instrumentStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TuningPresets.instruments) { instrument in
                        let isSelected = instrument == viewModel.selectedInstrument
                        Button {
                            viewModel.selectInstrument(instrument)
                        } label: {
                            Text(instrument.displayName)
                                .font(.system(size: isRegularWidth ? 13.5 : 12.5, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .white : BigMilkColors.textSecondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(isSelected ? BigMilkColors.candyAppleRed : BigMilkColors.surfaceDark)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(
                                        isSelected ? BigMilkColors.candyAppleRed : BigMilkColors.borderSubtle,
                                        lineWidth: 1
                                    )
                                )
                        }
                        .buttonStyle(.plain)
                        .id(instrument.id)
                    }
                }
                .padding(.horizontal, 20)
            }
            .onChange(of: viewModel.selectedInstrument) { inst in
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(inst.id, anchor: .center)
                }
            }
        }
    }

    // MARK: - Studio Arc Gauge & Note Readout

    private var arcGaugeSection: some View {
        let gaugeHeight: CGFloat = isRegularWidth ? 320 : 262

        return ZStack {
            StudioArcGaugeView(
                cents: clampedCents,
                hasSignal: pitchMatch != nil,
                accentColor: statusColor
            )
            .frame(height: gaugeHeight)
            .animation(.spring(response: 0.28, dampingFraction: 0.85), value: clampedCents)

            VStack(spacing: 10) {
                Text(cueText)
                    .font(.system(size: isRegularWidth ? 15 : 13, weight: .bold))
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(pitchMatch != nil ? 0.16 : 0.08))
                    .clipShape(Capsule())

                if viewModel.micPermission != .granted {
                    micPermissionButton
                } else {
                    noteReadout
                }
            }
            .padding(.top, isRegularWidth ? 72 : 54)
        }
        .padding(.horizontal, 20)
    }

    private var micPermissionButton: some View {
        Button {
            if viewModel.micPermission == .denied {
                #if os(iOS)
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                #endif
            } else {
                viewModel.requestMicPermissionAndStart()
            }
        } label: {
            Label(
                viewModel.micPermission == .denied ? "Open Microphone Settings" : "Allow Microphone",
                systemImage: "mic.fill"
            )
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(BigMilkColors.candyAppleRed)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.top, 8)
    }

    private var noteReadout: some View {
        let displayNote = pitchMatch?.targetNoteName ?? viewModel.lockedString?.noteName ?? "--"
        let displayOctave = pitchMatch?.targetOctave ?? viewModel.lockedString?.octave

        let freqText: String
        if let match = pitchMatch {
            freqText = String(format: "%.1f Hz  (Target %.1f Hz)", match.detectedHz, match.targetHz)
        } else if let locked = viewModel.lockedString {
            freqText = String(format: "Target: %.1f Hz", locked.frequencyHz)
        } else if viewModel.selectedTuning.isChromatic {
            freqText = "Chromatic · All 12 notes"
        } else {
            freqText = "Tap any string to hear reference tone"
        }

        return VStack(spacing: 6) {
            HStack(alignment: .top, spacing: 4) {
                Text(displayNote)
                    .font(.system(size: isRegularWidth ? 92 : 76, weight: .heavy, design: .rounded))
                    .foregroundColor(pitchMatch != nil ? statusColor : BigMilkColors.textPrimary)

                if let oct = displayOctave {
                    Text("\(oct)")
                        .font(.system(size: isRegularWidth ? 30 : 24, weight: .bold, design: .rounded))
                        .foregroundColor(BigMilkColors.textSecondary)
                        .padding(.top, isRegularWidth ? 14 : 10)
                }
            }

            Text(freqText)
                .font(.system(size: isRegularWidth ? 15 : 13))
                .foregroundColor(BigMilkColors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - String Strip Card

    private var stringStripCard: some View {
        let strings = viewModel.selectedTuning.strings
        let circleSize: CGFloat = {
            if isRegularWidth { return strings.count >= 7 ? 54 : 62 }
            return strings.count >= 7 ? 38 : 45
        }()

        return VStack(spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 13))
                        .foregroundColor(BigMilkColors.candyAppleRed)
                    Text(
                        viewModel.selectedTuning.isChromatic
                            ? "Chromatic Mode"
                            : "\(viewModel.selectedInstrument.subtitle) · Tap for Tone"
                    )
                    .font(.system(size: isRegularWidth ? 14 : 12, weight: .medium))
                    .foregroundColor(BigMilkColors.textSecondary)
                }

                Spacer()

                if viewModel.lockedString != nil {
                    Button {
                        viewModel.clearLockedString()
                    } label: {
                        Text("Auto ×")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(BigMilkColors.mapleWarm)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(BigMilkColors.surfaceElevated)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(BigMilkColors.mapleWarm, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !viewModel.selectedTuning.isChromatic && !strings.isEmpty {
                HStack(spacing: 0) {
                    ForEach(strings) { str in
                        let isDetected = pitchMatch?.matchedString?.number == str.number
                        let isLocked = viewModel.lockedString?.number == str.number
                        let isInTune = isDetected && (pitchMatch?.isInTune == true)

                        let bgColor: Color = {
                            if isInTune { return BigMilkColors.tuneGreen }
                            if isDetected { return BigMilkColors.candyAppleRed }
                            if isLocked { return BigMilkColors.surfaceElevated }
                            return BigMilkColors.background
                        }()

                        let borderColor: Color = {
                            if isLocked { return BigMilkColors.mapleWarm }
                            if isDetected { return .white.opacity(0.85) }
                            return BigMilkColors.borderSubtle
                        }()

                        let txtColor: Color = {
                            if isInTune { return .black }
                            if isDetected { return .white }
                            return BigMilkColors.textPrimary
                        }()

                        let hzLabel = str.frequencyHz < 100.0
                            ? String(format: "%.1fHz", str.frequencyHz)
                            : "\(Int(str.frequencyHz.rounded()))Hz"

                        Button {
                            viewModel.playReferenceString(str)
                            viewModel.toggleLockString(str)
                        } label: {
                            VStack(spacing: 5) {
                                Text("\(str.number)")
                                    .font(.system(size: isRegularWidth ? 12 : 10, weight: .medium))
                                    .foregroundColor(BigMilkColors.textSecondary)

                                ZStack {
                                    Circle()
                                        .fill(bgColor)
                                        .frame(width: circleSize, height: circleSize)
                                        .overlay(Circle().stroke(borderColor, lineWidth: 1.5))

                                    Text(str.shortLabel)
                                        .font(.system(
                                            size: str.shortLabel.count > 1
                                                ? (isRegularWidth ? 15 : 12)
                                                : (isRegularWidth ? 20 : (strings.count >= 7 ? 14 : 16)),
                                            weight: .bold
                                        ))
                                        .foregroundColor(txtColor)
                                        .lineLimit(1)
                                }

                                Text(hzLabel)
                                    .font(.system(size: isRegularWidth ? 11 : 9.5))
                                    .foregroundColor(BigMilkColors.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                Text("Detects any pitch from 28 Hz to 1600 Hz automatically.")
                    .font(.system(size: isRegularWidth ? 15 : 13))
                    .foregroundColor(BigMilkColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 12)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(BigMilkColors.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(BigMilkColors.borderSubtle, lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }
}

// MARK: - Curved Studio Arc Gauge

private struct StudioArcGaugeView: View {
    let cents: Double
    let hasSignal: Bool
    let accentColor: Color

    var body: some View {
        Canvas { context, size in
            let diameter = min(size.width * 0.92, size.height * 1.45)
            let radius = diameter / 2.0
            let cx = size.width / 2.0
            let cy = 18.0 + radius
            let center = CGPoint(x: cx, y: cy)
            let strokeWidth: CGFloat = 11.0

            let startDeg = 200.0
            let endDeg = 340.0
            let sweepDeg = endDeg - startDeg

            func arcPath(from a0: Double, to a1: Double) -> Path {
                var p = Path()
                p.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .degrees(a0),
                    endAngle: .degrees(a1),
                    clockwise: false
                )
                return p
            }

            // Track
            context.stroke(
                arcPath(from: startDeg, to: endDeg),
                with: .color(BigMilkColors.trackDark),
                style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
            )

            // Green center sweet-spot (±5 cents)
            context.stroke(
                arcPath(from: 262.5, to: 277.5),
                with: .color(BigMilkColors.tuneGreen.opacity(0.35)),
                style: StrokeStyle(lineWidth: strokeWidth + 3.0, lineCap: .round)
            )

            // 5 tick marks (-50, -25, 0, +25, +50)
            let ticks: [Double] = [200, 235, 270, 305, 340]
            for (idx, deg) in ticks.enumerated() {
                let rad = deg * .pi / 180.0
                let isCenter = idx == 2
                let innerR = radius - (isCenter ? 14.0 : 9.0)
                let outerR = radius + (isCenter ? 7.0 : 3.0)
                var tick = Path()
                tick.move(to: CGPoint(x: cx + cos(rad) * innerR, y: cy + sin(rad) * innerR))
                tick.addLine(to: CGPoint(x: cx + cos(rad) * outerR, y: cy + sin(rad) * outerR))
                context.stroke(
                    tick,
                    with: .color(isCenter ? BigMilkColors.tuneGreen : BigMilkColors.tickInactive),
                    style: StrokeStyle(lineWidth: isCenter ? 3.0 : 2.0, lineCap: .round)
                )
            }

            if hasSignal {
                let normalized = min(1.0, max(-1.0, cents / 50.0))
                let needleDeg = 270.0 + normalized * (sweepDeg / 2.0)

                if abs(normalized) > 0.02 {
                    let fillStart = normalized >= 0 ? 270.0 : needleDeg
                    let fillEnd = normalized >= 0 ? needleDeg : 270.0
                    context.stroke(
                        arcPath(from: fillStart, to: fillEnd),
                        with: .color(accentColor.opacity(0.8)),
                        style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                    )
                }

                let rad = needleDeg * .pi / 180.0
                let dot = CGPoint(x: cx + cos(rad) * radius, y: cy + sin(rad) * radius)

                let glowRect = CGRect(x: dot.x - 14, y: dot.y - 14, width: 28, height: 28)
                context.fill(Path(ellipseIn: glowRect), with: .color(accentColor.opacity(0.30)))

                let outerRect = CGRect(x: dot.x - 8, y: dot.y - 8, width: 16, height: 16)
                context.fill(Path(ellipseIn: outerRect), with: .color(accentColor))

                let coreRect = CGRect(x: dot.x - 3, y: dot.y - 3, width: 6, height: 6)
                context.fill(Path(ellipseIn: coreRect), with: .color(.white))
            }
        }
    }
}

// MARK: - Instrument & Tuning Picker Sheet

private struct InstrumentTuningSheet: View {
    let selectedTuning: InstrumentTuning
    let onSelectTuning: (InstrumentTuning) -> Void

    @State private var activeInstrument: Instrument

    init(selectedTuning: InstrumentTuning, onSelectTuning: @escaping (InstrumentTuning) -> Void) {
        self.selectedTuning = selectedTuning
        self.onSelectTuning = onSelectTuning
        self._activeInstrument = State(initialValue: selectedTuning.instrument)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Instrument & Tuning")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(BigMilkColors.mapleWarm)
                Text("\(TuningPresets.instruments.count - 1) string instruments + Chromatic (\(TuningPresets.all.count) tunings)")
                    .font(.system(size: 12.5))
                    .foregroundColor(BigMilkColors.textSecondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(TuningPresets.instruments) { inst in
                            let isTab = inst == activeInstrument
                            Button {
                                activeInstrument = inst
                            } label: {
                                Text(inst.displayName)
                                    .font(.system(size: 13, weight: isTab ? .bold : .medium))
                                    .foregroundColor(isTab ? .white : BigMilkColors.textSecondary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(isTab ? BigMilkColors.candyAppleRed : BigMilkColors.background)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(
                                            isTab ? BigMilkColors.candyAppleRed : BigMilkColors.borderSubtle,
                                            lineWidth: 1
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                            .id(inst.id)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .onAppear {
                    proxy.scrollTo(activeInstrument.id, anchor: .center)
                }
            }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(TuningPresets.forInstrument(activeInstrument)) { tuning in
                        let isSelected = tuning.id == selectedTuning.id
                        Button {
                            onSelectTuning(tuning)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(tuning.name)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text(tuning.subtitle)
                                        .font(.system(size: 12.5))
                                        .foregroundColor(
                                            isSelected ? .white.opacity(0.85) : BigMilkColors.textSecondary
                                        )
                                }
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(isSelected ? BigMilkColors.candyAppleRed : BigMilkColors.background)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(
                                        isSelected ? BigMilkColors.candyAppleRed : BigMilkColors.borderSubtle,
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(BigMilkColors.surfaceDark.ignoresSafeArea())
    }
}
