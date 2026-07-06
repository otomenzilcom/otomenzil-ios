import SwiftUI

// MARK: - Lucide icons (Navbar.tsx / ColorModeToggle.tsx birebir)

private struct LucideStrokeIcon: Shape {
    let draw: (inout Path, CGRect) -> Void

    func path(in rect: CGRect) -> Path {
        var path = Path()
        draw(&path, rect)
        return path
    }
}

struct LucideSearchIcon: View {
    var color: Color = AppTheme.stone600
    var size: CGFloat = 20

    var body: some View {
        LucideStrokeIcon { path, rect in
            let s = min(rect.width, rect.height) / 24
            let ox = rect.midX - 12 * s
            let oy = rect.midY - 12 * s
            path.addEllipse(in: CGRect(x: ox + 3 * s, y: oy + 3 * s, width: 14 * s, height: 14 * s))
            path.move(to: CGPoint(x: ox + 21 * s, y: oy + 21 * s))
            path.addLine(to: CGPoint(x: ox + 16.65 * s, y: oy + 16.65 * s))
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        .frame(width: size, height: size)
    }
}

struct LucideUserIcon: View {
    var color: Color = AppTheme.emerald700
    var size: CGFloat = 20

    var body: some View {
        LucideStrokeIcon { path, rect in
            let s = min(rect.width, rect.height) / 24
            let ox = rect.midX - 12 * s
            let oy = rect.midY - 12 * s
            path.addEllipse(in: CGRect(x: ox + 8 * s, y: oy + 3 * s, width: 8 * s, height: 8 * s))
            path.move(to: CGPoint(x: ox + 5 * s, y: oy + 19 * s))
            path.addLine(to: CGPoint(x: ox + 5 * s, y: oy + 17 * s))
            path.addQuadCurve(to: CGPoint(x: ox + 19 * s, y: oy + 17 * s), control: CGPoint(x: ox + 12 * s, y: oy + 13 * s))
            path.addLine(to: CGPoint(x: ox + 19 * s, y: oy + 19 * s))
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        .frame(width: size, height: size)
    }
}

struct LucideMenuIcon: View {
    var color: Color = AppTheme.stone600
    var size: CGFloat = 22

    var body: some View {
        LucideStrokeIcon { path, rect in
            let s = min(rect.width, rect.height) / 24
            let ox = rect.midX - 12 * s
            let oy = rect.midY - 12 * s
            for y in [6.0, 12.0, 18.0] {
                path.move(to: CGPoint(x: ox + 4 * s, y: oy + y * s))
                path.addLine(to: CGPoint(x: ox + 20 * s, y: oy + y * s))
            }
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        .frame(width: size, height: size)
    }
}

struct LucideMoonIcon: View {
    var color: Color = AppTheme.stone600
    var size: CGFloat = 16

    var body: some View {
        LucideStrokeIcon { path, rect in
            let s = min(rect.width, rect.height) / 24
            let ox = rect.midX - 12 * s
            let oy = rect.midY - 12 * s
            path.move(to: CGPoint(x: ox + 12 * s, y: oy + 3 * s))
            path.addCurve(
                to: CGPoint(x: ox + 21 * s, y: oy + 12 * s),
                control1: CGPoint(x: ox + 16.5 * s, y: oy + 3 * s),
                control2: CGPoint(x: ox + 21 * s, y: oy + 7.5 * s)
            )
            path.addCurve(
                to: CGPoint(x: ox + 12 * s, y: oy + 21 * s),
                control1: CGPoint(x: ox + 21 * s, y: oy + 16.5 * s),
                control2: CGPoint(x: ox + 16.5 * s, y: oy + 21 * s)
            )
            path.addCurve(
                to: CGPoint(x: ox + 3 * s, y: oy + 12 * s),
                control1: CGPoint(x: ox + 7.5 * s, y: oy + 21 * s),
                control2: CGPoint(x: ox + 3 * s, y: oy + 16.5 * s)
            )
            path.addCurve(
                to: CGPoint(x: ox + 12 * s, y: oy + 3 * s),
                control1: CGPoint(x: ox + 3 * s, y: oy + 7.5 * s),
                control2: CGPoint(x: ox + 7.5 * s, y: oy + 3 * s)
            )
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        .frame(width: size, height: size)
    }
}

struct LucideSunIcon: View {
    var color: Color = AppTheme.stone300
    var size: CGFloat = 16

