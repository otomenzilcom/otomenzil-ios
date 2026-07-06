import SwiftUI

struct ComparePreset: Identifiable {
    let id = UUID()
    let name: String
    let desc: String
    let ids: [String]
    let icon: String
    let badge: String
}

enum ComparisonBuilder {
    static let presets: [ComparePreset] = [
        .init(name: "Milli Mücadele: Togg vs Tesla vs BYD", desc: "Togg T10X, Tesla Model Y ve BYD Seal yan yana.", ids: ["togg-t10x", "tesla-model-y", "byd-seal"], icon: "🇹🇷", badge: "Popüler Paket"),
        .init(name: "800-Volt Premium Süper Şarj Devleri", desc: "Taycan, Kia EV6 ve Ioniq 5 karşılaştırması.", ids: ["porsche-taycan", "kia-ev6", "hyundai-ioniq-5"], icon: "⚡", badge: "Mühendislik Lideri"),
        .init(name: "Fiyat-Performans Elektrikliler", desc: "Ulaşılabilir fiyatlı modeller.", ids: ["mg-mg4", "togg-t10x", "byd-seal"], icon: "💰", badge: "Bütçe Dostu"),
    ]

    static let criticalRows: [(String, KeyPath<CarSummary, String?>, Bool)] = [
        ("Fiyat", \CarSummary.priceDisplay, true),
        ("Menzil", \CarSummary.rangeDisplay, false),
        ("Tüketim", \CarSummary.consumptionDisplay, true),
        ("Batarya", \CarSummary.batteryDisplay, false),
        ("Güç", \CarSummary.powerDisplay, false),
        ("DC Süre", \CarSummary.chargingDisplay, true),
        ("0-100", \CarSummary.accelerationDisplay, true),
    ]

    static func canonicalCompareIds(_ ids: [String]) -> [String] {
        Array(Set(ids.filter { !$0.isEmpty })).sorted()
    }

    static let faqItems: [(String, String)] = [
        ("En fazla kaç aracı karşılaştırabilirim?", "Karşılaştırma robotu aynı anda en fazla 3 modeli yan yana analiz eder."),
        ("WLTP menzil değerleri gerçek hayatta geçerli mi?", "WLTP laboratuvar referansıdır; sıcaklık ve sürüş profili gerçek menzili değiştirir."),
        ("LFP ve NMC batarya farkı nedir?", "LFP uzun ömür sunar; NMC enerji yoğunluğu ve soğuk hava performansı avantajlıdır."),
        ("👑 LİDER rozeti nasıl belirlenir?", "Her parametrede en iyi sayısal değer otomatik işaretlenir."),
    ]

    static func leader(for cars: [CarSummary], keyPath: KeyPath<CarSummary, String?>, lowerIsBetter: Bool) -> String? {
        let values = cars.compactMap { car -> (String, Double)? in
            guard let text = car[keyPath: keyPath], let value = parseNumeric(text) else { return nil }
            return (car.id, value)
        }
        guard values.count >= 2 else { return nil }
        let best = values.min(by: { lowerIsBetter ? $0.1 < $1.1 : $0.1 > $1.1 })?.1
        let leaders = values.filter { $0.1 == best }.map(\.0)
        return leaders.count == 1 ? leaders.first : nil
    }

    private static func parseNumeric(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        let digits = cleaned.filter { "0123456789.".contains($0) }
        return Double(digits)
    }
}
