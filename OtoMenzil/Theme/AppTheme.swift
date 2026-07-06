import SwiftUI

enum AppTheme {
    static let darkModeStorageKey = "otomenzil.pref.darkMode"

    private(set) static var isDark: Bool = false

    static func syncDarkMode(_ isDarkMode: Bool) {
        isDark = isDarkMode
    }

    static var resolvedIsDark: Bool {
        isDark
    }

    // Web index.css custom emerald scale
    static let emerald400 = Color(hex: 0x34D399)
    static let emerald500 = Color(hex: 0x16A34A)
    static let emerald600 = Color(hex: 0x15803D)
    static let emerald700 = Color(hex: 0x166534)
    static let emerald800 = Color(hex: 0x065F46)
    static let emerald950 = Color(hex: 0x022C22)
    static let emerald250 = Color(hex: 0xA7F3D0)
    static let emerald = emerald600

    static var emerald50: Color { isDark ? emerald950.opacity(0.4) : Color(hex: 0xECFDF5) }
    static var emerald100: Color { isDark ? emerald800.opacity(0.55) : Color(hex: 0xD1FAE5) }
    static var tabBarActiveBackground: Color { isDark ? emerald950.opacity(0.4) : emerald50 }
    static var tabBarActiveForeground: Color { isDark ? emerald400 : emerald600 }
    static var tabBarInactiveForeground: Color { isDark ? Color(hex: 0xEEF0F3) : stone900 }
    static var tabBarSurface: Color { isDark ? cardBackground.opacity(0.9) : Color.white.opacity(0.9) }
    static var tabBarBorder: Color { isDark ? border.opacity(0.8) : Color(hex: 0xE5E7EB).opacity(0.7) }
    static var drawerMutedHeader: Color { isDark ? Color(hex: 0x22262C).opacity(0.5) : stone50.opacity(0.5) }

    static var pageBackground: Color { isDark ? Color(hex: 0x0F1114) : Color(hex: 0xF4F5F7) }
    static var detailBackground: Color { isDark ? Color(hex: 0x0F1114) : Color(hex: 0xF8F9FC) }
    static var inputBackground: Color { isDark ? Color(hex: 0x22262C) : Color(hex: 0xF8F9FA) }
    static var heroBackground: Color { isDark ? Color(hex: 0x1A1D22) : Color.white }
    static var cardBackground: Color { isDark ? Color(hex: 0x1A1D22) : Color.white }
    static var navBackground: Color { isDark ? Color(hex: 0x1A1D22) : Color.white }
    static var elevatedSurface: Color { isDark ? Color(hex: 0x22262C) : Color(hex: 0xF1F5F9) }

    static let stone950 = Color(hex: 0x0C0A09)

    static var stone900: Color { isDark ? Color(hex: 0xF5F5F4) : Color(hex: 0x1C1917) }
    static var stone850: Color { isDark ? Color(hex: 0xE7E5E4) : Color(hex: 0x292524) }
    static var stone800: Color { isDark ? Color(hex: 0xD6D3D1) : Color(hex: 0x292524) }
    static var stone750: Color { isDark ? Color(hex: 0xA8A29E) : Color(hex: 0x44403C) }
    static var stone700: Color { isDark ? Color(hex: 0xD6D3D1) : Color(hex: 0x44403C) }
    static var stone650: Color { isDark ? Color(hex: 0xA8A29E) : Color(hex: 0x57534E) }
    static var stone600: Color { isDark ? Color(hex: 0xA8A29E) : Color(hex: 0x57534E) }
    static var stone550: Color { isDark ? Color(hex: 0x78716C) : Color(hex: 0x78716C) }
    static var stone500: Color { isDark ? Color(hex: 0x78716C) : Color(hex: 0x78716C) }
    static var stone450: Color { isDark ? Color(hex: 0x57534E) : Color(hex: 0xA8A29E) }
    static var stone400: Color { isDark ? Color(hex: 0x57534E) : Color(hex: 0xA8A29E) }
    static var stone300: Color { isDark ? Color(hex: 0x44403C) : Color(hex: 0xD6D3D1) }
    static var stone100: Color { isDark ? Color(hex: 0x2A3038) : Color(hex: 0xF5F5F4) }
    static var stone50: Color { isDark ? Color(hex: 0x22262C) : Color(hex: 0xFAFAF9) }

    static var border: Color { isDark ? Color(hex: 0x2F3540) : Color(hex: 0xE5E7EB) }
    static var borderLight: Color { isDark ? Color(hex: 0x252A32) : Color(hex: 0xF3F4F6) }
    static var subnavBackground: Color { isDark ? Color(hex: 0x1A1D22).opacity(0.95) : Color(hex: 0xFAFAF9).opacity(0.5) }

    static let red600 = Color(hex: 0xDC2626)
    static let sky500 = Color(hex: 0x0EA5E9)
    static var sky50: Color { isDark ? Color(hex: 0x0C4A6E).opacity(0.35) : Color(hex: 0xF0F9FF) }
    static var amber50: Color { isDark ? Color(hex: 0x78350F).opacity(0.35) : Color(hex: 0xFFFBEB) }
    static let amber200 = Color(hex: 0xFDE68A)
    static let amber800 = Color(hex: 0x92400E)
    static let rose500 = Color(hex: 0xF43F5E)

