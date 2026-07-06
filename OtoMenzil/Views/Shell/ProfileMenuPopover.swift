import SwiftUI

struct ProfileMenuPopover: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore
    @Binding var isOpen: Bool

    private var user: UserProfile? { auth.currentUser }

    private var avatarColor: String {
        user?.avatarColor ?? "emerald"
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            VStack(spacing: 2) {
                menuRow(
                    icon: "person.fill",
                    title: "Profilim",
                    subtitle: "Rozetler ve istatistikler"
                ) {
                    store.navigate(.profile)
                    isOpen = false
                }
                menuRow(
                    icon: "car.fill",
                    title: "Garajım",
                    subtitle: "Araçlar, menzil, istasyonlar"
                ) {
                    store.navigate(.garage)
                    isOpen = false
                }
                menuRow(
                    icon: "gearshape.fill",
                    title: "Ayarlar",
                    subtitle: "Hesap, tema, favoriler"
                ) {
                    store.navigate(.settings)
                    isOpen = false
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            Rectangle()
                .fill(AppTheme.borderLight)
                .frame(height: 1)
                .padding(.horizontal, 12)

            themeToggleCard
                .padding(12)

            VStack(spacing: 2) {
                menuRow(
                    icon: "rectangle.portrait.and.arrow.right",
                    title: "Çıkış yap",
                    tone: .danger
                ) {
                    isOpen = false
                    Task { await auth.logout(store: store) }
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
        .frame(width: 272)
        .background(AppTheme.cardBackground.opacity(0.98))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 12)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text((user?.username ?? "U").prefix(1).uppercased())
                .font(.web(size: 18, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(ProfileAvatarTheme.color(for: avatarColor))
                .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 2) {
                Text(user?.username ?? "Üye")
                    .font(.web(size: 14, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                    .lineLimit(1)
                Text(slugLabel)
                    .font(.web(size: 10, weight: .semibold))
                    .foregroundStyle(AppTheme.stone500)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [AppTheme.stone50, AppTheme.emerald50.opacity(0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.borderLight).frame(height: 1)
        }
    }

    private var slugLabel: String {
        if let slug = user?.memberSlug, !slug.isEmpty {
            return "@\(slug)"
        }
        return user?.email ?? ""
    }

    private var themeToggleCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(preferences.useDarkMode ? "Gündüz modu" : "Gece modu")
                    .font(.web(size: 12, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Text(preferences.useDarkMode ? "Açık temaya geç" : "Koyu temaya geç")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
            Spacer()
            ColorModeSwitch(isDark: preferences.useDarkMode) {
                preferences.useDarkMode.toggle()
            }
        }
        .padding(12)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private enum MenuTone {
        case `default`, danger
    }

    private func menuRow(
        icon: String,
        title: String,
        subtitle: String? = nil,
        tone: MenuTone = .default,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.web(size: 14, weight: .semibold))
                    .foregroundStyle(tone == .danger ? AppTheme.red600 : AppTheme.stone600)
                    .frame(width: 36, height: 36)
                    .background(tone == .danger ? AppTheme.dangerBackground : AppTheme.stone50)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(tone == .danger ? AppTheme.dangerBorder : AppTheme.border)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.web(size: 13, weight: .black))
                        .foregroundStyle(tone == .danger ? AppTheme.red600 : AppTheme.stone800)
                    if let subtitle {
                        Text(subtitle)
                            .font(.web(size: 10, weight: .medium))
                            .foregroundStyle(AppTheme.stone500)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct ColorModeSwitch: View {
    let isDark: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            ZStack(alignment: isDark ? .trailing : .leading) {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: isDark
                                ? [Color(hex: 0x312E81), Color(hex: 0x1E1B4B)]
                                : [Color(hex: 0xE0F2FE), Color(hex: 0xEEF2FF), Color(hex: 0xFFFBEB)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 52, height: 28)
                    .overlay(
                        Capsule().stroke(isDark ? Color(hex: 0x4338CA).opacity(0.5) : Color(hex: 0xBAE6FD))
                    )

                Circle()
                    .fill(.white)
                    .frame(width: 24, height: 24)
                    .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                    .overlay(
                        Group {
                            if isDark {
                                LucideSunIcon(color: Color(hex: 0xF59E0B), size: 14)
                            } else {
                                LucideMoonIcon(color: Color(hex: 0x4F46E5), size: 14)
                            }
                        }
                    )
                    .padding(2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDark ? "Gündüz moduna geç" : "Gece moduna geç")
    }
}

private enum ProfileAvatarTheme {
    static func color(for key: String) -> Color {
        switch key {
        case "indigo": return Color(hex: 0x4F46E5)
        case "amber": return Color(hex: 0xF59E0B)
        case "purple": return Color(hex: 0x9333EA)
        case "stone": return AppTheme.stone900
        default: return AppTheme.emerald500
        }
    }
}
