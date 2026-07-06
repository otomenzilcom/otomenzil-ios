import Foundation
import Observation

@Observable
final class AppNavigationStore {
    var currentView: AppViewID = .home
    var overlay: ShellOverlay?
    var drawerOpen = false
    var homeData: HomeResponse?
    var appSettings: MobileAppSettings?
    var catalogCars: [CarSummary] = []
    var brandLogos: [String: String] = [:]
    var compareList: [CarSummary] = []
    var carDetailCache: [String: CarDetail] = [:]
    var resolvedLogoURL: String?
    var resolvedTagline: String?
    var isLoadingShell = true
    var shellError: String?
    var blogCategoryFilter = "all"
    var blogSearchQuery = ""
    var searchModalOpen = false
    var comparePanelOpen = false
    var mobileFiltersOpen = false
    var galleryExpanded = false
    var pendingSearchQuery = ""
    var selectedBrandName: String?
    var pageLoadingMessage: String?

    var compareCount: Int { compareList.count }

    var settings: MobileAppSettings? { appSettings ?? homeData?.settings }

    var googleClientId: String? {
        let fromSettings = settings?.googleClientId?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let fromSettings, !fromSettings.isEmpty { return fromSettings }
        return nil
    }
    var navigation: NavigationPayload {
        settings?.navigation ?? NavigationDefaults.navigation
    }

    var logoURL: String? {
        logoURL(isDarkMode: AppTheme.isDark)
    }

    func logoURL(isDarkMode: Bool) -> String? {
        if isDarkMode {
            let darkCandidates = [
                settings?.generalLogoDarkUrl,
                appSettings?.generalLogoDarkUrl,
                homeData?.settings?.generalLogoDarkUrl,
            ]
            for candidate in darkCandidates {
                let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !trimmed.isEmpty {
                    return trimmed.replacingOccurrences(of: "http://", with: "https://")
                }
            }
        }

        let fromSettings = settings?.generalLogoUrl?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let fromSettings, !fromSettings.isEmpty {
            return fromSettings.replacingOccurrences(of: "http://", with: "https://")
        }
        return resolvedLogoURL
    }

    var generalTagline: String {
        let api = settings?.generalTagline?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let api, !api.isEmpty { return api }
        if let resolvedTagline, !resolvedTagline.isEmpty { return resolvedTagline }
        return "Türkiye'nin elektrikli araç karşılaştırma platformu"
    }

    var spotlightCards: [SpotlightCard] {
        SiteDataEnricher.buildSpotlightCards(
            from: catalogCars.isEmpty ? (homeData?.featuredCars ?? []) : catalogCars,
            existing: homeData?.spotlightCards
        )
    }

    var bodyTypeCounts: [BodyTypeCount] {
        SiteDataEnricher.buildBodyTypeCounts(
            from: catalogCars,
            existing: homeData?.bodyTypeCounts
        )
    }

    var popularDuels: [CompareDuel] {
        if let duels = homeData?.popularDuels, !duels.isEmpty { return duels }
        return PopularDuelsBuilder.build(from: catalogCars)
    }

    var brandPriceListUrls: [String: String] {
        homeData?.brandPriceListUrls ?? settings?.brandPriceListUrls ?? [:]
    }

    func adSlotConfig(for key: AdSlotKey) -> AdSlotConfig? {
        settings?.adSlots?[key.rawValue]
    }

    var cachedBlogs: [BlogPost] = []

    var filterOptions: FilterOptions? {
        homeData?.filterOptions ?? settings?.filterOptions
    }

    private let api = APIClient()
    private var lastCatalogRefreshAt: Date?

    @MainActor
    @discardableResult
    func bootstrap(skipCacheRestore: Bool = false) async -> Bool {
        let hadCache = skipCacheRestore ? (homeData != nil) : ShellBootstrapCache.apply(to: self)
        isLoadingShell = !hadCache && homeData == nil
        shellError = nil

        do {
            homeData = try await api.fetchHome()
            isLoadingShell = false

            if catalogCars.isEmpty {
                catalogCars = homeData?.featuredCars ?? []
            }

            if cachedBlogs.isEmpty {
                cachedBlogs = homeData?.latestBlogs ?? []
            }

            if brandLogos.isEmpty {
                brandLogos = homeData?.brandLogos ?? [:]
            }

            ShellBootstrapCache.save(from: self)

            Task { @MainActor in
                await self.enrichShellInBackground()
            }

            return true
        } catch {
            if homeData == nil && !hadCache {
                shellError = error.localizedDescription
            }
            isLoadingShell = false
            return hadCache || homeData != nil
        }
    }