    static var dangerBackground: Color { isDark ? Color(hex: 0x450A0A).opacity(0.45) : Color(hex: 0xFEF2F2) }
    static var dangerBorder: Color { isDark ? Color(hex: 0x7F1D1D) : Color(hex: 0xFECACA) }
    static var dangerForeground: Color { isDark ? Color(hex: 0xFCA5A5) : Color(hex: 0xDC2626) }
    static var garageTintBackground: Color { isDark ? Color(hex: 0x4C0519).opacity(0.35) : Color(hex: 0xFFF1F2) }
    static var garageTintBorder: Color { isDark ? Color(hex: 0x881337) : Color(hex: 0xFECDD3) }

    static var inverseButtonBackground: Color { isDark ? Color(hex: 0xE7E5E4) : stone950 }
    static var inverseButtonForeground: Color { isDark ? stone950 : .white }

    static var heroOverlayFill: Color { isDark ? Color.white.opacity(0.08) : Color.white.opacity(0.05) }
    static var heroOverlayStroke: Color { isDark ? Color.white.opacity(0.14) : Color.white.opacity(0.1) }
    static var galleryControlBackground: Color { isDark ? cardBackground.opacity(0.96) : Color.white.opacity(0.95) }
    static var imagePlaceholder: Color { isDark ? stone100 : Color(hex: 0xE7E5E4) }
    static var scrim: Color { isDark ? Color.black.opacity(0.55) : stone950.opacity(0.6) }

    static let cardRadius: CGFloat = 24
    static let innerRadius: CGFloat = 16
    static let buttonRadius: CGFloat = 12

    static let heroGradient = LinearGradient(
        colors: [emerald600, Color(hex: 0x14B8A6)],
        startPoint: .leading,
        endPoint: .trailing
    )
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

// MARK: - Web birebir ortak bileşenler

struct WebEmeraldBadge: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.web(size: 10, weight: .black))
            .tracking(0.8)
            .foregroundStyle(AppTheme.emerald700)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(AppTheme.emerald50)
            .overlay(Capsule().stroke(AppTheme.emerald100))
            .clipShape(Capsule())
    }
}

struct WebSectionHeader: View {
    let badge: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(badge.uppercased())
                .font(.web(size: 10, weight: .black))
                .tracking(1)
                .foregroundStyle(AppTheme.emerald600)
            Text(title)
                .font(.web(size: 24, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            if let subtitle {
                Text(subtitle)
                    .font(.web(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct WebPrimaryButton: View {
    let title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(.web(size: 11, weight: .black))
                .tracking(1.2)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.emerald600)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
        }
        .buttonStyle(.plain)
    }
}

struct WebCardAccentBar: View {
    var width: CGFloat = 5
    var color: Color = AppTheme.emerald500

    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(color)
            .frame(width: width)
    }
}

struct WebGarageButton: View {
    var isFavorite: Bool
    var variant: Variant
    var guestHint = false
    var busy = false
    var busyAction: String?
    var action: () -> Void

    enum Variant { case overlay, compact }

    var body: some View {
        Group {
            if variant == .compact {
                compactButton
            } else {
                overlayButton
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: busy)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: isFavorite)
    }

    private var overlayButton: some View {
        Button(action: action) {
            Group {
                if busy {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(Color(hex: 0xE11D48))
                } else {
                    Image(systemName: isFavorite || guestHint ? "heart.fill" : "heart")
                        .font(.web(size: 14, weight: .bold))
                        .foregroundStyle(isFavorite || guestHint ? Color(hex: 0xF43F5E) : AppTheme.stone400)
                }
            }
            .frame(width: 32, height: 32)
            .background(AppTheme.cardBackground.opacity(0.95))
            .overlay(Circle().stroke(AppTheme.border, lineWidth: 1))
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
            .scaleEffect(busy ? 0.94 : 1)
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    private var compactButton: some View {
        VStack(spacing: 4) {
            Button(action: action) {
                HStack(spacing: 6) {
                    Image(systemName: isFavorite || guestHint ? "heart.fill" : "heart")
                        .font(.web(size: 11, weight: .bold))
                    Text(compactLabel)
                        .font(.web(size: 10, weight: .black))
                        .textCase(.uppercase)
                }
                .foregroundStyle(isFavorite || guestHint ? Color(hex: 0xE11D48) : AppTheme.stone600)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isFavorite || guestHint ? AppTheme.garageTintBackground : AppTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isFavorite || guestHint ? AppTheme.garageTintBorder : AppTheme.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            if guestHint {
                Text("Garaj özelliği üyelere özel — giriş yapın.")
                    .font(.web(size: 9, weight: .bold))
                    .foregroundStyle(Color(hex: 0xE11D48))
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var compactLabel: String {
        if guestHint { return "Giriş Yapın" }
        return isFavorite ? "Garajda" : "Garaja Ekle"
    }
}

typealias WebFavoriteButton = WebGarageButton

struct WebFavoriteOverlayButton: View {
    var isFavorite: Bool
    var guestHint = false
    var busy = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if busy {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(Color(hex: 0xF59E0B))
                } else {
                    Image(systemName: isFavorite || guestHint ? "star.fill" : "star")
                        .font(.web(size: 14, weight: .bold))
                        .foregroundStyle(isFavorite || guestHint ? Color(hex: 0xF59E0B) : AppTheme.stone400)
                }
            }
            .frame(width: 32, height: 32)
            .background(AppTheme.cardBackground.opacity(0.95))
            .overlay(Circle().stroke(AppTheme.border, lineWidth: 1))
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
            .scaleEffect(busy ? 0.94 : 1)
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: isFavorite)
    }
}
