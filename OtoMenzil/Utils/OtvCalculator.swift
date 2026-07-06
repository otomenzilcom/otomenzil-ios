import Foundation

enum OtvCalculator {
    static let matrahThreshold2026 = 1_650_000.0
    static let disabledExemptionLimit2026 = 2_873_972.0

    static func powerKw(fromHp hp: Int) -> Double {
        Double(hp) * 0.7457
    }

    static func estimateMatrahAndRate(retailPrice: Double, powerHp: Int) -> (matrah: Double, otvRate: Int, powerKw: Int) {
        let powerKw = powerKw(fromHp: powerHp)
        var otvRate = 25

        for _ in 0 ..< 4 {
            let matrah = retailPrice / ((1 + Double(otvRate) / 100) * 1.2)
            otvRate = rateBand(powerKw: powerKw, matrah: matrah)
        }

        let matrah = retailPrice / ((1 + Double(otvRate) / 100) * 1.2)
        return (matrah, otvRate, Int(powerKw.rounded()))
    }

    static func rateBand(powerKw: Double, matrah: Double) -> Int {
        let over = matrah > matrahThreshold2026
        if powerKw <= 160 { return over ? 55 : 25 }
        return over ? 75 : 65
    }

    static func meetsLocalProduction(brand: String, model: String) -> Bool {
        let brandNorm = brand.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let modelNorm = model
        let rules: [(brands: [String], pattern: String, exclude: String?)] = [
            (["togg"], "T10", nil),
            (["citroën", "citroen"], "C3", "aircross"),
            (["dacia"], "Spring", nil),
            (["renault"], "Spring", nil),
            (["mg"], "MG4", nil),
            (["fiat"], "500", nil),
        ]

        return rules.contains { rule in
            guard rule.brands.contains(where: { brandNorm == $0.lowercased() }) else { return false }
            guard modelNorm.range(of: rule.pattern, options: .caseInsensitive) != nil else { return false }
            if let exclude = rule.exclude,
               modelNorm.range(of: exclude, options: .caseInsensitive) != nil {
                return false
            }
            return true
        }
    }
}