    @MainActor
    private func enrichShellInBackground() async {
        async let settingsTask = api.fetchSettings()
        async let carsTask = api.fetchCars(fresh: false)
        async let brandsTask = api.fetchBrandLogos()
        async let blogsTask = api.fetchBlogs()

        if let settings = try? await settingsTask {
            appSettings = settings
        }

        if let cars = try? await carsTask, !cars.isEmpty {
            catalogCars = cars
        }

        if let blogs = try? await blogsTask, !blogs.isEmpty {
            cachedBlogs = blogs
        }

        brandLogos = (try? await brandsTask) ?? homeData?.brandLogos ?? appSettings?.brandLogos ?? brandLogos

        if logoURL == nil, let theme = try? await api.fetchSiteThemeExtras() {
            resolvedLogoURL = theme.logoURL
            resolvedTagline = theme.tagline
        }

        await EpdkStationsData.refreshFromServerIfNeeded()

        ShellBootstrapCache.save(from: self)
    }

    @MainActor
    func refreshHome() async {
        do {
            appSettings = try await api.fetchSettings()
            homeData = try await api.fetchHome()
            catalogCars = (try? await api.fetchCars()) ?? catalogCars
        } catch {
            shellError = error.localizedDescription
        }
    }

    @MainActor
    func refreshCatalog(forceFresh: Bool = false) async {
        if !forceFresh,
           let lastCatalogRefreshAt,
           Date().timeIntervalSince(lastCatalogRefreshAt) < 300 {
            return
        }

        if let cars = try? await api.fetchCars(fresh: forceFresh), !cars.isEmpty {
            catalogCars = cars
            lastCatalogRefreshAt = Date()
            ShellBootstrapCache.save(from: self)
        }
    }

    func cachedCarDetail(for slug: String) -> CarDetail? {
        carDetailCache[slug]
    }

    func cacheCarDetail(_ detail: CarDetail) {
        carDetailCache[detail.id] = detail
    }

    func navigate(_ view: AppViewID) {
        currentView = view
        overlay = nil
        drawerOpen = false
    }

    func openBrand(_ brand: String) {
        selectedBrandName = brand
        navigate(.brands)
    }

    func openCarDetail(_ car: CarSummary) {
        overlay = .car(slug: car.id)
    }

    func openCarDetail(slug: String) {
        overlay = .car(slug: slug)
    }

    func openBlogDetail(_ blog: BlogPost) {
        if currentView != .blog {
            currentView = .blog
        }
        overlay = .blog(slug: blog.id)
    }

    func openBlogDetail(slug: String) {
        if currentView != .blog {
            currentView = .blog
        }
        overlay = .blog(slug: slug)
    }

    func openBlogCategory(_ category: String) {
        blogCategoryFilter = category
        overlay = nil
        navigate(.blog)
    }

    func closeOverlay() {
        overlay = nil
    }

    func openDrawer() {
        drawerOpen = true
    }

    func closeDrawer() {
        drawerOpen = false
    }

    func openSearchModal() {
        searchModalOpen = true
    }

    func closeSearchModal() {
        searchModalOpen = false
    }

    func toggleComparePanel() {
        comparePanelOpen.toggle()
    }

    func closeComparePanel() {
        comparePanelOpen = false
    }

    func isComparing(_ carID: String) -> Bool {
        compareList.contains(where: { $0.id == carID })
    }

    func addToCompare(_ car: CarSummary) {
        guard !isComparing(car.id), compareList.count < 3 else { return }
        compareList.append(car)
    }

    func toggleCompare(_ car: CarSummary) {
        if isComparing(car.id) {
            removeFromCompare(car.id)
        } else {
            addToCompare(car)
        }
    }

    func removeFromCompare(_ carID: String) {
        compareList.removeAll { $0.id == carID }
    }

    func clearCompare() {
        compareList.removeAll()
    }

    func relatedBlogs(for car: CarDetail) -> [BlogPost] {
        let source = cachedBlogs.isEmpty ? (homeData?.latestBlogs ?? []) : cachedBlogs
        let brand = car.brand.lowercased()
        let model = car.model.lowercased()
        let matched = source.filter { blog in
            if let ids = blog.relatedCarIds, ids.contains(car.id) { return true }
            let haystack = "\(blog.title) \(blog.excerpt ?? "") \(blog.tags?.joined(separator: " ") ?? "")".lowercased()
            return haystack.contains(brand) || haystack.contains(model)
        }
        if matched.count >= 2 { return Array(matched.prefix(6)) }
        return Array(source.prefix(6))
    }

    func carSummary(for slug: String) -> CarSummary? {
        catalogCars.first(where: { $0.id == slug })
            ?? homeData?.featuredCars.first(where: { $0.id == slug })
    }
}
