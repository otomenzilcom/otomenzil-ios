import Foundation

enum CarCatalogLayout: String {
    case grid
    case list
}

enum CarSortOption: String, CaseIterable {
    case newest
    case popular
    case priceAsc = "price_asc"
    case priceDesc = "price_desc"
    case rangeDesc = "range_desc"
    case accelerationAsc = "acceleration_asc"

    var label: String {
        switch self {
        case .newest: return "Son Eklenen"
        case .popular: return "Tavsiye Edilen (Popülarite)"
        case .priceAsc: return "Fiyat: Artan (Ekonomik)"
        case .priceDesc: return "Fiyat: Azalan (Premium)"
        case .rangeDesc: return "Menzil (En Yüksek)"
        case .accelerationAsc: return "Sıfırdan En Hızlı"
        }
    }
}

enum CarSearchFilters {
    static let defaultPriceFloor = 1_000_000
    static let defaultPriceCeiling = 6_000_000
    static let pageSize = 15

    static func comparablePrice(for car: CarSummary) -> Double {
        if car.trAvailable != false, let price = car.priceTL, price > 0 {
            return price
        }
        return Double(car.rangeKm ?? 0)
    }

    static func filter(
        cars: [CarSummary],
        brand: String,
        bodyType: String,
        query: String,
        minPrice: Int,
        maxPrice: Int,
        minRange: Int,
        minBattery: Double,
        drive: String
    ) -> [CarSummary] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let priceActive = minPrice > defaultPriceFloor || maxPrice < defaultPriceCeiling

        return cars.filter { car in
            if brand != "all", car.brand != brand { return false }
            if bodyType != "all", car.bodyType != bodyType { return false }
            if minRange > 0, (car.rangeKm ?? 0) < minRange { return false }
            if minBattery > 0, (car.batteryKwh ?? 0) < minBattery { return false }
            if drive != "all", !(car.driveType ?? "").localizedCaseInsensitiveContains(drive) { return false }

            if priceActive, car.trAvailable != false, let price = car.priceTL, price > 0 {
                if price < Double(minPrice) || price > Double(maxPrice) { return false }
            }

            if !normalizedQuery.isEmpty {
                let haystack = [
                    car.brand,
                    car.model,
                    car.bodyType ?? "",
                    car.segment ?? "",
                    car.displayTitle,
                ].joined(separator: " ").lowercased()
                if !haystack.contains(normalizedQuery) { return false }
            }

            return true
        }
    }

    static func sort(_ cars: [CarSummary], by option: CarSortOption) -> [CarSummary] {
        switch option {
        case .newest:
            return cars.sorted { ($0.popularity ?? 0) > ($1.popularity ?? 0) }
        case .popular:
            return cars.sorted { ($0.popularity ?? 0) > ($1.popularity ?? 0) }
        case .priceAsc:
            return cars.sorted { comparablePrice(for: $0) < comparablePrice(for: $1) }
        case .priceDesc:
            return cars.sorted { comparablePrice(for: $0) > comparablePrice(for: $1) }
        case .rangeDesc:
            return cars.sorted { ($0.rangeKm ?? 0) > ($1.rangeKm ?? 0) }
        case .accelerationAsc:
            return cars.sorted { ($0.accelerationSec ?? 999) < ($1.accelerationSec ?? 999) }
        }
    }
}
