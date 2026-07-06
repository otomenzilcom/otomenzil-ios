import SwiftUI

/// Web + iOS ortak ziyaretçi garaj kapısı tasarımı.
struct GuestGarageGateView: View {
    var onLogin: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    LinearGradient(
                        colors: [AppTheme.stone950, AppTheme.stone900, AppTheme.emerald950],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    RadialGradient(
                        colors: [AppTheme.emerald500.opacity(0.35), .clear],
                        center: UnitPoint(x: 1, y: 0),
                        startRadius: 0,
                        endRadius: 220
                    )
                    .opacity(0.3)

                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("Üyelik gerekli")
                                .font(.web(size: 10, weight: .black))
                                .tracking(1.2)
                        }
                        .foregroundStyle(Color(hex: 0xA7F3D0))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.emerald500.opacity(0.1))
                        .overlay(Capsule().stroke(AppTheme.emerald400.opacity(0.2)))
                        .clipShape(Capsule())

                        Text("Garajım")
                            .font(.web(size: 32, weight: .black))
                            .foregroundStyle(.white)

                        Text("Aracını garajına eklemek ve yönetmek için giriş yapmalısınız.")
                            .font(.web(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.stone300)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("Üye olduğunuzda aracınızı kaydedebilir, yakın şarj istasyonlarını bulabilir ve menzil hesaplarını kişiselleştirebilirsiniz.")
                            .font(.web(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.stone400)
                            .fixedSize(horizontal: false, vertical: true)

                        VStack(spacing: 10) {
                            ForEach(Array(GuestGarageFeatureCards.items.enumerated()), id: \.offset) { _, item in
                                WebFeatureCard(
                                    icon: item.icon,
                                    title: item.title,
                                    text: item.text,
                                    darkSurface: true
                                )
                            }
                        }

                        Button(action: onLogin) {
                            HStack(spacing: 8) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 14, weight: .bold))
                                Text("Giriş Yap · Garajını Aç")
                                    .font(.web(size: 11, weight: .black))
                                    .tracking(0.8)
                            }
                            .foregroundStyle(AppTheme.stone950)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(AppTheme.emerald500)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 28)
                }
            }
        }
        .background(AppTheme.pageBackground)
    }
}
