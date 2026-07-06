import Foundation

enum CarPriceFormatter {
    private static let tryFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.numberStyle = .currency
        formatter.currencyCode = "TRY"
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    static func isAvailableInTurkey(_ trAvailable: Bool?) -> Bool {
        trAvailable != false
    }

    static func primaryPriceText(priceTL: Double?, priceForeign: String?, trAvailable: Bool?) -> String {
        if isAvailableInTurkey(trAvailable) {
            guard let priceTL, priceTL > 0 else {
                return "Fiyat bilgisi yok"
            }
            return tryFormatter.string(from: NSNumber(value: priceTL)) ?? "\(Int(priceTL)) ₺"
        }

        let foreign = priceForeign?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return foreign.isEmpty ? "Yurt dışı fiyat bilgisi yok" : foreign
    }

    static func showsForeignBadge(trAvailable: Bool?) -> Bool {
        !isAvailableInTurkey(trAvailable)
    }

    static func formatTL(_ amount: Double) -> String {
        tryFormatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount)) ₺"
    }
}

protocol CarPricing {
    var priceTL: Double? { get }
    var priceForeign: String? { get }
    var trAvailable: Bool? { get }
}

protocol CarSpecs {
    var rangeKm: Int? { get }
    var batteryKwh: Double? { get }
    var powerHp: Int? { get }
    var accelerationSec: Double? { get }
}

extension CarSummary: CarPricing, CarSpecs {}
extension CarDetail: CarPricing, CarSpecs {}
