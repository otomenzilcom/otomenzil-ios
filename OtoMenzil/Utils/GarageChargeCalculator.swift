import Foundation

enum GarageChargeMode: String {
    case ac, dc, hpc
}

struct GaragePortOption: Identifiable, Hashable {
    let id: String
    let label: String
    let powerKw: Int
    let mode: GarageChargeMode
}

struct GarageChargeSession {
    let energyKwh: Double
    let durationMins: Int
    let rangeGainedKm: Int
    let effectiveSpeedKw: Int
}

enum GarageChargeCalculator {
    static let defaultPorts: [GaragePortOption] = [
        .init(id: "ac-22", label: "Type 2 · 22 kW", powerKw: 22, mode: .ac),
        .init(id: "dc-50", label: "CCS2 · 50 kW", powerKw: 50, mode: .dc),
        .init(id: "dc-120", label: "CCS2 · 120 kW", powerKw: 120, mode: .dc),
        .init(id: "dc-180", label: "CCS2 · 180 kW", powerKw: 180, mode: .dc),
        .init(id: "hpc-300", label: "CCS2 · 300 kW", powerKw: 300, mode: .hpc),
    ]

    static func estimateDcMaxKw(for car: CarSummary) -> Int {
        guard let minutes = car.chargingMin, minutes > 0 else { return 120 }
        if minutes <= 22 { return 250 }
        if minutes <= 30 { return 180 }
        if minutes <= 40 { return 150 }
        if minutes <= 50 { return 120 }
        return 100
    }

    static func calculate(car: CarSummary, port: GaragePortOption, startPercent: Int, targetPercent: Int) -> GarageChargeSession {
        let battery = car.batteryKwh ?? 65
        let rangeKm = Double(car.rangeKm ?? 400)
        let delta = max(0, targetPercent - startPercent)
        let energy = (battery * Double(delta) / 100 * 10).rounded() / 10

        var speed = port.powerKw
        let dcMax = estimateDcMaxKw(for: car)
        switch port.mode {
        case .ac:
            speed = min(22, port.powerKw)
        case .dc:
            speed = min(dcMax, port.powerKw, 120)
        case .hpc:
            speed = min(dcMax, port.powerKw, 300)
        }

        var duration = Int((energy / Double(max(speed, 1)) * 60).rounded())
        if port.mode != .ac && targetPercent > 80 {
            duration += Int(Double(targetPercent - 80) * 1.1)
        }
        if duration < 5 && energy > 0 { duration = 10 }

        let rangePerKwh = rangeKm / battery
        let rangeGained = Int((energy * rangePerKwh).rounded())

        return GarageChargeSession(
            energyKwh: energy,
            durationMins: duration,
            rangeGainedKm: rangeGained,
            effectiveSpeedKw: speed
        )
    }
}
