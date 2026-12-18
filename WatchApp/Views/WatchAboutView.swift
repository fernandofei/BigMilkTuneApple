import SwiftUI

struct WatchAboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image("GuitarBadge")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(BigMilkColors.candyAppleRed, lineWidth: 1.5))

                Text("BigMilkTune")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(BigMilkColors.textPrimary)

                Text("Version 1.2.0")
                    .font(.system(size: 10.5))
                    .foregroundColor(BigMilkColors.textSecondary)

                VStack(spacing: 2) {
                    Text("CREATED BY")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(BigMilkColors.mapleWarm)
                    Text("Fernando Morgado Leitao")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(BigMilkColors.textPrimary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 8)
                .background(BigMilkColors.surfaceDark)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(BigMilkColors.candyAppleRed.opacity(0.55), lineWidth: 1)
                )

                Text("11 Instruments + Chromatic\n100% Free & Offline")
                    .font(.system(size: 10))
                    .foregroundColor(BigMilkColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 6)
        }
    }
}
