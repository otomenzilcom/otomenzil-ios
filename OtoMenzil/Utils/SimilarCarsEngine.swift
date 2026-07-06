import Foundation

enum SimilarCarsEngine {
    static func similar(to car: CarSummary, in catalog: [CarSummary], limit: Int = 6) -> [CarSummary] {
        catalog
            .filter { $0.id != car.id }
            .map { candidate in
                var score = 0
                if candidate.bodyType == car.bodyType { score += 4 }
                if candidate.segment == car.segment { score += 3 }
                if candidate.driveType == car.driveType { score += 1 }
                score += priceScore(car.priceTL ?? 0, candidate.priceTL ?? 0)
                score += rangeScore(car.rangeKm ?? 0, candidate.rangeKm ?? 0)
                if candidate.brand == car.brand { score -= 1 }
                if candidate.trAvailable == car.trAvailable { score += 1 }
                return (candidate, score)
            }
            .sorted {
                if $0.1 != $1.1 { return $0.1 > $1.1 }
                return ($0.0.popularity ?? 0) > ($1.0.popularity ?? 0)
            }
            .prefix(limit)
            .map(\.0)
    }

    private static func priceScore(_ a: Double, _ b: Double) -> Int {
        guard a > 0, b > 0 else { return 0 }
        let diff = abs(a - b) / max(a, b)
        if diff <= 0.15 { return 3 }
        if diff <= 0.30 { return 2 }
        if diff <= 0.45 { return 1 }
        return 0
    }

    private static func rangeScore(_ a: Int, _ b: Int) -> Int {
        guard a > 0, b > 0 else { return 0 }
        let diff = Double(abs(a - b)) / Double(max(a, b))
        if diff <= 0.12 { return 3 }
        if diff <= 0.25 { return 2 }
        if diff <= 0.40 { return 1 }
        return 0
    }
}
