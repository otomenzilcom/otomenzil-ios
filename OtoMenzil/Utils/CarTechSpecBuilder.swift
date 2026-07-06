import Foundation

struct ComparisonSpecDefinition: Codable, Hashable {
    let label: String
    let key: String
    let unit: String?
}

struct ComparisonSpecCategory: Codable, Hashable {
    let categoryName: String
    let specs: [ComparisonSpecDefinition]
}

enum CarTechSpecBuilder {
    private static let excludedCategories: Set<String> = [
        "Güvenlik Puanları (Euro NCAP)",
        "Boyutlar ve Ağırlık Seviyeleri",
    ]

    private static let excludedKeys: Set<String> = [
        "platformName", "dedicatedPlatform", "turningCircle", "roofRails",
    ]

    static func schema(from settings: MobileAppSettings?) -> [ComparisonSpecCategory] {
        let fromAPI = settings?.comparisonSpecSchema?.filter { !$0.specs.isEmpty } ?? []
        let raw = fromAPI.isEmpty ? defaultSchema : fromAPI
        return raw
            .filter { !excludedCategories.contains($0.categoryName) }
            .map { group in
                ComparisonSpecCategory(
                    categoryName: group.categoryName,
                    specs: group.specs.filter { !excludedKeys.contains($0.key) }
                )
            }
            .filter { !$0.specs.isEmpty }
    }

    static func groups(for car: CarDetail, settings: MobileAppSettings?) -> [(String, [(String, String)])] {
        schema(from: settings).map { category in
            let rows = category.specs.map { spec in
                (spec.label, formattedValue(for: car, key: spec.key, unit: spec.unit))
            }
            return (category.categoryName, rows)
        }
    }

    static func labNumericValue(for car: CarDetail, key: String) -> Int? {
        if let manual = manualValue(car: car, key: key), let value = Int(manual.filter { $0.isNumber }) {
            return value
        }
        if let auto = autoValue(car: car, key: key), let value = Int(auto.filter { $0.isNumber }) {
            return value
        }
        return nil
    }

    static func formattedValue(for car: CarDetail, key: String, unit: String?) -> String {
        if let manual = manualValue(car: car, key: key) {
            return appendUnit(manual, unit: unit)
        }
        if let auto = autoValue(car: car, key: key) {
            return appendUnit(formatPrimitive(auto), unit: unit)
        }
        return "—"
    }

    private static func manualValue(car: CarDetail, key: String) -> String? {
        guard let specs = car.techSpecs, let raw = specs[key] else { return nil }
        switch raw {
        case .string(let s):
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case .int(let i): return "\(i)"
        case .double(let d): return formatPrimitive(d)
        case .bool(let b): return b ? "Evet" : "Hayır"
        default: return nil
        }
    }

    private static func autoValue(car: CarDetail, key: String) -> String? {
        switch key {
        case "accel_0_100":
            return car.accelerationSec.map { String(format: "%.1f", $0) }
        case "maxSpeed":
            return car.maxSpeedKmh.map(String.init)
        case "maxPower":
            return car.powerHp.map(String.init)
        case "maxTorque":
            return car.torqueNm.map(String.init)
        case "batteryTotal", "batteryUsable":
            return car.batteryKwh.map { String(format: "%.1f", $0) }
        case "dcTime":
            return car.chargingMin.map(String.init)
        case "trunkSpaceMin":
            return car.trunkLiters.map(String.init)
        case "warrantyYearsSpec":
            return car.warrantyYears.map(String.init)
        case "rangeCombinedMild", "realAvgRange":
            return car.rangeKm.map(String.init)
        case "rangeCityMild":
            return car.rangeKm.map { String(Int(Double($0) * 1.08)) }
        case "rangeHwyMild":
            return car.rangeKm.map { String(Int(Double($0) * 0.82)) }
        case "rangeCityCold", "rangeCombinedCold":
            return car.rangeKm.map { String(Int(Double($0) * 0.78)) }
        case "rangeHwyCold":
            return car.rangeKm.map { String(Int(Double($0) * 0.68)) }
        case "avgCons":
            guard let range = car.rangeKm, range > 0, let battery = car.batteryKwh else { return nil }
            return String(format: "%.1f", battery / Double(range) * 100)
        case "acPower":
            return "11"
        case "acTime":
            guard let battery = car.batteryKwh else { return nil }
            return String(format: "%.1f saat", battery / 11)
        case "dcMaxPower":
            return "150"
        case "dcAvgPower":
            return "93"
        case "batteryUsable":
            return car.batteryKwh.map { String(format: "%.1f", $0 * 0.93) }
        case "batteryType":
            return "Li-ion"
        case "seats":
            return "5"
        default:
            return nil
        }
    }

