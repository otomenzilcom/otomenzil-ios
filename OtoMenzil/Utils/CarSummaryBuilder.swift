import Foundation

struct CarSummaryInsight {
    let lead: String
    let body: String
    let closing: String
    let highlights: [(label: String, value: String)]
}

enum CarSummaryBuilder {
    static func insight(for car: CarSummary, catalog: [CarSummary]) -> CarSummaryInsight {
        let peers = catalog.filter { $0.id != car.id }
        let segmentPeers = peers.filter { $0.segment == car.segment }
        let bodyPeers = peers.filter { $0.bodyType == car.bodyType }
        let reference = segmentPeers.count >= 3 ? segmentPeers : (bodyPeers.count >= 3 ? bodyPeers : peers)

        let avgRange = average(reference.compactMap(\.rangeKm))
        let avgPrice = average(reference.filter { $0.trAvailable != false }.compactMap(\.priceTL))

        let consumption: Double = {
            guard let range = car.rangeKm, range > 0, let battery = car.batteryKwh else { return 0 }
            return battery / Double(range) * 100
        }()

        let lead = "\(car.brand) \(car.model), \(car.year.map(String.init) ?? "—") model \(car.bodyType ?? "—") gövdesiyle \(car.segment ?? "—") segmentinde yer alıyor."

        var bodyParts: [String] = [rangeComparison(car, segmentAvg: avgRange) + "."]
        if let battery = car.batteryKwh, battery > 0 {
            let consText = consumption > 0 ? " ve yaklaşık \(formatNumber(consumption, digits: 1)) kWh/100 km tüketim profili" : ""
            bodyParts.append("\(formatNumber(battery, digits: 1)) kWh bataryası\(consText) var; \(chargeComparison(car)).")
        } else {
            bodyParts.append("\(chargeComparison(car)).")
        }
        if let hp = car.powerHp, hp > 0 {
            let accel = car.accelerationSec.map { " ve \(formatNumber($0, digits: 1)) sn'lik 0–100 hızlanması" } ?? ""
            bodyParts.append("\(hp) bg güç\(accel) ile \(driveTone(car).lowercased()).")
        } else {
            bodyParts.append("\(driveTone(car)).")
        }

        return CarSummaryInsight(
            lead: lead,
            body: bodyParts.joined(separator: " "),
            closing: priceComparison(car, segmentAvgPrice: avgPrice) + ".",
            highlights: [
                ("Menzil", car.rangeKm.map { "\(formatNumber(Double($0), digits: 0)) km" } ?? "—"),
                ("Batarya", car.batteryKwh.map { "\(formatNumber($0, digits: 1)) kWh" } ?? "—"),
                ("DC Şarj", car.chargingMin.map { "\($0) dk" } ?? "—"),
                ("Güç", car.powerHp.map { "\(formatNumber(Double($0), digits: 0)) bg" } ?? "—"),
            ]
        )
    }

    private static func average(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    private static func average(_ values: [Int]) -> Double {
        guard !values.isEmpty else { return 0 }
        return Double(values.reduce(0, +)) / Double(values.count)
    }

    private static func formatNumber(_ value: Double, digits: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.minimumFractionDigits = digits
        formatter.maximumFractionDigits = digits
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(digits)f", value)
    }

    private static func rangeComparison(_ car: CarSummary, segmentAvg: Double) -> String {
        guard let range = car.rangeKm, range > 0 else { return "menzil verisi henüz net değil" }
        guard segmentAvg > 0 else { return "tek şarjla yaklaşık \(formatNumber(Double(range), digits: 0)) km menzile ulaşabiliyor" }
        let diff = (Double(range) - segmentAvg) / segmentAvg * 100
        if diff >= 12 { return "tek şarjla \(formatNumber(Double(range), digits: 0)) km menzile çıkıyor; segmentteki benzer modellere göre oldukça iddialı" }
        if diff <= -12 { return "menzili \(formatNumber(Double(range), digits: 0)) km civarında; segment ortalamasının biraz altında kalıyor" }
        return "\(formatNumber(Double(range), digits: 0)) km menzille segmentteki rakiplerine yakın bir profil çiziyor"
    }

    private static func chargeComparison(_ car: CarSummary) -> String {
        guard let min = car.chargingMin, min > 0 else { return "hızlı şarj süresi için net bir tablo henüz yok" }
        if min <= 25 { return "DC istasyonda 10–80 % aralığını yaklaşık \(min) dakikada doldurabiliyor; uzun yolda molaları kısa tutar" }
        if min <= 35 { return "DC şarjda 10–80 % için \(min) dakika civarı beklemek gerekiyor; günlük kullanım için yeterli" }
        return "DC şarj süresi \(min) dakika bandında; planlı molalarla yönetmek daha mantıklı"
    }

    private static func priceComparison(_ car: CarSummary, segmentAvgPrice: Double) -> String {
        if car.trAvailable == false || (car.priceTL ?? 0) <= 0 {
            if let foreign = car.priceForeign, !foreign.isEmpty {
                return "Türkiye'de satışta görünmüyor; yurt dışı referans fiyatı \(foreign) civarında"
            }
            return "Türkiye fiyat bilgisi katalogda henüz yer almıyor"
        }
        guard let price = car.priceTL, segmentAvgPrice > 0 else {
            if let price = car.priceTL {
                return "Türkiye'de \(formatNumber(price, digits: 0)) TL bandında konumlanıyor"
            }
            return "Türkiye fiyat bilgisi katalogda henüz yer almıyor"
        }
        let diff = (price - segmentAvgPrice) / segmentAvgPrice * 100
        if diff <= -10 { return "fiyatı \(formatNumber(price, digits: 0)) TL ile segment ortalamasının altında; bütçe dostu bir seçenek" }
        if diff >= 10 { return "\(formatNumber(price, digits: 0)) TL bandında; segment ortalamasının üzerinde premium bir konumda" }
        return "\(formatNumber(price, digits: 0)) TL ile segment fiyat ortalamasına oldukça yakın duruyor"
    }

    private static func driveTone(_ car: CarSummary) -> String {
        let drive = car.driveType ?? ""
        if drive.localizedCaseInsensitiveContains("AWD") || drive.localizedCaseInsensitiveContains("4x4") {
            return "Dört çeker aktarma, karlı yol ve hızlı ivmelenme isteyen sürücülere hitap ediyor"
        }
        if drive.localizedCaseInsensitiveContains("RWD") {
            return "Arkadan itişli yapısı dengeli sürüş ve verim odaklı bir karakter sunuyor"
        }
        return "Önden çekişli düzeni günlük şehir kullanımında pratik bir sürüş sağlıyor"
    }
}
