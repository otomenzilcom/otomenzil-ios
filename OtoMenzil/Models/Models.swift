import Foundation

struct Car: Identifiable, Codable, Hashable {
    let id: String
    let brand: String
    let model: String
    let year: Int?
    let priceTL: Double?
    let rangeKm: Int?
    let batteryKwh: Double?
    let powerHp: Int?
    let popularity: Int?
    let images: [String]?
    let description: String?

    var title: String {
        "\(brand) \(model)"
    }

    var heroImageURL: URL? {
        guard let first = images?.first, let url = URL(string: first) else { return nil }
        return url
    }

    var priceText: String {
        guard let priceTL, priceTL > 0 else { return "Fiyat sorunuz" }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return (formatter.string(from: NSNumber(value: priceTL)) ?? "\(Int(priceTL))") + " ₺"
    }
}

struct CarsResponse: Codable {
    let cars: [Car]
    let count: Int
}

struct BlogPost: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let excerpt: String?
    let image: String?
    let publishedAt: Int?
    let category: String?

    var imageURL: URL? {
        guard let image, let url = URL(string: image) else { return nil }
        return url
    }
}

struct BlogsResponse: Codable {
    let blogs: [BlogPost]
    let count: Int
}

struct HomePayload: Codable {
    let featuredCars: [Car]
    let latestBlogs: [BlogPost]
}

struct MobileSettings: Codable {
    let siteName: String
    let homeHeroTitle: String?
    let homeHeroSubtitle: String?
}

struct HomeResponse: Codable {
    let settings: MobileSettings
    let featuredCars: [Car]
    let latestBlogs: [BlogPost]
}

enum APIError: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case decodeFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Site adresi hatalı."
        case .badStatus(let code):
            return "Sunucu hatası (\(code))."
        case .decodeFailed:
            return "Veri okunamadı."
        }
    }
}
