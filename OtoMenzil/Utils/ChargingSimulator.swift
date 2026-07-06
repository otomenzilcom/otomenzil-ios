import Foundation

enum ChargerType: String, CaseIterable, Identifiable {
    case house
    case wallbox
    case publicAC
    case fastDC
    case ultraDC

    var id: String { rawValue }

    var label: String {
        switch self {
        case .house: return "Ev Standart Priz"
        case .wallbox: return "Akıllı Wallbox"
        case .publicAC: return "Halka Açık AC"
        case .fastDC: return "DC Hızlı Şarj"
        case .ultraDC: return "DC Ultra Hızlı"
        }
    }

    var powerKw: Double {
        switch self {
        case .house: return 2.3
        case .wallbox: return 11
        case .publicAC: return 22
        case .fastDC: return 50
        case .ultraDC: return 150
        }
    }

    var connectionType: String {
        switch self {
        case .house, .wallbox, .publicAC: return "AC"
        default: return "DC"
        }
    }

    var description: String {
        switch self {
        case .house: return "Monofaze ev prizi — acil durumlar için."
        case .wallbox: return "11 kW korumalı ev/işyeri wallbox."
        case .publicAC: return "AVM ve otopark AC soketleri."
        case .fastDC: return "50 kW hızlı DC istasyon."
        case .ultraDC: return "150+ kW otoyol ultra hızlı şarj."
        }
    }

    func effectivePowerKw(for car: CarDetail) -> Double {
        if connectionType == "AC" {
            return min(powerKw, 11)
        }
        return min(powerKw, maxDcKw(for: car))
    }

    private func maxDcKw(for car: CarDetail) -> Double {
        switch car.id {
        case "porsche-taycan": return 270
        case "tesla-model-y": return 250
        case "kia-ev6", "hyundai-ioniq-5": return 233
        case "bmw-i4": return 205
        case "byd-seal": return 150
        case "mg-mg4": return 135
        default: return 150
        }
    }
}

enum ChargingSimulator {
    static func estimateMinutes(
        batteryKwh: Double,
        startPercent: Double,
        targetPercent: Double,
        chargerPowerKw: Double
    ) -> Double {
        guard batteryKwh > 0, chargerPowerKw > 0, targetPercent > startPercent else { return 0 }
        let delta = (targetPercent - startPercent) / 100
        let energyKwh = batteryKwh * delta
        // DC taper approximation: charge slows above 80%
        let taper = targetPercent > 80 ? 1.35 : 1.0
        return (energyKwh / chargerPowerKw) * 60 * taper
    }

    static func formatDuration(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        if total < 60 { return "\(total) dk" }
        let hours = total / 60
        let mins = total % 60
        return mins == 0 ? "\(hours) sa" : "\(hours) sa \(mins) dk"
    }
}
