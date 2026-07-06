import Foundation

enum NavigationDefaults {
    static let navigation = NavigationPayload(
        primary: [
            NavItem(id: "home", label: "Ana Sayfa", title: nil, icon: "home", badge: nil),
            NavItem(id: "search", label: "Elektrikli Araçlar", title: nil, icon: "car", badge: nil),
            NavItem(id: "compare", label: "Karşılaştırma", title: nil, icon: "compare", badge: nil),
            NavItem(id: "blog", label: "Haber", title: nil, icon: "blog", badge: nil),
        ],
        secondary: [
            NavItem(id: "stations", label: "Şarj İstasyonları", title: nil, icon: "zap", badge: "Harita & Tarifeler"),
            NavItem(id: "brands", label: "Elektrikli Araç Markaları", title: nil, icon: "globe", badge: "Tüm Liste"),
            NavItem(id: "consumption", label: "Menzil Hesaplama", title: nil, icon: "zap", badge: "Hesaplama"),
            NavItem(id: "trunk", label: "Bagaj Hacmi En Geniş Elektrikli Araçlar", title: nil, icon: "layers", badge: "Sıralama"),
            NavItem(id: "otv", label: "Elektrikli Araçlar ÖTV Muafiyeti", title: nil, icon: "landmark", badge: "2026 Limit"),
            NavItem(id: "mtv", label: "Elektrikli Araç MTV Hesaplama", title: nil, icon: "lira", badge: "2026 MTV"),
            NavItem(id: "vehicle-loan", label: "Elektrikli Araç Taşıt Kredisi", title: nil, icon: "landmark", badge: "BDDK"),
        ],
        heroQuickLinks: [
            NavItem(id: "mtv", label: "Vergi", title: "Elektrikli Araç MTV Hesaplama", icon: "lira", badge: nil),
            NavItem(id: "otv", label: "Mevzuat", title: "Elektrikli Araçlar ÖTV Muafiyeti", icon: "landmark", badge: nil),
            NavItem(id: "vehicle-loan", label: "Finans", title: "Elektrikli Araç Taşıt Kredisi", icon: "calculator", badge: nil),
            NavItem(id: "compare", label: "Analiz", title: "Elektrikli Araç Karşılaştırma", icon: "compare", badge: nil),
            NavItem(id: "stations", label: "Şarj", title: "Harita & Tarifeler", icon: "zap", badge: nil),
        ],
        rankedGuides: [
            NavItem(id: "best-cars", label: "Rehber", title: "En İyi Elektrikli Araçlar", icon: "trophy", badge: nil),
            NavItem(id: "longest-range", label: "Menzil", title: "En Uzun Menzilli Elektrikli Araçlar", icon: "battery", badge: nil),
            NavItem(id: "lowest-consumption", label: "Verim", title: "En Az Yakan Elektrikli Araçlar", icon: "gauge", badge: nil),
            NavItem(id: "trunk", label: "Bagaj", title: "Bagaj Hacmi En Geniş Elektrikli Araçlar", icon: "layers", badge: nil),
        ]
    )
}

enum NavIconHelper {
    static func systemName(for icon: String?) -> String {
        switch icon {
        case "home": return "house.fill"
        case "car": return "car.fill"
        case "compare": return "arrow.left.arrow.right"
        case "blog": return "book.fill"
        case "zap": return "bolt.fill"
        case "globe": return "globe"
        case "layers": return "square.stack.3d.up.fill"
        case "landmark": return "building.columns.fill"
        case "lira": return "turkishlirasign.circle.fill"
        case "calculator": return "function"
        case "trophy": return "trophy.fill"
        case "battery": return "battery.100"
        case "gauge": return "gauge.with.dots.needle.67percent"
        default: return "chevron.right"
        }
    }
}

enum PopularDuelsBuilder {
    private static let tags = [
        "En Sık Karşılaştırılanlar",
        "Segment Liderleri",
        "Popüler Seçim",
        "Rakip Modeller",
    ]

