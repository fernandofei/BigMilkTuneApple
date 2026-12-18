import BigMilkTuneCore
import SwiftUI

struct MetronomeView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var flashAlpha: Double = 0.0

    private var isPadLayout: Bool {
        horizontalSizeClass == .regular
    }

    private var config: MetronomeConfig {
        viewModel.metronomeConfig
    }

    private var beatState: MetronomeBeatState {
        viewModel.metronomeBeatState
    }

    private var isAccentNow: Bool {
        beatState.isPlaying &&
            beatState.currentBeat == 1 &&
            config.accentFirstBeat &&
            config.timeSignature.beatsPerMeasure > 1
    }

    private var pulseAccentColor: Color {
        isAccentNow ? BigMilkColors.candyAppleRed : BigMilkColors.tuneAmber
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
                VStack(spacing: isPadLayout ? 24 : 16) {
                    tempoCard
                    optionsCard
                }
                .frame(maxWidth: isPadLayout ? 900 : .infinity)
                .padding(.horizontal, isPadLayout ? 32 : 20)
                .padding(.vertical, isPadLayout ? 28 : 16)
                .frame(maxWidth: .infinity)
            }
        }
        .onChange(of: beatState.pulseCounter) { counter in
            guard beatState.isPlaying, counter > 0 else {
                flashAlpha = 0
                return
            }
            flashAlpha = beatState.currentSubBeat == 0 ? 1.0 : 0.4
            withAnimation(.easeOut(duration: 0.14)) {
                flashAlpha = 0.0
            }
        }
    }

    // MARK: - Tempo Card

    private var tempoCard: some View {
        VStack(spacing: isPadLayout ? 24 : 16) {
            // Beat visualizer dots
            HStack(spacing: isPadLayout ? 16 : 10) {
                let totalBeats = config.timeSignature.beatsPerMeasure
                ForEach(1...totalBeats, id: \.self) { beat in
                    let active = beatState.isPlaying && beatState.currentBeat == beat
                    let isFirst = beat == 1 && config.accentFirstBeat && totalBeats > 1
                    let dotColor: Color = {
                        if active && isFirst { return BigMilkColors.candyAppleRed }
                        if active { return BigMilkColors.tuneAmber }
                        if isFirst { return BigMilkColors.candyAppleRed.opacity(0.35) }
                        return Color(hex: 0x323240)
                    }()

                    let size: CGFloat = isPadLayout ? (active ? 24 : 18) : (active ? 16 : 12)
                    Circle()
                        .fill(dotColor)
                        .frame(width: size, height: size)
                        .animation(.easeOut(duration: 0.08), value: active)
                }
            }

            // BPM readout & +/- step buttons
            HStack {
                HStack(spacing: isPadLayout ? 14 : 8) {
                    stepTextButton("-5") { viewModel.adjustBpm(-5) }
                    stepIconButton("minus") { viewModel.adjustBpm(-1) }
                }

                Spacer()

                VStack(spacing: 4) {
                    Text("\(config.bpm)")
                        .font(.system(size: isPadLayout ? 104 : 58, weight: .heavy, design: .rounded))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .monospacedDigit()
                    Text("BPM")
                        .font(.system(size: isPadLayout ? 16 : 12, weight: .bold))
                        .tracking(1.8)
                        .foregroundColor(BigMilkColors.mapleWarm)
                }

                Spacer()

                HStack(spacing: isPadLayout ? 14 : 8) {
                    stepIconButton("plus") { viewModel.adjustBpm(1) }
                    stepTextButton("+5") { viewModel.adjustBpm(5) }
                }
            }

            Slider(
                value: Binding(
                    get: { Double(config.bpm) },
                    set: { viewModel.setBpm(Int($0.rounded())) }
                ),
                in: Double(MetronomeConfig.minBpm)...Double(MetronomeConfig.maxBpm),
                step: 1
            )
            .tint(BigMilkColors.candyAppleRed)

            // Primary action buttons: TAP TEMPO & PLAY / STOP
            HStack(spacing: isPadLayout ? 18 : 12) {
                Button {
                    viewModel.onTapTempo()
                } label: {
                    Text("TAP TEMPO")
                        .font(.system(size: isPadLayout ? 18 : 13.5, weight: .bold))
                        .foregroundColor(BigMilkColors.mapleWarm)
                        .frame(maxWidth: .infinity)
                        .frame(height: isPadLayout ? 66 : 52)
                        .background(BigMilkColors.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: isPadLayout ? 22 : 18, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.toggleMetronome()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: beatState.isPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: isPadLayout ? 22 : 18, weight: .bold))
                        Text(beatState.isPlaying ? "STOP" : "PLAY")
                            .font(.system(size: isPadLayout ? 19 : 14.5, weight: .heavy))
                    }
                    .foregroundColor(beatState.isPlaying ? BigMilkColors.crimsonGlow : .white)
                    .frame(maxWidth: .infinity)
                    .frame(height: isPadLayout ? 66 : 52)
                    .background(beatState.isPlaying ? BigMilkColors.surfaceElevated : BigMilkColors.candyAppleRed)
                    .clipShape(RoundedRectangle(cornerRadius: isPadLayout ? 22 : 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, isPadLayout ? 30 : 18)
        .padding(.vertical, isPadLayout ? 30 : 20)
        .background(BigMilkColors.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: isPadLayout ? 30 : 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isPadLayout ? 30 : 26, style: .continuous)
                .stroke(
                    flashAlpha > 0.05
                        ? pulseAccentColor.opacity(0.4 + 0.6 * flashAlpha)
                        : BigMilkColors.borderSubtle,
                    lineWidth: flashAlpha > 0.05 ? 2.5 : 1
                )
        )
    }

    // MARK: - Options Card

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: isPadLayout ? 24 : 18) {
            optionSection("TIME SIGNATURE") {
                AdaptivePillContainer(spacing: isPadLayout ? 12 : 8, minItemWidth: isPadLayout ? 76 : 58) {
                    ForEach(TimeSignature.allCases) { ts in
                        selectablePill(ts.label, selected: config.timeSignature == ts) {
                            viewModel.setTimeSignature(ts)
                        }
                    }
                }
            }

            optionSection("SUBDIVISION") {
                AdaptivePillContainer(spacing: isPadLayout ? 12 : 8, minItemWidth: isPadLayout ? 140 : 110) {
                    ForEach(Subdivision.allCases) { sub in
                        selectablePill(sub.label, selected: config.subdivision == sub) {
                            viewModel.setSubdivision(sub)
                        }
                    }
                }
            }

            optionSection("SOUND") {
                AdaptivePillContainer(spacing: isPadLayout ? 12 : 8, minItemWidth: isPadLayout ? 100 : 76) {
                    ForEach(MetronomeSound.allCases) { snd in
                        selectablePill(snd.label, selected: config.sound == snd) {
                            viewModel.setSound(snd)
                        }
                    }
                }
            }

            Toggle(isOn: Binding(
                get: { config.accentFirstBeat },
                set: { _ in viewModel.toggleAccentFirstBeat() }
            )) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Accent Beat 1")
                        .font(.system(size: isPadLayout ? 18 : 14.5, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                    Text("Higher pitch & pulse on the first beat")
                        .font(.system(size: isPadLayout ? 14 : 11.5))
                        .foregroundColor(BigMilkColors.textSecondary)
                }
            }
            .tint(BigMilkColors.candyAppleRed)

            Toggle(isOn: Binding(
                get: { config.vibrateOnBeat },
                set: { _ in viewModel.toggleVibrateOnBeat() }
            )) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Haptic Vibration")
                        .font(.system(size: isPadLayout ? 18 : 14.5, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                    Text("Vibrate on each main beat")
                        .font(.system(size: isPadLayout ? 14 : 11.5))
                        .foregroundColor(BigMilkColors.textSecondary)
                }
            }
            .tint(BigMilkColors.candyAppleRed)
        }
        .padding(isPadLayout ? 28 : 18)
        .background(BigMilkColors.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: isPadLayout ? 28 : 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isPadLayout ? 28 : 24, style: .continuous)
                .stroke(BigMilkColors.borderSubtle, lineWidth: 1)
        )
    }

    private func optionSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: isPadLayout ? 12 : 8) {
            Text(title)
                .font(.system(size: isPadLayout ? 14 : 11, weight: .bold))
                .tracking(1.1)
                .foregroundColor(BigMilkColors.mapleWarm)
            content()
        }
    }

    private func selectablePill(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: isPadLayout ? 16 : 12.5, weight: .semibold))
                .foregroundColor(selected ? .white : BigMilkColors.textPrimary)
                .padding(.horizontal, isPadLayout ? 18 : 13)
                .padding(.vertical, isPadLayout ? 11 : 8)
                .background(selected ? BigMilkColors.candyAppleRed : BigMilkColors.background)
                .clipShape(RoundedRectangle(cornerRadius: isPadLayout ? 16 : 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: isPadLayout ? 16 : 14, style: .continuous)
                        .stroke(selected ? BigMilkColors.candyAppleRed : BigMilkColors.borderSubtle, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func stepTextButton(_ label: String, action: @escaping () -> Void) -> some View {
        let size: CGFloat = isPadLayout ? 56 : 40
        return Button(action: action) {
            Text(label)
                .font(.system(size: isPadLayout ? 17 : 12.5, weight: .bold))
                .foregroundColor(BigMilkColors.textSecondary)
                .frame(width: size, height: size)
                .background(BigMilkColors.background)
                .clipShape(Circle())
                .overlay(Circle().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func stepIconButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        let size: CGFloat = isPadLayout ? 58 : 42
        return Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: isPadLayout ? 22 : 16, weight: .bold))
                .foregroundColor(BigMilkColors.textPrimary)
                .frame(width: size, height: size)
                .background(BigMilkColors.surfaceElevated)
                .clipShape(Circle())
                .overlay(Circle().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
