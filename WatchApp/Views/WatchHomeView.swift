import BigMilkTuneCore
import SwiftUI

struct WatchHomeView: View {
    @ObservedObject var viewModel: BigMilkTuneViewModel

    private var tunerSubtitle: String {
        if viewModel.selectedTuning.isChromatic {
            return "Chromatic"
        }
        return "\(viewModel.selectedInstrument.shortName) · \(viewModel.selectedTuning.name)"
    }

    private var metronomeSubtitle: String {
        let cfg = viewModel.metronomeConfig
        if viewModel.metronomeBeatState.isPlaying {
            return "\(cfg.bpm) BPM · Playing"
        }
        return "\(cfg.bpm) BPM · \(cfg.timeSignature.label)"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image("GuitarBadge")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 24, height: 24)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(BigMilkColors.candyAppleRed, lineWidth: 1))
                    Text("BigMilkTune")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(BigMilkColors.textPrimary)
                }
                .padding(.bottom, 2)

                NavigationLink {
                    WatchTunerView(viewModel: viewModel)
                } label: {
                    watchFeatureRow(
                        title: "Tuner",
                        subtitle: tunerSubtitle,
                        icon: "waveform",
                        accent: BigMilkColors.candyAppleRed
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    WatchMetronomeView(viewModel: viewModel)
                } label: {
                    watchFeatureRow(
                        title: "Metronome",
                        subtitle: metronomeSubtitle,
                        icon: "metronome",
                        accent: BigMilkColors.tuneAmber
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    WatchAboutView()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(BigMilkColors.mapleWarm)
                        Text("About")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(BigMilkColors.textSecondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(BigMilkColors.surfaceDark)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .padding(.horizontal, 4)
        }
        .background(BigMilkColors.background.ignoresSafeArea())
    }

    private func watchFeatureRow(
        title: String,
        subtitle: String,
        icon: String,
        accent: Color
    ) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(accent.opacity(0.2))
                    .frame(width: 30, height: 30)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(accent)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(BigMilkColors.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundColor(BigMilkColors.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(BigMilkColors.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(BigMilkColors.borderSubtle, lineWidth: 1)
        )
    }
}