    private static func formatPrimitive(_ value: Any) -> String {
        if let d = value as? Double {
            return d.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", d) : String(format: "%.1f", d)
        }
        return "\(value)"
    }

    private static func appendUnit(_ value: String, unit: String?) -> String {
        guard let unit, !unit.isEmpty else { return value }
        if value.contains(unit) { return value }
        return "\(value) \(unit)"
    }

    private static let defaultSchema: [ComparisonSpecCategory] = [
        ComparisonSpecCategory(categoryName: "Menzil Tahminleri (İklimsel & Parkur)", specs: [
            .init(label: "Şehir İçi - Soğuk Hava", key: "rangeCityCold", unit: "km"),
            .init(label: "Şehir İçi - Ilıman Hava", key: "rangeCityMild", unit: "km"),
            .init(label: "Otoyol - Soğuk Hava", key: "rangeHwyCold", unit: "km"),
            .init(label: "Otoyol - Ilıman Hava", key: "rangeHwyMild", unit: "km"),
            .init(label: "Karma - Soğuk Hava", key: "rangeCombinedCold", unit: "km"),
            .init(label: "Karma - Ilıman Hava", key: "rangeCombinedMild", unit: "km"),
        ]),
        ComparisonSpecCategory(categoryName: "Performans Verileri", specs: [
            .init(label: "Hızlanma 0-100 km/s", key: "accel_0_100", unit: "sn"),
            .init(label: "Maksimum Hız", key: "maxSpeed", unit: "km/s"),
            .init(label: "Maksimum Güç", key: "maxPower", unit: nil),
            .init(label: "Maksimum Tork", key: "maxTorque", unit: "Nm"),
        ]),
        ComparisonSpecCategory(categoryName: "Batarya Detayları", specs: [
            .init(label: "Tam Dolu Kapasite", key: "batteryTotal", unit: "kWh"),
            .init(label: "Kullanılabilir Kapasite", key: "batteryUsable", unit: "kWh"),
            .init(label: "Batarya Tipi", key: "batteryType", unit: nil),
            .init(label: "Garanti Süresi (Batarya)", key: "warrantyYearsSpec", unit: "Yıl"),
        ]),
        ComparisonSpecCategory(categoryName: "Şarj - Şebeke (AC)", specs: [
            .init(label: "AC Şarj Gücü", key: "acPower", unit: "kW"),
            .init(label: "AC Şarj Süresi (%0-%100)", key: "acTime", unit: nil),
        ]),
        ComparisonSpecCategory(categoryName: "Şarj - Hızlı Şarj (DC)", specs: [
            .init(label: "Maksimum DC Şarj Gücü", key: "dcMaxPower", unit: "kW"),
            .init(label: "DC Şarj Süresi (%10-%80)", key: "dcTime", unit: "dk"),
        ]),
        ComparisonSpecCategory(categoryName: "Enerji Tüketimi / Gerçek Tüketim", specs: [
            .init(label: "Gerçek Ortalama Menzil", key: "realAvgRange", unit: "km"),
            .init(label: "Ortalama Araç Tüketimi", key: "avgCons", unit: "Wh/km"),
        ]),
    ]
}
