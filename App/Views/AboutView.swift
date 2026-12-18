import SwiftUI

struct AboutView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let tags = ["iPhone & iPad", "100% Free", "No Ads", "100% Offline"]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [BigMilkColors.aboutTopGlow, BigMilkColors.background],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    Spacer(minLength: 16)

                    Image("GuitarBadge")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 108, height: 108)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(BigMilkColors.candyAppleRed, lineWidth: 2))

                    VStack(spacing: 4) {
                        Text("BigMilkTune")
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundColor(BigMilkColors.textPrimary)
                        Text("Version 1.2.0")
                            .font(.system(size: 14))
                            .foregroundColor(BigMilkColors.textSecondary)
                    }

                    VStack(spacing: 6) {
                        Text("CREATED BY")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.4)
                            .foregroundColor(BigMilkColors.mapleWarm)
                        Text("Fernando Morgado Leitao")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(BigMilkColors.textPrimary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                    .background(BigMilkColors.surfaceDark)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(BigMilkColors.candyAppleRed.opacity(0.55), lineWidth: 1)
                    )

                    PillFlowLayout(spacing: 8, alignment: .center) {
                        ForEach(tags, id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(BigMilkColors.mapleWarm)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(BigMilkColors.surfaceDark)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
                        }
                    }

                    Text(
                        "Real-time multi-instrument YIN string tuner (11 instruments + Chromatic, 35 tunings), reference tones, and sample-accurate haptic metronome.\nAudio is processed strictly on-device and never recorded."
                    )
                    .font(.system(size: 13.5))
                    .foregroundColor(BigMilkColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)

                    if let privacyURL = URL(string: "https://fernandofei.github.io/BigMilkTune/privacy-policy.html") {
                        Link(destination: privacyURL) {
                            Label("Privacy Policy", systemImage: "hand.raised.fill")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(BigMilkColors.mapleWarm)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(BigMilkColors.surfaceDark)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(BigMilkColors.borderSubtle, lineWidth: 1))
                        }
                    }

                    Spacer(minLength: 20)
                }
                .frame(maxWidth: horizontalSizeClass == .regular ? 540 : .infinity)
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
            }
        }
    }
}
