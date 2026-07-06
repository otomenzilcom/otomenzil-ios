import SwiftUI

/// Web `MobileBottomTabBar.tsx` birebir.
struct BottomTabBarView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore

    private struct TabItem: Identifiable {
        let id: String
        let title: String
        let icon: String
        let action: () -> Void
        var isActive: (AppNavigationStore) -> Bool = { _ in false }
    }

    private var tabs: [TabItem] {
        [
            TabItem(
                id: "home",
                title: "Ana Sayfa",
                icon: "house.fill",
                action: { store.navigate(.home) },
                isActive: { $0.currentView == .home && $0.overlay == nil }
            ),
            TabItem(
                id: "search",
                title: "Ara",
                icon: "magnifyingglass",
                action: { store.openSearchModal() },
                isActive: { $0.searchModalOpen }
            ),
            TabItem(
                id: "cars",
                title: "Araçlar",
                icon: "car.fill",
                action: { store.navigate(.search) },
                isActive: { $0.currentView == .search && !$0.searchModalOpen && $0.overlay == nil }
            ),
            TabItem(
                id: "compare",
                title: "Karşılaştır",
                icon: "arrow.left.arrow.right",
                action: { store.navigate(.compare) },
                isActive: { $0.currentView == .compare && $0.overlay == nil }
            ),
            TabItem(
                id: "blog",
                title: "Blog",
                icon: "newspaper.fill",
                action: { store.navigate(.blog) },
                isActive: { $0.currentView == .blog && $0.overlay == nil }
            ),
            TabItem(
                id: "garage",
                title: "Garajım",
                icon: "car.front.waves.up.fill",
                action: { store.navigate(.garage) },
                isActive: { $0.currentView == .garage && $0.overlay == nil }
            ),
        ]
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(tabs) { tab in
                tabButton(tab)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background {
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule(style: .continuous)
                        .fill(AppTheme.tabBarSurface)
                }
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(AppTheme.tabBarBorder, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.18), radius: 20, y: 12)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private func tabButton(_ tab: TabItem) -> some View {
        let active = tab.isActive(store)

        Button(action: tab.action) {
            VStack(spacing: 2) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: tab.icon)
                        .font(.system(size: 18, weight: active ? .bold : .semibold))
                        .frame(height: 18)

                    if tab.id == "compare", store.compareCount > 0 {
                        Text("\(min(store.compareCount, 9))")
                            .font(.web(size: 8, weight: .black))
                            .foregroundStyle(.white)
                            .frame(minWidth: 14, minHeight: 14)
                            .background(AppTheme.emerald600)
                            .clipShape(Capsule())
                            .offset(x: 8, y: -6)
                    } else if tab.id == "garage", !auth.garageCarIds.isEmpty {
                        Circle()
                            .fill(AppTheme.emerald500)
                            .frame(width: 7, height: 7)
                            .overlay(
                                Circle()
                                    .stroke(preferences.useDarkMode ? AppTheme.cardBackground : .white, lineWidth: 2)
                            )
                            .offset(x: 6, y: -4)
                    }
                }

                Text(tab.title)
                    .font(.web(size: 8, weight: .black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .foregroundStyle(active ? AppTheme.tabBarActiveForeground : AppTheme.tabBarInactiveForeground)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 6)
            .background {
                if active {
                    Capsule(style: .continuous)
                        .fill(AppTheme.tabBarActiveBackground)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
