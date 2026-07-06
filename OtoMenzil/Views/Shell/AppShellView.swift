import SwiftUI

struct AppShellView: View {
    @State private var store = AppNavigationStore()
    @State private var auth = AuthStore()
    @State private var campaigns = MobileCampaignManager()
    @State private var profileMenuOpen = false
    @State private var preferences = AppPreferencesStore()
    @State private var bootstrapDone = false
    @State private var skipLaunchCatalogRefresh = true
    @State private var launchAuthDismissed = false
    @State private var shellToastMessage: String?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ThemeTokenReader(preferences: preferences) {
            ZStack {
                VStack(spacing: 0) {
                    SiteNavbarView(store: store, auth: auth, preferences: preferences, profileMenuOpen: $profileMenuOpen)
                    shellContent
                        .allowsHitTesting(!store.drawerOpen)
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            if !auth.showModal && !auth.pendingUsernameSetup && !auth.pendingGarageOnboarding && (auth.isLoggedIn || launchAuthDismissed) && !store.drawerOpen && !store.mobileFiltersOpen && !store.galleryExpanded {
                                BottomTabBarView(store: store, auth: auth, preferences: preferences)
                            }
                        }
                }

                MobileDrawerView(store: store, auth: auth, preferences: preferences)
                    .zIndex(store.drawerOpen ? 140 : 0)

                if auth.showModal {
                    AuthModalView(auth: auth, googleClientId: store.googleClientId)
                        .zIndex(120)
                }

                if bootstrapDone && !auth.isLoggedIn && !launchAuthDismissed {
                    AuthLaunchView(auth: auth, googleClientId: store.googleClientId) {
                        launchAuthDismissed = true
                    }
                    .transition(.opacity)
                    .zIndex(130)
                }

                if auth.pendingUsernameSetup {
                    UsernameOnboardingView(auth: auth)
                        .zIndex(126)
                }

                if auth.pendingGarageOnboarding {
                    GarageOnboardingView(store: store, auth: auth)
                        .zIndex(125)
                }

                if store.searchModalOpen {
                    AdvancedSearchModalView(store: store, auth: auth) {
                        store.closeSearchModal()
                    }
                    .zIndex(110)
                }

                if store.comparePanelOpen {
                    comparePanelOverlay
                        .zIndex(105)
                }

                if profileMenuOpen {
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .onTapGesture { profileMenuOpen = false }
                        .zIndex(150)

                    ProfileMenuPopover(store: store, auth: auth, preferences: preferences, isOpen: $profileMenuOpen)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(.top, 58)
                        .padding(.trailing, 56)
                        .zIndex(151)
                }

                if let popup = campaigns.activePopup {
                    MobileCampaignPopupView(popup: popup) {
                        campaigns.dismissPopup(popup)
                    } onAction: { url in
                        if let slug = url.pathComponents.last(where: { !$0.isEmpty && $0 != "arac" }) {
                            store.openCarDetail(slug: slug)
                        }
                    }
                    .zIndex(100)
                }

                if let loadingMessage = store.pageLoadingMessage {
                    PageLoadingOverlay(message: loadingMessage)
                        .zIndex(200)
                }

                if let shellToastMessage {
                    ToastBannerView(message: shellToastMessage)
                        .padding(.top, 8)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(210)
                }
            }
            .background(AppTheme.pageBackground)
        }
        .preferredColorScheme(preferences.useDarkMode ? .dark : .light)
        .onChange(of: preferences.useDarkMode) { _, isDark in
            AppTheme.syncDarkMode(isDark)
        }
        .webTypography()
        .animation(.easeInOut(duration: 0.25), value: shellToastMessage)
        .task {
            let cacheApplied = ShellBootstrapCache.apply(to: store) || store.homeData != nil
            bootstrapDone = cacheApplied
            if cacheApplied {
                store.isLoadingShell = false
            }

            async let shellReady = store.bootstrap(skipCacheRestore: cacheApplied)
            Task { await auth.bootstrap(nonceFromSettings: store.settings?.ajaxNonce) }
            Task { await campaigns.bootstrap() }
            _ = await shellReady
            bootstrapDone = true
        }
        .onChange(of: auth.isLoggedIn) { _, loggedIn in
            if loggedIn {
                launchAuthDismissed = true
            }
        }
        .onChange(of: auth.logoutToastMessage) { _, message in
            guard let message else { return }
            shellToastMessage = message
            auth.logoutToastMessage = nil
            Task {
                try? await Task.sleep(for: .seconds(2.5))
                await MainActor.run { shellToastMessage = nil }
            }
        }
        .onChange(of: auth.favoriteToastMessage) { _, message in
            guard let message else { return }
            shellToastMessage = message
            auth.favoriteToastMessage = nil
            Task {
                try? await Task.sleep(for: .seconds(2.5))
                await MainActor.run { shellToastMessage = nil }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    if skipLaunchCatalogRefresh {
                        skipLaunchCatalogRefresh = false
                        await campaigns.refreshPopup()
                        return
                    }
                    await store.refreshCatalog(forceFresh: false)
                    await campaigns.refreshPopup()
                }
            }
        }
        .onChange(of: store.currentView) { _, _ in
            profileMenuOpen = false
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.9), value: store.overlay != nil)
        .onReceive(NotificationCenter.default.publisher(for: .pushTokenDidUpdate)) { output in
            if output.object is String {
                Task { await campaigns.bootstrap() }
            }
        }
    }

    private var comparePanelOverlay: some View {
        ZStack(alignment: .topTrailing) {
            AppTheme.stone950.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { store.closeComparePanel() }

            CompareMenuPanelView(store: store) {
                store.closeComparePanel()
                store.navigate(.compare)
            }
            .frame(width: min(340, UIScreen.main.bounds.width - 24))
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
            .padding(.top, 72)
            .padding(.trailing, 12)
        }
    }

    @ViewBuilder
    private var shellContent: some View {
        if !bootstrapDone && store.homeData == nil && store.catalogCars.isEmpty {
            AppBootstrapView()
        } else if store.homeData == nil && store.catalogCars.isEmpty {
            ErrorStateView(message: store.shellError ?? "Ana sayfa verileri yüklenemedi.") {
                Task {
                    bootstrapDone = false
                    await store.bootstrap(skipCacheRestore: store.homeData != nil)
                    bootstrapDone = true
                }
            }
        } else if let overlay = store.overlay {
            Group {
                switch overlay {
                case .car(let slug):
                    CarDetailView(store: store, auth: auth, preferences: preferences, slug: slug)
                        .id(slug)
                case .blog(let slug):
                    BlogDetailView(store: store, auth: auth, preferences: preferences, slug: slug)
                }
            }
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        } else {
            Group {
                mainContent
            }
            .transition(.opacity.combined(with: .offset(y: 6)))
            .animation(.spring(response: 0.38, dampingFraction: 0.9), value: store.currentView)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.pageBackground)
        }
    }

    @ViewBuilder
    private var mainContent: some View {
        switch store.currentView {
        case .home:
            WebHomeView(store: store, auth: auth)
        case .search:
            CarSearchView(store: store, auth: auth)
        case .blog:
            BlogArchiveView(store: store)
        case .compare:
            CompareView(store: store, auth: auth)
        case .brands:
            BrandsView(store: store, auth: auth)
        case .bestCars, .longestRange, .lowestConsumption, .trunk:
            RankedCarsView(store: store, auth: auth, mode: store.currentView)
        case .otv:
            OtvExemptionView(store: store)
        case .mtv:
            MtvCalculationView(store: store)
        case .stations:
            StationsView(store: store, auth: auth)
        case .consumption:
            ConsumptionCalculationView(store: store)
        case .vehicleLoan:
            VehicleLoanView(store: store)
        case .profile:
            ProfileView(store: store, auth: auth)
        case .garage:
            GarageView(store: store, auth: auth)
        case .settings:
            AccountSettingsView(store: store, auth: auth, preferences: preferences)
        case .contact:
            ContactView(auth: auth)
        case .about, .privacy, .cookies, .terms:
            LegalPageView(view: store.currentView, isDarkMode: preferences.useDarkMode) { view in
                store.navigate(view)
            }
        }
    }
}
