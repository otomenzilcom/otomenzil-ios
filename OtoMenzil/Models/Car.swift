import Foundation

struct CarCatalogResponse: Decodable {
    let cars: [CarSummary]
    let count: Int
}

struct CarColor: Decodable, Hashable, Identifiable {
    var id: String { "\(name)-\(hex)" }
    let name: String
    let hex: String
}

struct CarSummary: Codable, Identifiable, Hashable {
    let id: String
    let brand: String
    let model: String
    let year: Int?
    let priceTL: Double?
    let priceForeign: String?
    let trAvailable: Bool?
    let rangeKm: Int?
    let batteryKwh: Double?
    let powerHp: Int?
    let accelerationSec: Double?
    let chargingMin: Int?
    let maxSpeedKmh: Int?
    let driveType: String?
    let bodyType: String?
    let segment: String?
    let trunkLiters: Int?
    let popularity: Int?
    let rating: Double?
    let ratingVoteCount: Int?
    let dataVerified: Bool?
    let images: [String]?

    var displayTitle: String {
        if model.lowercased().hasPrefix(brand.lowercased()) {
            return model
        }
        return "\(brand) \(model)"
    }

    var heroImageURL: URL? {
        guard let first = images?.first, !first.isEmpty else { return nil }
        return URL(string: first)
    }

    var priceDisplay: String? {
        guard let priceTL else { return nil }
        return CarPriceFormatter.formatTL(priceTL)
    }

    var rangeDisplay: String? { rangeKm.map { "\($0) km" } }

    var batteryDisplay: String? {
        guard let batteryKwh else { return nil }
        return batteryKwh.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(batteryKwh)) kWh" : String(format: "%.1f kWh", batteryKwh)
    }

    var powerDisplay: String? { powerHp.map { "\($0) HP" } }

    var accelerationDisplay: String? { accelerationSec.map { String(format: "%.1f sn", $0) } }

    var consumptionDisplay: String? {
        guard let rangeKm, rangeKm > 0, let batteryKwh else { return nil }
        return String(format: "%.1f kWh/100km", batteryKwh / Double(rangeKm) * 100)
    }

    var chargingDisplay: String? {
        guard let chargingMin else { return nil }
        return "\(chargingMin) dk"
    }
}

struct CarDetail: Decodable, Identifiable {
    let id: String
    let brand: String
    let model: String
    let year: Int?
    let priceTL: Double?
    let priceForeign: String?
    let trAvailable: Bool?
    let rangeKm: Int?
    let batteryKwh: Double?
    let powerHp: Int?
    let accelerationSec: Double?
    let chargingMin: Int?
    let maxSpeedKmh: Int?
    let driveType: String?
    let bodyType: String?
    let trunkLiters: Int?
    let torqueNm: Int?
    let warrantyYears: Int?
    let segment: String?
    let description: String?
    let images: [String]?
    let colors: [CarColor]?
    let rating: Double?
    let ratingVoteCount: Int?
    let dataVerified: Bool?
    let techSpecs: [String: JSONValue]?

    var displayTitle: String {
        if model.lowercased().hasPrefix(brand.lowercased()) {
            return model
        }
        return "\(brand) \(model)"
    }

    var galleryURLs: [URL] {
        (images ?? []).compactMap { URL(string: $0) }
    }

    var soldInTurkey: Bool {
        trAvailable != false
    }
}

extension CarDetail {
    init(summary: CarSummary) {
        self.init(
            id: summary.id,
            brand: summary.brand,
            model: summary.model,
            year: summary.year,
            priceTL: summary.priceTL,
            priceForeign: summary.priceForeign,
            trAvailable: summary.trAvailable,
            rangeKm: summary.rangeKm,
            batteryKwh: summary.batteryKwh,
            powerHp: summary.powerHp,
            accelerationSec: summary.accelerationSec,
            chargingMin: summary.chargingMin,
            maxSpeedKmh: summary.maxSpeedKmh,
            driveType: summary.driveType,
            bodyType: summary.bodyType,
            trunkLiters: summary.trunkLiters,
            torqueNm: nil,
            warrantyYears: nil,
            segment: summary.segment,
            description: nil,
            images: summary.images,
            colors: nil,
            rating: summary.rating,
            ratingVoteCount: summary.ratingVoteCount,
            dataVerified: summary.dataVerified,
            techSpecs: nil
        )
    }
}

extension CarSummary {
    init(detail: CarDetail) {
        self.init(
            id: detail.id,
            brand: detail.brand,
            model: detail.model,
            year: detail.year,
            priceTL: detail.priceTL,
            priceForeign: detail.priceForeign,
            trAvailable: detail.trAvailable,
            rangeKm: detail.rangeKm,
            batteryKwh: detail.batteryKwh,
            powerHp: detail.powerHp,
            accelerationSec: detail.accelerationSec,
            chargingMin: detail.chargingMin,
            maxSpeedKmh: detail.maxSpeedKmh,
            driveType: detail.driveType,
            bodyType: detail.bodyType,
            segment: detail.segment,
            trunkLiters: detail.trunkLiters,
            popularity: nil,
            rating: detail.rating,
            ratingVoteCount: detail.ratingVoteCount,
            dataVerified: detail.dataVerified,
            images: detail.images
        )
    }
}

enum JSONValue: Decodable, Hashable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([JSONValue])
    case object([String: JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else {
            self = .null
        }
    }
}
