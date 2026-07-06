import SwiftUI

struct ToolsSubnavView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var preferences: AppPreferencesStore

    @State private var pingActive = false
    @State private var scrollTargetId: String?

    private var secondaryItems: [NavItem] {
        store.navigation.secondary
    }

    var body: some View {
        HStack(spacing: 8) {
            scrollButton(systemName: "chevron.left") {
                scrollTools(direction: .left)
            }

            robotLabel

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(secondaryItems, id: \.self) { item in
                            if let view = AppViewID(rawValue: item.id) {
                                ToolChip(
                                    title: item.label,
                                    badge: item.badge,
                                    icon: item.icon,
                                    isActive: store.currentView == view,
                                    isDarkMode: preferences.useDarkMode
                                ) {
                                    store.navigate(view)
                                }
                                .id(item.id)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onAppear {
                    if scrollTargetId == nil {
                        scrollTargetId = activeItemId ?? secondaryItems.first?.id
                    }
                }
                .onChange(of: scrollTargetId) { _, target in
                    guard let target else { return }
                    proxy.scrollTo(target, anchor: .center)
                }
            }

            scrollButton(systemName: "chevron.right") {
                scrollTools(direction: .right)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(AppTheme.subnavBackground)
        .overlay(alignment: .top) {
            Rectangle().fill(AppTheme.borderLight).frame(height: 1)
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.borderLight).frame(height: 1)
        }
        .onAppear {
            if scrollTargetId == nil {
                scrollTargetId = activeItemId ?? secondaryItems.first?.id
            }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: false)) {
                pingActive = true
            }
        }
    }

    private var activeItemId: String? {
        secondaryItems.first(where: { AppViewID(rawValue: $0.id) == store.currentView })?.id
    }

    private enum ScrollDirection { case left, right }

    private func scrollTools(direction: ScrollDirection) {
        guard !secondaryItems.isEmpty else { return }

        let currentIndex: Int
        if let anchor = scrollTargetId,
           let idx = secondaryItems.firstIndex(where: { $0.id == anchor }) {
            currentIndex = idx
        } else if let activeItemId,
                  let idx = secondaryItems.firstIndex(where: { $0.id == activeItemId }) {
            currentIndex = idx
        } else {
            currentIndex = 0
        }

        let nextIndex: Int
        switch direction {
        case .left:
            nextIndex = max(currentIndex - 1, 0)
        case .right:
            nextIndex = min(currentIndex + 1, secondaryItems.count - 1)
        }

        guard nextIndex != currentIndex else { return }
        scrollTargetId = secondaryItems[nextIndex].id
    }

    private var robotLabel: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(AppTheme.stone400.opacity(0.75))
                    .frame(width: 12, height: 12)
                    .scaleEffect(pingActive ? 1.6 : 1)
                    .opacity(pingActive ? 0 : 0.75)
                Circle()
                    .fill(AppTheme.stone600)
                    .frame(width: 6, height: 6)
            }
            .frame(width: 12, height: 12)
            Text("Robotlar:")
                .font(.web(size: 10, weight: .bold))
                .foregroundStyle(AppTheme.stone500)
                .textCase(.uppercase)
                .tracking(0.8)
                .lineLimit(1)
        }
        .fixedSize()
    }

    private func scrollButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.stone500)
                .frame(width: 32, height: 32)
                .background(preferences.useDarkMode ? Color(hex: 0x22262C) : AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

private struct ToolChip: View {
    let title: String
    let badge: String?
    let icon: String?
    let isActive: Bool
    let isDarkMode: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: NavIconHelper.systemName(for: icon))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isActive ? .white : AppTheme.stone550)
                Text(title.uppercased())
                    .font(.web(size: 11, weight: .black))
                    .tracking(0.5)
                    .lineLimit(1)
                if let badge, !badge.isEmpty {
                    Text(badge.uppercased())
                        .font(.web(size: 8, weight: .black))
                        .foregroundStyle(isActive ? .white : AppTheme.stone600)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(isActive ? AppTheme.stone800 : AppTheme.stone100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(isActive ? Color.clear : AppTheme.borderLight)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            .foregroundStyle(isActive ? .white : AppTheme.stone750)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isActive ? AppTheme.stone950 : (isDarkMode ? Color(hex: 0x22262C) : AppTheme.cardBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isActive ? AppTheme.stone950 : AppTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
