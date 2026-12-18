import BigMilkTuneCore
import SwiftUI

struct WatchTunerView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel
    @State private var showInstrumentPicker = false
    @State private var lastHapticTime: TimeInterval = 0
    @State private var wasInTune = false

    private var pitchMatch: PitchMatch? { viewModel.currentPitchMatch }

    private var clampedCents: Double {
        guard let m = pitchMatch else { return 0 }
        return min(50, max(-50, m.centsOff))
    }

    private var statusColor: Color {
        guard let m = pitchMatch else { return BigMilkColors.textSecondary }
        if m.isInTune { return BigMilkColors.tuneGreen }
        if abs(m.centsOff) <= 18 { return BigMilkColors.tuneAmber }
        return BigMilkColors.tuneRed
    }

    private var cueText: String {
        if viewModel.micPermission != .granted { return "Allow mic" }
        if let err = viewModel.tunerAudioReading.error { return err }
        guard let m = pitchMatch else { return "Pluck a string" }
        if m.isInTune { return "IN TUNE ✓" }
        let c = Int(m.centsOff.rounded())
        return m.centsOff < 0 ? "▲ Tune up (\(c)¢)" : "▼ Tune down (+\(c)¢)"
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                WatchArcGauge(cents: clampedCents, hasSignal: pitchMatch != nil, accentColor: statusColor)
                    .frame(height: 54)
                    .animation(.spring(response: 0.25, dampingFraction: 0.85), value: clampedCents)

                Text(cueText)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(statusColor)
                    .lineLimit(1)
                    .padding(.top, 20)
            }

            if viewModel.micPermission != .granted {
                Button {
                    viewModel.requestMicPermissionAndStart()
                } label: {
                    Label("Allow Mic", systemImage: "mic.fill")
                        .font(.system(size: 12, weight: .semibold))
                }
                .tint(BigMilkColors.candyAppleRed)
            } else {
                let note = pitchMatch?.targetNoteName ?? viewModel.lockedString?.noteName ?? "--"
                let octave = pitchMatch?.targetOctave ?? viewModel.lockedString?.octave

                HStack(alignment: .top, spacing: 2) {
                    Text(note)
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundColor(pitchMatch != nil ? statusColor : BigMilkColors.textPrimary)
                    if let oct = octave {
                        Text("\(oct)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(BigMilkColors.textSecondary)
                            .padding(.top, 5)
                    }
                }

                HStack(spacing: 4) {
                    if let m = pitchMatch {
                        Text(String(format: "%.1f Hz", m.detectedHz))
                            .font(.system(size: 10))
                            .foregroundColor(BigMilkColors.textSecondary)
                    } else if let locked = viewModel.lockedString {
                        Text(String(format: "%.1f Hz", locked.frequencyHz))
                            .font(.system(size: 10))
                            .foregroundColor(BigMilkColors.textSecondary)
                    }
                    if viewModel.lockedString != nil {
                        Button("Auto ×") {
                            viewModel.clearLockedString()
                        }
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(BigMilkColors.mapleWarm)
                        .buttonStyle(.plain)
                    }
                }
            }

            // Adaptive string buttons (4 to 7 strings)
            let strings = viewModel.selectedTuning.strings
            if !viewModel.selectedTuning.isChromatic && !strings.isEmpty {
                let btnSize: CGFloat = strings.count >= 7 ? 20 : 23
                HStack(spacing: strings.count >= 7 ? 2 : 3) {
                    ForEach(strings) { str in
                        let isDetected = pitchMatch?.matchedString?.number == str.number
                        let isLocked = viewModel.lockedString?.number == str.number
                        let isInTune = isDetected && (pitchMatch?.isInTune == true)

                        Button {
                            viewModel.playReferenceString(str)
                            viewModel.toggleLockString(str)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(
                                        isInTune ? BigMilkColors.tuneGreen :
                                            (isDetected ? BigMilkColors.candyAppleRed :
                                                (isLocked ? BigMilkColors.surfaceElevated : BigMilkColors.surfaceDark))
                                    )
                                    .frame(width: btnSize, height: btnSize)
                                    .overlay(
                                        Circle().stroke(
                                            isLocked ? BigMilkColors.mapleWarm : BigMilkColors.borderSubtle,
                                            lineWidth: 1
                                        )
                                    )
                                Text(str.shortLabel)
                                    .font(.system(size: str.shortLabel.count > 1 ? 8 : 10, weight: .bold))
                                    .foregroundColor(isInTune ? .black : .white)
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Bottom Instrument & Tuning selector capsule
            Button {
                showInstrumentPicker = true
            } label: {
                let label = viewModel.selectedTuning.isChromatic
                    ? "Chromatic"
                    : "\(viewModel.selectedInstrument.shortName) · \(viewModel.selectedTuning.name)"
                HStack(spacing: 4) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 9))
                        .foregroundColor(BigMilkColors.candyAppleRed)
                    Text(label)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(BigMilkColors.textSecondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(BigMilkColors.surfaceDark)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
        .background(BigMilkColors.background.ignoresSafeArea())
        .onAppear {
            viewModel.refreshMicPermission()
            if viewModel.micPermission == .granted {
                viewModel.startTuner()
            }
        }
        .onDisappear {
            viewModel.stopTuner()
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
        .sheet(isPresented: $showInstrumentPicker) {
            NavigationStack {
                WatchInstrumentPickerView(
                    selectedTuning: viewModel.selectedTuning,
                    onSelectTuning: { tuning in
                        viewModel.selectTuning(tuning)
                        showInstrumentPicker = false
                    }
                )
            }
        }
    }
}

private struct WatchArcGauge: View {
    let cents: Double
    let hasSignal: Bool
    let accentColor: Color

    var body: some View {
        Canvas { context, size in
            let radius = min(size.width * 0.48, size.height * 1.4)
            let center = CGPoint(x: size.width / 2, y: radius + 6)
            let startDeg = 210.0
            let endDeg = 330.0

            func arc(_ a0: Double, _ a1: Double) -> Path {
                var p = Path()
                p.addArc(center: center, radius: radius, startAngle: .degrees(a0), endAngle: .degrees(a1), clockwise: false)
                return p
            }

            context.stroke(arc(startDeg, endDeg), with: .color(BigMilkColors.trackDark), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            context.stroke(arc(264, 276), with: .color(BigMilkColors.tuneGreen.opacity(0.4)), style: StrokeStyle(lineWidth: 7.5, lineCap: .round))

            if hasSignal {
                let norm = min(1, max(-1, cents / 50.0))
                let needleDeg = 270.0 + norm * 60.0
                let rad = needleDeg * .pi / 180.0
                let dot = CGPoint(x: center.x + cos(rad) * radius, y: center.y + sin(rad) * radius)
                context.fill(Path(ellipseIn: CGRect(x: dot.x - 5, y: dot.y - 5, width: 10, height: 10)), with: .color(accentColor))
                context.fill(Path(ellipseIn: CGRect(x: dot.x - 2, y: dot.y - 2, width: 4, height: 4)), with: .color(.white))
            }
        }
    }
}
