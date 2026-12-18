import BigMilkTuneCore
import SwiftUI

struct MetronomeView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var flashAlpha: Double = 0.0

    private var isRegularWidth: Bool {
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
                VStack(spacing: 16) {
                    tempoCard
                    optionsCard
                }
                .frame(maxWidth: isRegularWidth ? 720 : .infinity)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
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
        VStack(spacing: 16) {
            // Beat visualizer dots
            HStack(spacing: 10) {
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

                    Circle()
                        .fill(dotColor)
                        .frame(width: active ? 16 : 12, height: active ? 16 : 12)
                        .animation(.easeOut(duration: 0.08), value: active)
                }
            }

            // BPM readout & +/- step buttons
            HStack {
                HStack(spacing: 8) {
                    stepTextButton("-5") { viewModel.adjustBpm(-5) }
                    stepIconButton("minus") { viewModel.adjustBpm(-1) }
                }

                Spacer()

                VStack(spacing: 2) {
                    Text("\(config.bpm)")
                        .font(.system(size: isRegularWidth ? 68 : 58, weight: .heavy, design: .rounded))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .monospacedDigit()
                    Text("BPM")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(1.5)
                        .foregroundColor(BigMilkColors.mapleWarm)
                }

                Spacer()

                HStack(spacing: 8) {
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
            HStack(spacing: 12) {
                Button {
                    viewModel.onTapTempo()
                } label: {
                    Text("TAP TEMPO")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(BigMilkColors.mapleWarm)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(BigMilkColors.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.toggleMetronome()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: beatState.isPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                        Text(beatState.isPlaying ? "STOP" : "PLAY")
                            .font(.system(size: 14.5, weight: .heavy))
                    }
                    .foregroundColor(beatState.isPlaying ? BigMilkColors.crimsonGlow : .white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(beatState.isPlaying ? BigMilkColors.surfaceElevated : BigMilkColors.candyAppleRed)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .background(BigMilkColors.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(
                    flashAlpha > 0.05
                        ? pulseAccentColor.opacity(0.4 + 0.6 * flashAlpha)
                        : BigMilkColors.borderSubtle,
                    lineWidth: flashAlpha > 0.05 ? 2 : 1
                )
        )
    }

    // MARK: - Options Card

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            optionSection("TIME SIGNATURE") {
                PillFlowLayout(spacing: 8) {
                    ForEach(TimeSignature.allCases) { ts in
                        selectablePill(ts.label, selected: config.timeSignature == ts) {
                            viewModel.setTimeSignature(ts)
                        }
                    }
                }
            }

            optionSection("SUBDIVISION") {
                PillFlowLayout(spacing: 8) {
                    ForEach(Subdivision.allCases) { sub in
                        selectablePill(sub.label, selected: config.subdivision == sub) {
                            viewModel.setSubdivision(sub)
                        }
                    }
                }
            }

            optionSection("SOUND") {
                PillFlowLayout(spacing: 8) {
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
                VStack(alignment: .leading, spacing: 2) {
                    Text("Accent Beat 1")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                    Text("Higher pitch & pulse on the first beat")
                        .font(.system(size: 11.5))
                        .foregroundColor(BigMilkColors.textSecondary)
                }
            }
            .tint(BigMilkColors.candyAppleRed)

            Toggle(isOn: Binding(
                get: { config.vibrateOnBeat },
                set: { _ in viewModel.toggleVibrateOnBeat() }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Haptic Vibration")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                    Text("Vibrate on each main beat")
                        .font(.system(size: 11.5))
                        .foregroundColor(BigMilkColors.textSecondary)
                }
            }
            .tint(BigMilkColors.candyAppleRed)
        }
        .padding(18)
        .background(BigMilkColors.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(BigMilkColors.borderSubtle, lineWidth: 1)
        )
    }

    private func optionSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.0)
                .foregroundColor(BigMilkColors.mapleWarm)
            content()
        }
    }

    private func selectablePill(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(selected ? .white : BigMilkColors.textPrimary)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(selected ? BigMilkColors.candyAppleRed : BigMilkColors.background)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(selected ? BigMilkColors.candyAppleRed : BigMilkColors.borderSubtle, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func stepTextButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12.5, weight: .bold))
                .foregroundColor(BigMilkColors.textSecondary)
                .frame(width: 40, height: 40)
                .background(BigMilkColors.background)
                .clipShape(Circle())
                .overlay(Circle().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func stepIconButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(BigMilkColors.textPrimary)
                .frame(width: 42, height: 42)
                .background(BigMilkColors.surfaceElevated)
                .clipShape(Circle())
                .overlay(Circle().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
