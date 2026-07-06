import Foundation

enum LoanVehicleCategory: String, CaseIterable {
    case domesticEV = "domestic_ev"
    case standard = "standard"

    var label: String {
        switch self {
        case .domesticEV: return "Yerli Tam Elektrikli"
        case .standard: return "Standart Taşıt"
        }
    }
}

struct BddkLimits {
    let creditAvailable: Bool
    let maxLoanAmount: Double
    let maxTermMonths: Int
    let maxLtvPercent: Int
    let minDownPayment: Double
    let tierLabel: String
    let note: String?
}

struct VehicleLoanResult {
    let loanAmount: Double
    let monthlyPayment: Double
    let totalPayment: Double
    let totalInterest: Double
    let limits: BddkLimits
    let adjustedTermMonths: Int
    let adjustedLoanAmount: Double
    let warnings: [String]
}

enum VehicleLoanCalculator {
    private struct Tier {
        let maxPrice: Double
        let ltv: Int
        let term: Int
        let label: String
    }

    private static let standardTiers: [Tier] = [
        .init(maxPrice: 400_000, ltv: 70, term: 48, label: "0 – 400.000 TL"),
        .init(maxPrice: 800_000, ltv: 50, term: 36, label: "400.001 – 800.000 TL"),
        .init(maxPrice: 1_200_000, ltv: 30, term: 24, label: "800.001 – 1.200.000 TL"),
        .init(maxPrice: 2_000_000, ltv: 20, term: 12, label: "1.200.001 – 2.000.000 TL"),
    ]

    private static let domesticEVTiers: [Tier] = [
        .init(maxPrice: 2_500_000, ltv: 70, term: 48, label: "0 – 2.500.000 TL (Yerli EV)"),
        .init(maxPrice: 5_000_000, ltv: 50, term: 36, label: "2.500.001 – 5.000.000 TL (Yerli EV)"),
        .init(maxPrice: 6_500_000, ltv: 30, term: 24, label: "5.000.001 – 6.500.000 TL (Yerli EV)"),
        .init(maxPrice: 7_500_000, ltv: 20, term: 12, label: "6.500.001 – 7.500.000 TL (Yerli EV)"),
    ]

    static func getBddkLimits(price: Double, category: LoanVehicleCategory) -> BddkLimits {
        let tiers = category == .domesticEV ? domesticEVTiers : standardTiers
        let maxAllowed = tiers.last?.maxPrice ?? 0

        guard price > 0 else {
            return .init(creditAvailable: false, maxLoanAmount: 0, maxTermMonths: 0, maxLtvPercent: 0, minDownPayment: 0, tierLabel: "—", note: "Araç fiyatı girin.")
        }

        guard price <= maxAllowed else {
            return .init(
                creditAvailable: false,
                maxLoanAmount: 0,
                maxTermMonths: 0,
                maxLtvPercent: 0,
                minDownPayment: price,
                tierLabel: "Kredi limiti dışı",
                note: category == .domesticEV
                    ? "7.500.000 TL üzeri yerli EV araçlarda taşıt kredisi kullanılamaz (BDDK)."
                    : "2.000.000 TL üzeri araçlarda taşıt kredisi kullanılamaz (BDDK)."
            )
        }

        let tier = tiers.first(where: { price <= $0.maxPrice }) ?? tiers.last!
        let maxLoan = floor(price * Double(tier.ltv) / 100)
        let minDown = max(0, price - maxLoan)

        return .init(
            creditAvailable: true,
            maxLoanAmount: maxLoan,
            maxTermMonths: tier.term,
            maxLtvPercent: tier.ltv,
            minDownPayment: minDown,
            tierLabel: tier.label,
            note: "Bu dilimde en fazla %\(tier.ltv) kredilendirme ve \(tier.term) ay vade uygulanır."
        )
    }

    static func calculate(
        principal: Double,
        downPayment: Double,
        annualRatePercent: Double,
        termMonths: Int,
        category: LoanVehicleCategory
    ) -> VehicleLoanResult {
        let limits = getBddkLimits(price: principal, category: category)
        var warnings: [String] = []

        guard limits.creditAvailable else {
            return .init(
                loanAmount: 0, monthlyPayment: 0, totalPayment: 0, totalInterest: 0,
                limits: limits, adjustedTermMonths: 0, adjustedLoanAmount: 0,
                warnings: limits.note.map { [$0] } ?? ["Taşıt kredisi kullanılamaz."]
            )
        }

        var adjustedLoan = max(0, principal - downPayment)
        if adjustedLoan > limits.maxLoanAmount {
            adjustedLoan = limits.maxLoanAmount
            warnings.append("Kredi tutarı BDDK limiti olan \(CarPriceFormatter.formatTL(limits.maxLoanAmount)) ile sınırlandı.")
        }

        var adjustedTerm = max(1, termMonths)
        if adjustedTerm > limits.maxTermMonths {
            adjustedTerm = limits.maxTermMonths
            warnings.append("Vade, bu fiyat dilimi için izin verilen \(limits.maxTermMonths) ay ile sınırlandı.")
        }

        if downPayment < limits.minDownPayment {
            warnings.append("Minimum peşinat en az \(CarPriceFormatter.formatTL(limits.minDownPayment)) olmalı.")
        }

        guard adjustedLoan > 0 else {
            return .init(
                loanAmount: 0, monthlyPayment: 0, totalPayment: 0, totalInterest: 0,
                limits: limits, adjustedTermMonths: adjustedTerm, adjustedLoanAmount: adjustedLoan,
                warnings: warnings
            )
        }

        let monthlyRate = annualRatePercent / 100 / 12
        let monthly: Double
        if monthlyRate <= 0 {
            monthly = adjustedLoan / Double(adjustedTerm)
        } else {
            let factor = pow(1 + monthlyRate, Double(adjustedTerm))
            monthly = (adjustedLoan * monthlyRate * factor) / (factor - 1)
        }

        let total = monthly * Double(adjustedTerm)
        return .init(
            loanAmount: adjustedLoan,
            monthlyPayment: monthly,
            totalPayment: total,
            totalInterest: total - adjustedLoan,
            limits: limits,
            adjustedTermMonths: adjustedTerm,
            adjustedLoanAmount: adjustedLoan,
            warnings: warnings
        )
    }
}
