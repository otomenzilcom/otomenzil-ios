import SwiftUI

/// Yumuşak aurora + dalga çubuklu modern yükleme göstergesi.
struct AuraLoadingView: View {
    var message: String?
    var showBrand: Bool = false

    @State private var drift = false
    @State private var barHeights: [CGFloat] = [0.35, 0.65, 0.5, 0.8, 0.45, 0.7, 0.55]

    private let barCount = 7

    var body: some View {
        ZStack {
            AppTheme.pageBackground
                .ignoresSafeArea()

            Circle()
                .fill(AppTheme.emerald500.opacity(0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 70)
                .offset(x: drift ? 72 : -48, y: drift ? -120 : -90)

            Circle()
                .fill(Color(hex: 0x34D399).opacity(0.1))
                .frame(width: 200, height: 200)
                .blur(radius: 55)
                .offset(x: drift ? -80 : 60, y: drift ? 140 : 110)

            Circle()
                .fill(AppTheme.emerald600.opacity(0.08))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: drift ? 20 : -30, y: drift ? 40 : -20)

            VStack(spacing: 22) {
                if showBrand {
                    VStack(spacing: 6) {
                        Text("OTO MENZİL")
                            .font(.web(size: 14, weight: .black))
                            .tracking(4)
                            .foregroundStyle(AppTheme.stone900)
                        Text("Elektrikli araç karşılaştırma platformu")
                            .font(.web(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.stone500)
                    }
                }

                HStack(spacing: 5) {
                    ForEach(0..<barCount, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(hex: 0x6EE7B7).opacity(0.55),
                                        Color(hex: 0x10B981),
                                        Color(hex: 0x059669),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 4, height: 36 * barHeights[index])
                            .animation(
                                .easeInOut(duration: 0.55 + Double(index) * 0.06)
                                    .repeatForever(autoreverses: true)
                                    .delay(Double(index) * 0.08),
                                value: barHeights[index]
                            )
                    }
                }
                .frame(height: 40)
                .padding(.horizontal, 28)
                .padding(.vertical, 22)
                .background {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(AppTheme.cardBackground.opacity(0.55))
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: 0x34D399).opacity(0.12), .clear],
                                    center: .top,
                                    startRadius: 0,
                                    endRadius: 120
                                )
                            )
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(AppTheme.border.opacity(0.8), lineWidth: 1)
                )
                .shadow(color: .black.opacity(AppTheme.resolvedIsDark ? 0.35 : 0.1), radius: 24, y: 10)

                if let message, !message.isEmpty {
                    Text(message)
                        .font(.web(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.emerald700)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
            }
            .padding(.horizontal, 32)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) {
                drift = true
            }
            animateBars()
        }
    }

    private func animateBars() {
        for index in 0..<barCount {
            let peak = CGFloat.random(in: 0.45...0.95)
            withAnimation(
                .easeInOut(duration: 0.65 + Double(index) * 0.05)
                    .repeatForever(autoreverses: true)
                    .delay(Double(index) * 0.07)
            ) {
                barHeights[index] = peak
            }
        }
    }
}

struct PageLoadingOverlay: View {
    let message: String

    var body: some View {
        ZStack {
            AppTheme.pageBackground.opacity(0.55)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()

            AuraLoadingView(message: message)
                .padding(.horizontal, 20)
        }
    }
}
