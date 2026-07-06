import Foundation

enum MtvAgeGroup: String {
    case oneToThree = "1-3"
    case fourToSix = "4-6"
    case sevenToEleven = "7-11"
    case twelveToFifteen = "12-15"
    case sixteenPlus = "16+"

    var label: String {
        switch self {
        case .oneToThree: return "1–3 yaş"
        case .fourToSix: return "4–6 yaş"
        case .sevenToEleven: return "7–11 yaş"
        case .twelveToFifteen: return "12–15 yaş"
        case .sixteenPlus: return "16 yaş ve üzeri"
        }
    }

    var multiplier: Double {
        switch self {
        case .oneToThree: return 1
        case .fourToSix: return 0.75
        case .sevenToEleven: return 0.5
        case .twelveToFifteen: return 0.35
        case .sixteenPlus: return 0.2
        }
    }
}

struct MtvMatrahBracket {
    let maxMatrah: Double?
    let amountTry: Double
}

struct MtvPowerTier {
    let id: String
    let label: String
    let minKw: Double
    let maxKw: Double?
    let brackets: [MtvMatrahBracket]
}

struct MtvCalculationResult {
    let annualMtvTry: Double
    let installmentMtvTry: Double
    let estimatedIceMtvTry: Double
    let ageGroup: MtvAgeGroup
    let vehicleAge: Int
    let powerTier: MtvPowerTier
    let matrahBracketLabel: String
    let baseAmountTry: Double
    let ageMultiplier: Double
}

enum MtvCalculator {
    static let referenceYear = 2026

    static let powerTiers: [MtvPowerTier] = [
        .init(id: "0-70", label: "70 kW ve altı", minKw: 0, maxKw: 70, brackets: [
            .init(maxMatrah: 309_100, amountTry: 1_437),
            .init(maxMatrah: 541_500, amountTry: 1_579),
            .init(maxMatrah: nil, amountTry: 1_725),
        ]),
        .init(id: "71-85", label: "71 – 85 kW", minKw: 71, maxKw: 85, brackets: [
            .init(maxMatrah: 309_100, amountTry: 2_504),
            .init(maxMatrah: 541_500, amountTry: 2_755),
            .init(maxMatrah: nil, amountTry: 3_007),
        ]),
        .init(id: "86-105", label: "86 – 105 kW", minKw: 86, maxKw: 105, brackets: [
            .init(maxMatrah: 775_100, amountTry: 4_868),
            .init(maxMatrah: nil, amountTry: 5_312),
        ]),
        .init(id: "106-120", label: "106 – 120 kW", minKw: 106, maxKw: 120, brackets: [
            .init(maxMatrah: 775_100, amountTry: 7_669),
            .init(maxMatrah: nil, amountTry: 8_368),
        ]),
        .init(id: "121-150", label: "121 – 150 kW", minKw: 121, maxKw: 150, brackets: [
            .init(maxMatrah: 775_100, amountTry: 11_963),
            .init(maxMatrah: nil, amountTry: 13_053),
        ]),
        .init(id: "151-180", label: "151 – 180 kW", minKw: 151, maxKw: 180, brackets: [
            .init(maxMatrah: 968_100, amountTry: 11_506),
            .init(maxMatrah: nil, amountTry: 12_554),
        ]),
        .init(id: "181-210", label: "181 – 210 kW", minKw: 181, maxKw: 210, brackets: [
            .init(maxMatrah: 1_937_500, amountTry: 16_043),
            .init(maxMatrah: nil, amountTry: 17_504),
        ]),
        .init(id: "211-240", label: "211 – 240 kW", minKw: 211, maxKw: 240, brackets: [
            .init(maxMatrah: 1_937_500, amountTry: 24_436),
            .init(maxMatrah: nil, amountTry: 26_660),
        ]),
        .init(id: "241+", label: "241 kW ve üzeri", minKw: 241, maxKw: nil, brackets: [
            .init(maxMatrah: 3_101_800, amountTry: 38_421),
            .init(maxMatrah: nil, amountTry: 41_917),
        ]),
    ]

    static func hpToKw(_ hp: Int) -> Double {
        (Double(hp) * 0.7457 * 10).rounded() / 10
    }

    static func estimateTaxBase(fromRetailPrice price: Double) -> Double {
        guard price > 0 else { return 0 }
        return (price / 1.32).rounded()
    }

    static func calculate(
        motorPowerKw: Double,
        modelYear: Int,
        taxBaseTry: Double,
        registrationYear: Int
    ) -> MtvCalculationResult {
        let usesMatrahTier = registrationYear >= 2018
        let ageGroup = resolveAgeGroup(modelYear: modelYear)
        let vehicleAge = max(0, referenceYear - modelYear)
        let powerTier = resolvePowerTier(motorPowerKw: motorPowerKw)
        let bracket = resolveMatrahBracket(tier: powerTier, taxBaseTry: taxBaseTry, usesMatrahTier: usesMatrahTier)
        let annual = (bracket.amount * ageGroup.multiplier).rounded()
        return MtvCalculationResult(
            annualMtvTry: annual,
            installmentMtvTry: (annual / 2).rounded(),
            estimatedIceMtvTry: annual * 4,
            ageGroup: ageGroup,
            vehicleAge: vehicleAge,
            powerTier: powerTier,
            matrahBracketLabel: bracket.label,
            baseAmountTry: bracket.amount,
            ageMultiplier: ageGroup.multiplier
        )
    }

    private static func resolveAgeGroup(modelYear: Int) -> MtvAgeGroup {
        let age = max(0, referenceYear - modelYear)
        switch age {
        case 0 ... 3: return .oneToThree
        case 4 ... 6: return .fourToSix
        case 7 ... 11: return .sevenToEleven
        case 12 ... 15: return .twelveToFifteen
        default: return .sixteenPlus
        }
    }

    private static func resolvePowerTier(motorPowerKw: Double) -> MtvPowerTier {
        let kw = max(0, motorPowerKw)
        return powerTiers.first { tier in
            if let maxKw = tier.maxKw {
                return kw >= tier.minKw && kw <= maxKw
            }
            return kw >= tier.minKw
        } ?? powerTiers[powerTiers.count - 1]
    }

    private static func resolveMatrahBracket(
        tier: MtvPowerTier,
        taxBaseTry: Double,
        usesMatrahTier: Bool
    ) -> (amount: Double, label: String) {
        if !usesMatrahTier || taxBaseTry <= 0 {
            return (tier.brackets[0].amountTry, usesMatrahTier ? "Matrah bilgisi yok — alt dilim" : "2018 öncesi tescil (matrah uygulanmaz)")
        }
        for (index, bracket) in tier.brackets.enumerated() {
            if bracket.maxMatrah == nil {
                let prev = index > 0 ? tier.brackets[index - 1] : nil
                let label = prev?.maxMatrah.map { "\(Int($0 + 1).formatted()) TL üzeri matrah" } ?? "En üst matrah dilimi"
                return (bracket.amountTry, label)
            }
            if taxBaseTry <= bracket.maxMatrah! {
                return (bracket.amountTry, "\(Int(bracket.maxMatrah!).formatted()) TL'ye kadar matrah")
            }
        }
        let last = tier.brackets[tier.brackets.count - 1]
        return (last.amountTry, "En üst matrah dilimi")
    }
}

private extension Int {
    func formatted() -> String {
        CarPriceFormatter.formatTL(Double(self)).replacingOccurrences(of: "₺", with: "").trimmingCharacters(in: .whitespaces)
    }
}