    var body: some View {
        LucideStrokeIcon { path, rect in
            let s = min(rect.width, rect.height) / 24
            let ox = rect.midX - 12 * s
            let oy = rect.midY - 12 * s
            path.addEllipse(in: CGRect(x: ox + 8 * s, y: oy + 8 * s, width: 8 * s, height: 8 * s))
            let rays: [(Double, Double, Double, Double)] = [
                (12, 1, 12, 3), (12, 21, 12, 23), (4.22, 4.22, 5.64, 5.64),
                (18.36, 18.36, 19.78, 19.78), (1, 12, 3, 12), (21, 12, 23, 12),
                (4.22, 19.78, 5.64, 18.36), (18.36, 5.64, 19.78, 4.22),
            ]
            for ray in rays {
                path.move(to: CGPoint(x: ox + ray.0 * s, y: oy + ray.1 * s))
                path.addLine(to: CGPoint(x: ox + ray.2 * s, y: oy + ray.3 * s))
            }
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        .frame(width: size, height: size)
    }
}

struct WebNavLucideButton<Icon: View>: View {
    @ViewBuilder var icon: () -> Icon
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            icon()
                .padding(8)
                .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Web `ColorModeToggle.tsx` — compact: w-9 h-9 rounded-2xl border

struct WebColorModeToggle: View {
    @Bindable var preferences: AppPreferencesStore
    var compact: Bool = true
    var fullWidth: Bool = false

    var body: some View {
        Button {
            preferences.useDarkMode.toggle()
        } label: {
            Group {
                if preferences.useDarkMode {
                    LucideSunIcon(color: AppTheme.stone300, size: 16)
                } else {
                    LucideMoonIcon(color: AppTheme.stone600, size: 16)
                }
            }
            .frame(
                maxWidth: fullWidth ? .infinity : nil,
                minHeight: fullWidth ? 40 : nil
            )
            .frame(width: fullWidth ? nil : (compact ? 36 : 40), height: fullWidth ? 40 : (compact ? 36 : 40))
            .background(preferences.useDarkMode ? Color(hex: 0x22262C) : Color(hex: 0xFAFAF9))
            .overlay(
                RoundedRectangle(cornerRadius: fullWidth ? 12 : 16)
                    .stroke(preferences.useDarkMode ? Color(hex: 0x2F3540) : Color(hex: 0xE5E7EB), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: fullWidth ? 12 : 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(preferences.useDarkMode ? "Açık moda geç" : "Koyu moda geç")
    }
}

struct WebNavLoginButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            LucideUserIcon(color: AppTheme.emerald700, size: 20)
                .padding(8)
                .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Giriş yap")
    }
}

// MARK: - Web mobil launch / gate feature kartı

struct WebFeatureCard: View {
    let icon: String
    let title: String
    let text: String
    var darkSurface: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(darkSurface ? AppTheme.emerald400 : AppTheme.emerald600)
                .frame(width: 40, height: 40)
                .background((darkSurface ? AppTheme.emerald500 : AppTheme.emerald500).opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.emerald400.opacity(0.2))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.web(size: 13, weight: .black))
                    .foregroundStyle(darkSurface ? .white : AppTheme.stone900)
                Text(text)
                    .font(.web(size: 11, weight: .medium))
                    .foregroundStyle(darkSurface ? AppTheme.stone400 : AppTheme.stone500)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(darkSurface ? Color.white.opacity(0.05) : AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(darkSurface ? Color.white.opacity(0.1) : AppTheme.border)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(darkSurface ? 0 : 0.04), radius: 8, y: 3)
    }
}

enum LaunchFeatureCards {
    static let items: [(icon: String, title: String, text: String)] = [
        (
            "car.2.fill",
            "Garajım",
            "Aracını garajına ekle; WLTP menzili, batarya ve port bazlı şarj süresini kişisel panelinden takip et."
        ),
        (
            "arrow.left.arrow.right",
            "Karşılaştırma",
            "En fazla 3 elektrikli modeli yan yana kıyasla; menzil, fiyat ve teknik verileri tek ekranda gör."
        ),
        (
            "bolt.fill",
            "Şarj İstasyonları",
            "Konumuna göre yakın EPDK lisanslı istasyonları bul, haritada gör ve yol tarifi al."
        ),
    ]
}

enum GuestGarageFeatureCards {
    static let items: [(icon: String, title: String, text: String)] = LaunchFeatureCards.items
}

/// Web ShareOptionsDropdown / tarih-yorum pill stili.
struct ShareMetaPillButton: View {
    let title: String
    let systemImage: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(AppTheme.stone500)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AppTheme.cardBackground)
                .overlay(Capsule().stroke(AppTheme.border))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
