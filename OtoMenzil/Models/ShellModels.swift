import Foundation

enum ShellOverlay: Equatable {
    case car(slug: String)
    case blog(slug: String)
}

enum AppViewID: String, Hashable, CaseIterable {
    case home
    case search
    case compare
    case blog
    case stations
    case brands
    case consumption
    case trunk
    case otv
    case mtv
    case vehicleLoan = "vehicle-loan"
    case bestCars = "best-cars"
    case longestRange = "longest-range"
    case lowestConsumption = "lowest-consumption"
    case profile
    case garage
    case settings
    case contact
    case about
    case privacy
    case cookies
    case terms
}

struct NavItem: Codable, Identifiable, Hashable {
    let id: String
    let label: String
    let title: String?
    let icon: String?
    let badge: String?
}

struct NavigationPayload: Codable, Hashable {
    let primary: [NavItem]
    let secondary: [NavItem]
    let heroQuickLinks: [NavItem]
    let rankedGuides: [NavItem]
}

struct MobileAppSettings: Codable {
    let siteName: String?
    let siteUrl: String?
    let generalSiteName: String?
    let generalTagline: String?
    let generalLogoUrl: String?
    let generalLogoDarkUrl: String?
    let themePrimaryColor: String?
    let headerBarTagline: String?
    let headerUpdateLabel: String?
    let homeHeroTitle: String?
    let homeHeroSubtitle: String?
    let homeFeaturedCarsTitle: String?
    let carPriceMin: Int?
    let carPriceMax: Int?
    let carArchiveTitle: String?
    let carArchiveSubtitle: String?
    let carDefaultSort: String?
    let mobileShowBlog: Bool?
    let mobileShowStations: Bool?
    let navigation: NavigationPayload?
    let brandLogos: [String: String]?
    let filterOptions: FilterOptions?
    let ajaxNonce: String?
    let stationsSyncMessage: String?
    let googleClientId: String?
    let comparisonSpecSchema: [ComparisonSpecCategory]?
    let adSlots: [String: AdSlotConfig]?
    let adsensePublisherId: String?
    let brandPriceListUrls: [String: String]?

    enum CodingKeys: String, CodingKey {
        case siteName, siteUrl, generalSiteName, generalTagline
        case generalLogoUrl, generalLogoDarkUrl, themePrimaryColor
        case headerBarTagline, headerUpdateLabel
        case homeHeroTitle, homeHeroSubtitle, homeFeaturedCarsTitle
        case carPriceMin, carPriceMax, carArchiveTitle, carArchiveSubtitle, carDefaultSort
        case mobileShowBlog, mobileShowStations
        case navigation, brandLogos, filterOptions
        case ajaxNonce, stationsSyncMessage, googleClientId, comparisonSpecSchema
        case adSlots, adsensePublisherId, brandPriceListUrls
    }
}

struct FilterOptions: Codable {
    let brands: [String]?
    let bodyTypes: [String]?
    let driveTypes: [String]?
    let segments: [String]?
}

struct SpotlightCard: Codable, Identifiable, Hashable {
    var id: String { car.id }
    let label: String
    let badge: String
    let tone: String
    let car: CarSummary
}

struct BodyTypeCount: Codable, Identifiable, Hashable {
    var id: String { type }
    let type: String
    let count: Int
}

struct CompareDuelCar: Codable, Hashable {
    let id: String
    let name: String
    let brand: String
    let rangeKm: Int?
    let priceTL: Double?
}

struct CompareDuel: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let tag: String?
    let matchReason: String
    let car1: CompareDuelCar
    let car2: CompareDuelCar
}

struct BrandsResponse: Decodable {
    let brandLogos: [String: String]
}

struct BlogCategoryArchive: Codable, Hashable {
    let name: String
    let slug: String
    let description: String
    let emoji: String
    let count: Int
}

struct HomeResponse: Codable {
    let settings: MobileAppSettings?
    let spotlightCards: [SpotlightCard]?
    let featuredCars: [CarSummary]
    let featuredCarsTitle: String?
    let latestBlogs: [BlogPost]
    let blogCategories: [String: BlogCategoryArchive]?
    let brandLogos: [String: String]?
    let bodyTypeCounts: [BodyTypeCount]?
    let popularDuels: [CompareDuel]?
    let filterOptions: FilterOptions?
    let brandPriceListUrls: [String: String]?
}
