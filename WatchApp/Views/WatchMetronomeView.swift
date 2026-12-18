import BigMilkTuneCore
import SwiftUI

struct WatchMetronomeView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel
    @State private var crownBpm: Double = 120
    @State private var showOptions = false

    private var config: MetronomeConfig { viewModel.metronomeConfig }
    private var beatState: MetronomeBeatState { viewModel.metronomeBeatState }

    var body: some View {
        VStack(spacing: 8) {
            // Beat dots
            HStack(spacing: 5) {
                let total = config.timeSignature.beatsPerMeasure
                ForEach(1...total, id: \.self) { beat in
                    let active = beatState.isPlaying && beatState.currentBeat == beat
                    let isFirst = beat == 1 && config.accentFirstBeat && total > 1
                    Circle()
                        .fill(
                            active && isFirst ? BigMilkColors.candyAppleRed :
                                (active ? BigMilkColors.tuneAmber :
                                    (isFirst ? BigMilkColors.candyAppleRed.opacity(0.35) : Color(hex: 0x333340)))
                        )
                        .frame(width: active ? 9 : 6.5, height: active ? 9 : 6.5)
                }
            }

            // BPM readout with -/+ and Digital Crown
            HStack(spacing: 10) {
                Button {
                    viewModel.adjustBpm(-1)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 28, height: 28)
                        .background(BigMilkColors.surfaceDark)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                VStack(spacing: 0) {
                    Text("\(config.bpm)")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .monospacedDigit()
                    Text("BPM")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(BigMilkColors.mapleWarm)
                }

                Button {
                    viewModel.adjustBpm(1)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 28, height: 28)
                        .background(BigMilkColors.surfaceDark)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            // TAP | PLAY/STOP | OPTIONS
            HStack(spacing: 10) {
                Button {
                    viewModel.onTapTempo()
                } label: {
                    Text("TAP")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(BigMilkColors.mapleWarm)
                        .frame(width: 34, height: 34)
                        .background(BigMilkColors.surfaceDark)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.toggleMetronome()
                } label: {
                    Image(systemName: beatState.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(beatState.isPlaying ? BigMilkColors.crimsonGlow : .white)
                        .frame(width: 44, height: 44)
                        .background(beatState.isPlaying ? BigMilkColors.surfaceElevated : BigMilkColors.candyAppleRed)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Button {
                    showOptions = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .frame(width: 34, height: 34)
                        .background(BigMilkColors.surfaceDark)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Text("\(config.timeSignature.label) · \(config.subdivision.shortLabel) · \(config.sound.label)")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundColor(BigMilkColors.textSecondary)
                .lineLimit(1)
        }
        .focusable(true)
        .digitalCrownRotation(
            $crownBpm,
            from: Double(MetronomeConfig.minBpm),
            through: Double(MetronomeConfig.maxBpm),
            by: 1,
            sensitivity: .medium,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onAppear {
            crownBpm = Double(config.bpm)
        }
        .onChange(of: crownBpm) { newValue in
            let rounded = Int(newValue.rounded())
            if rounded != config.bpm {
                viewModel.setBpm(rounded)
            }
        }
        .onChange(of: config.bpm) { newBpm in
            if Int(crownBpm.rounded()) != newBpm {
                crownBpm = Double(newBpm)
            }
        }
        .sheet(isPresented: $showOptions) {
            WatchMetronomeOptionsView(viewModel: viewModel)
        }
    }
}

struct WatchMetronomeOptionsView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel

    var body: some View {
        List {
            Section("Time Signature") {
                ForEach(TimeSignature.allCases) { ts in
                    Button {
                        viewModel.setTimeSignature(ts)
                    } label: {
                        HStack {
                            Text(ts.label)
                            Spacer()
                            if viewModel.metronomeConfig.timeSignature == ts {
                                Image(systemName: "checkmark")
                                    .foregroundColor(BigMilkColors.candyAppleRed)
                            }
                        }
                    }
                }
            }

            Section("Subdivision") {
                ForEach(Subdivision.allCases) { sub in
                    Button {
                        viewModel.setSubdivision(sub)
                    } label: {
                        HStack {
                            Text(sub.label)
                            Spacer()
                            if viewModel.metronomeConfig.subdivision == sub {
                                Image(systemName: "checkmark")
                                    .foregroundColor(BigMilkColors.candyAppleRed)
                            }
                        }
                    }
                }
            }

            Section("Sound") {
                ForEach(MetronomeSound.allCases) { snd in
                    Button {
                        viewModel.setSound(snd)
                    } label: {
                        HStack {
                            Text(snd.label)
                            Spacer()
                            if viewModel.metronomeConfig.sound == snd {
                                Image(systemName: "checkmark")
                                    .foregroundColor(BigMilkColors.candyAppleRed)
                            }
                        }
                    }
                }
            }

            Section("Feedback") {
                Toggle("Accent Beat 1", isOn: Binding(
                    get: { viewModel.metronomeConfig.accentFirstBeat },
                    set: { _ in viewModel.toggleAccentFirstBeat() }
                ))
                Toggle("Wrist Haptics", isOn: Binding(
                    get: { viewModel.metronomeConfig.vibrateOnBeat },
                    set: { _ in viewModel.toggleVibrateOnBeat() }
                ))
            }
        }
        .navigationTitle("Options")
    }
}
