import SwiftUI

struct AboutView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isPadLayout: Bool {
        horizontalSizeClass == .regular
    }

    private let tags = ["iPhone, iPad & Watch", "iOS 15+", "100% Free", "No Ads", "100% Offline"]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [BigMilkColors.aboutTopGlow, BigMilkColors.background],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            GeometryReader { geo in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: isPadLayout ? 28 : 20) {
                        Spacer(minLength: 16)

                        Image("GuitarBadge")
                            .resizable()
                            .scaledToFill()
                            .frame(width: isPadLayout ? 148 : 108, height: isPadLayout ? 148 : 108)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(BigMilkColors.candyAppleRed, lineWidth: isPadLayout ? 3 : 2))

                        VStack(spacing: 6) {
                            Text("BigMilkTune")
                                .font(.system(size: isPadLayout ? 38 : 28, weight: .heavy))
                                .foregroundColor(BigMilkColors.textPrimary)
                            Text("Version 1.2.0")
                                .font(.system(size: isPadLayout ? 18 : 14))
                                .foregroundColor(BigMilkColors.textSecondary)
                        }

                        VStack(spacing: 8) {
                            Text("CREATED BY")
                                .font(.system(size: isPadLayout ? 14 : 11, weight: .bold))
                                .tracking(1.6)
                                .foregroundColor(BigMilkColors.mapleWarm)
                            Text("Fernando Morgado Leitao")
                                .font(.system(size: isPadLayout ? 26 : 20, weight: .bold))
                                .foregroundColor(BigMilkColors.textPrimary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, isPadLayout ? 28 : 20)
                        .padding(.vertical, isPadLayout ? 24 : 18)
                        .background(BigMilkColors.surfaceDark)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(BigMilkColors.candyAppleRed.opacity(0.55), lineWidth: 1)
                        )

                        AdaptivePillContainer(spacing: isPadLayout ? 12 : 8, alignment: .center, minItemWidth: isPadLayout ? 140 : 105) {
                            ForEach(tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.system(size: isPadLayout ? 16 : 12.5, weight: .semibold))
                                    .foregroundColor(BigMilkColors.mapleWarm)
                                    .padding(.horizontal, isPadLayout ? 16 : 12)
                                    .padding(.vertical, isPadLayout ? 9 : 6)
                                    .background(BigMilkColors.surfaceDark)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
                            }
                        }

                        Text(
                            "Real-time multi-instrument YIN string tuner (11 instruments + Chromatic, 35 tunings), reference tones, and sample-accurate haptic metronome.\nAudio is processed strictly on-device and never recorded."
                        )
                        .font(.system(size: isPadLayout ? 17 : 13.5))
                        .foregroundColor(BigMilkColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(5)

                        if let privacyURL = URL(string: "https://fernandofei.github.io/BigMilkTuneApple/privacy-policy.html") {
                            Link(destination: privacyURL) {
                                Label("Privacy Policy", systemImage: "hand.raised.fill")
                                    .font(.system(size: isPadLayout ? 16 : 13.5, weight: .semibold))
                                    .foregroundColor(BigMilkColors.mapleWarm)
                                    .padding(.horizontal, isPadLayout ? 22 : 16)
                                    .padding(.vertical, isPadLayout ? 12 : 10)
                                    .background(BigMilkColors.surfaceDark)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
                            }
                        }

                        Spacer(minLength: 20)
                    }
                    .frame(maxWidth: isPadLayout ? 680 : .infinity)
                    .padding(.horizontal, isPadLayout ? 36 : 24)
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity, minHeight: geo.size.height)
                }
            }
        }
    }
}