    static func build(from cars: [CarSummary], count: Int = 4) -> [CompareDuel] {
        guard cars.count >= 2 else { return [] }

        var candidates: [(CarSummary, CarSummary, Int, String)] = []

        let grouped = Dictionary(grouping: cars.filter { ($0.bodyType ?? "").isEmpty == false }) { $0.bodyType ?? "" }
        for (_, group) in grouped where group.count >= 2 {
            let sorted = group.sorted { ($0.popularity ?? 0) > ($1.popularity ?? 0) }
            for index in 0 ..< min(sorted.count - 1, 3) {
                let first = sorted[index]
                let second = sorted[index + 1]
                let score = (first.popularity ?? 0) + (second.popularity ?? 0)
                candidates.append((first, second, score, "Aynı kasa tipi"))
            }
        }

        if candidates.isEmpty {
            let sorted = cars.sorted { ($0.popularity ?? 0) > ($1.popularity ?? 0) }
            for index in 0 ..< min(sorted.count - 1, count) {
                candidates.append((sorted[index], sorted[index + 1], sorted[index].popularity ?? 0, "Popüler modeller"))
            }
        }

        var seen = Set<String>()
        var duels: [CompareDuel] = []

        for candidate in candidates.sorted(by: { $0.2 > $1.2 }) {
            let key = [candidate.0.id, candidate.1.id].sorted().joined(separator: "|")
            guard !seen.contains(key) else { continue }
            seen.insert(key)

            let duel = CompareDuel(
                id: "duel-\(candidate.0.id)-\(candidate.1.id)",
                title: "\(candidate.0.brand) vs \(candidate.1.brand)",
                tag: tags[duels.count % tags.count],
                matchReason: candidate.3,
                car1: duelCar(candidate.0),
                car2: duelCar(candidate.1)
            )
            duels.append(duel)
            if duels.count >= count { break }
        }

        return duels
    }

    private static func duelCar(_ car: CarSummary) -> CompareDuelCar {
        CompareDuelCar(
            id: car.id,
            name: car.displayTitle,
            brand: car.brand,
            rangeKm: car.rangeKm,
            priceTL: car.priceTL
        )
    }
}

enum SiteDataEnricher {
    static func buildSpotlightCards(from cars: [CarSummary], existing: [SpotlightCard]?) -> [SpotlightCard] {
        if let existing, !existing.isEmpty { return existing }

        let index = Dictionary(uniqueKeysWithValues: cars.map { ($0.id, $0) })
        let defaults: [(id: String, label: String, badge: String, tone: String)] = [
            ("porsche-taycan", "Menzil Şampiyonu", "720 km", "emerald"),
            ("togg-t10x-4more", "Milli Gurur — En Popüler", "88.5 kWh", "stone"),
            ("byd-seal", "%10 ÖTV Güvenceli", "%10 ÖTV", "rose"),
        ]

        return defaults.compactMap { item in
            guard let car = index[item.id] ?? cars.first(where: { $0.id.contains(item.id.split(separator: "-").first.map(String.init) ?? "") }) ?? cars.first else {
                return nil
            }
            let badge: String
            if item.label.contains("Menzil"), let range = car.rangeKm {
                badge = "\(range) km"
            } else if item.badge.contains("kWh"), let battery = car.batteryKwh {
                badge = String(format: "%.1f kWh", battery)
            } else {
                badge = item.badge
            }
            return SpotlightCard(label: item.label, badge: badge, tone: item.tone, car: car)
        }
    }

    static func buildBodyTypeCounts(from cars: [CarSummary], existing: [BodyTypeCount]?) -> [BodyTypeCount] {
        if let existing, !existing.isEmpty { return existing }

        var counts: [String: Int] = [:]
        for car in cars {
            guard let type = car.bodyType, !type.isEmpty else { continue }
            counts[type, default: 0] += 1
        }

        return counts
            .map { BodyTypeCount(type: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    static func parseLogoURL(from html: String) -> String? {
        guard let range = html.range(of: #"window\.otomenzilData\s*=\s*(\{.*?\});"#, options: .regularExpression) else {
            return nil
        }

        let match = String(html[range])
        guard let jsonStart = match.firstIndex(of: "{"),
              let jsonEnd = match.lastIndex(of: "}") else {
            return nil
        }

        let jsonString = String(match[jsonStart ... jsonEnd])
        guard let data = jsonString.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let theme = object["themeSettings"] as? [String: Any],
              let logo = theme["general_logo_url"] as? String,
              !logo.isEmpty else {
            return nil
        }

        return logo.replacingOccurrences(of: "http://", with: "https://")
    }

    static func parseTagline(from html: String) -> String? {
        guard let range = html.range(of: #"window\.otomenzilData\s*=\s*(\{.*?\});"#, options: .regularExpression) else {
            return nil
        }

        let match = String(html[range])
        guard let jsonStart = match.firstIndex(of: "{"),
              let jsonEnd = match.lastIndex(of: "}") else {
            return nil
        }

        let jsonString = String(match[jsonStart ... jsonEnd])
        guard let data = jsonString.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let theme = object["themeSettings"] as? [String: Any],
              let tagline = theme["general_tagline"] as? String,
              !tagline.isEmpty else {
            return nil
        }

        return tagline
    }
}
