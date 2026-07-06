import Foundation

enum EngineeringLabSimulator {
    enum Temperature: String, CaseIterable {
        case cold
        case mild
    }

    enum Route: String, CaseIterable {
        case city
        case hwy
        case combined
    }

    static func values(for car: CarDetail, temperature: Temperature, route: Route) -> (rangeKm: Int, consumptionWhPerKm: Int) {
        let rangeKey: String
        let consKey: String

        switch (temperature, route) {
        case (.cold, .city): rangeKey = "rangeCityCold"; consKey = "consCityCold"
        case (.cold, .hwy): rangeKey = "rangeHwyCold"; consKey = "consHwyCold"
        case (.cold, .combined): rangeKey = "rangeCombinedCold"; consKey = "consCombinedCold"
        case (.mild, .city): rangeKey = "rangeCityMild"; consKey = "consCityMild"
        case (.mild, .hwy): rangeKey = "rangeHwyMild"; consKey = "consHwyMild"
        case (.mild, .combined): rangeKey = "rangeCombinedMild"; consKey = "consCombinedMild"
        }

        var rangeVal = car.rangeKm ?? 0
        var consVal = 170

        if let raw = specNumber(car, key: rangeKey) {
            rangeVal = raw
        } else if let fallback = CarTechSpecBuilder.labNumericValue(for: car, key: rangeKey) {
            rangeVal = fallback
        }

        if let raw = specNumber(car, key: consKey) {
            consVal = raw
        } else if let fallback = CarTechSpecBuilder.labNumericValue(for: car, key: consKey) {
            consVal = fallback
        }

        return (rangeVal, consVal)
    }

    private static func specNumber(_ car: CarDetail, key: String) -> Int? {
        guard let value = car.techSpecs?[key] else { return nil }
        switch value {
        case .int(let i): return i
        case .double(let d): return Int(d)
        case .string(let s):
            let digits = s.filter { $0.isNumber }
            return Int(digits)
        default: return nil
        }
    }
}
