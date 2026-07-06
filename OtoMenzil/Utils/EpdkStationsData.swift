import Foundation
import CoreLocation

struct EPDKSocket: Hashable, Identifiable {
    let id = UUID()
    let type: String
    let powerKw: Int
    let count: Int
    let socketNumbers: [String]
}

struct EPDKOperator: Hashable, Identifiable {
    let id: String
    let name: String
    let hotline: String
    let website: String
}

struct EPDKStation: Identifiable, Hashable {
    let id: String
    let epdkId: Int
    let operatorName: String
    let operatorKey: String
    let stationName: String
    let city: String
    let district: String
    let latitude: Double
    let longitude: Double
    let address: String
    let sockets: [EPDKSocket]
    let hasAc: Bool
    let hasDc: Bool
    let hasHpc: Bool
    let maxPowerKw: Int
    let serviceType: String?
    let phone: String?
}

enum EpdkStationsData {
    private static let invalidCityNames: Set<String> = ["Türkiye", "Turkiye", ""]

    static func normalizeCityName(_ city: String) -> String {
        let trimmed = city.trimmingCharacters(in: .whitespacesAndNewlines)
        return invalidCityNames.contains(trimmed) ? "" : trimmed
    }

    static func stationMatchesDistrict(_ station: EPDKStation, city: String, district: String) -> Bool {
        guard station.city == city else { return false }
        if district == "Tümü" { return true }

        let needle = district.folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR")).lowercased()
        let haystack = "\(station.district) \(station.stationName) \(station.address)"
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR"))
            .lowercased()

        return station.district == district || haystack.contains(needle)
    }

    static let operators: [EPDKOperator] = [
        .init(id: "zes", name: "ZES (Zorlu Energy)", hotline: "0850 339 99 37", website: "https://zes.net"),
        .init(id: "esarj", name: "Eşarj (Enerjisa)", hotline: "0850 433 72 75", website: "https://esarj.com"),
        .init(id: "trugo", name: "Trugo (Togg)", hotline: "0850 250 86 44", website: "https://www.trugo.com.tr"),
        .init(id: "astor", name: "Astor Enerji Şarj", hotline: "0850 308 30 06", website: "https://astorsarj.com.tr"),
        .init(id: "voltrun", name: "Voltrun", hotline: "0850 460 63 33", website: "https://voltrun.com"),
        .init(id: "sharz", name: "Sharz.net", hotline: "0850 840 85 85", website: "https://sharz.net"),
    ]

    static func allStations() -> [EPDKStation] {
        if let remote = remoteSeedCache, !remote.isEmpty {
            let normalized = remote.map(normalizeStation)
            if cities(from: normalized).count <= 81 {
                return normalized
            }
        }
        return licensedSeed
    }

    static func cities(from stations: [EPDKStation]) -> [String] {
        Array(Set(stations.map { normalizeCityName($0.city) }.filter { !$0.isEmpty }))
            .sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    static func districts(for city: String, stations: [EPDKStation]? = nil) -> [String] {
        let official = officialDistricts(for: city)
        if !official.isEmpty {
            return official
        }

        let source = stations ?? allStations()
        var names = Set<String>()
        for station in source where station.city == city {
            let district = station.district.trimmingCharacters(in: .whitespacesAndNewlines)
            if !district.isEmpty {
                names.insert(district)
            }
            if let parsed = parseDistrictFromAddress(station.address, city: city), !parsed.isEmpty {
                names.insert(parsed)
            }
        }
        return Array(names).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private static let officialDistrictsByCity: [String: [String]] = loadOfficialDistricts()

    private static func loadOfficialDistricts() -> [String: [String]] {
        guard let url = Bundle.main.url(forResource: "turkiye-districts", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: [String]].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private static func officialDistricts(for city: String) -> [String] {
        if let direct = officialDistrictsByCity[city] {
            return direct
        }

        let match = officialDistrictsByCity.first { name, _ in
            name.compare(city, options: .caseInsensitive, locale: Locale(identifier: "tr_TR")) == .orderedSame
        }

        return match?.value ?? []
    }

    static func inferSocketPowerKw(_ socket: EPDKSocket, station: EPDKStation) -> Int {
        if socket.powerKw > 0 { return socket.powerKw }

        let type = socket.type.uppercased()
        if type.contains("TYPE 2") || type == "TYPE2" {
            return 22
        }
        if type.contains("CHADEMO") {
            return 50
        }
        if type.contains("CCS") {
            return station.hasHpc ? 180 : 120
        }
        if station.hasAc && !station.hasDc {
            return 22
        }
        if station.hasHpc {
            return 180
        }
        if station.hasDc {
            return 120
        }
        return 22
    }

    static func isStationPowerVerified(for station: EPDKStation) -> Bool {
        if station.maxPowerKw > 0 { return true }
        return station.sockets.contains { $0.powerKw > 0 }
    }

    static func officialMaxPowerKw(for station: EPDKStation) -> Int {
        if station.maxPowerKw > 0 { return station.maxPowerKw }
        return station.sockets.map(\.powerKw).max() ?? 0
    }

    static func formatStationPowerLabel(for station: EPDKStation) -> String {
        let kw = officialMaxPowerKw(for: station)
        return kw > 0 ? "\(kw) kW" : "Belirtilmemiş"
    }

    static func effectiveMaxPowerKw(for station: EPDKStation) -> Int {
        if station.maxPowerKw > 0 { return station.maxPowerKw }
        guard !station.sockets.isEmpty else { return 0 }
        return station.sockets.map { inferSocketPowerKw($0, station: station) }.max() ?? 0
    }

    struct ResolvedGeoArea: Hashable {
        let city: String
        let district: String
    }

    static func pickDistrictSelection(city: String, district: String, stations: [EPDKStation]) -> String {
        let normalized = normalizeDistrictLabel(city: city, district: district, stations: stations)
        return normalized.isEmpty ? "Tümü" : normalized
    }

    static func resolveCityDistrictFromGeoAsync(
        stations: [EPDKStation],
        latitude: Double,
        longitude: Double
    ) async -> ResolvedGeoArea? {
        guard let base = resolveCityDistrictFromGeo(stations: stations, latitude: latitude, longitude: longitude) else {
            return nil
        }

        var district = base.district
        if district.isEmpty {
            district = await resolveDistrictFromReverseGeocode(latitude: latitude, longitude: longitude)
            district = normalizeDistrictLabel(city: base.city, district: district, stations: stations)
        }

        return ResolvedGeoArea(city: base.city, district: district)
    }

    private static func resolveDistrictFromReverseGeocode(latitude: Double, longitude: Double) async -> String {
        var components = URLComponents(string: "https://nominatim.openstreetmap.org/reverse")
        components?.queryItems = [
            URLQueryItem(name: "lat", value: String(latitude)),
            URLQueryItem(name: "lon", value: String(longitude)),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "accept-language", value: "tr"),
            URLQueryItem(name: "zoom", value: "12"),
            URLQueryItem(name: "addressdetails", value: "1"),
        ]

        guard let url = components?.url else { return "" }

        var request = URLRequest(url: url)
        request.setValue("OtoMenzil-iOS/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
                return ""
            }

            struct Payload: Decodable {
                struct Address: Decodable {
                    let cityDistrict: String?
                    let town: String?
                    let suburb: String?
                    let county: String?
                    let municipality: String?

                    enum CodingKeys: String, CodingKey {
                        case cityDistrict = "city_district"
                        case town, suburb, county, municipality
                    }
                }

                let address: Address?
            }

            let payload = try JSONDecoder().decode(Payload.self, from: data)
            let address = payload.address
            return [
                address?.cityDistrict,
                address?.town,
                address?.suburb,
                address?.county,
                address?.municipality,
            ]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? ""
        } catch {
            return ""
        }
    }

    static func resolveCityDistrictFromGeo(stations: [EPDKStation], latitude: Double, longitude: Double) -> ResolvedGeoArea? {
        guard (35.5 ... 42.5).contains(latitude), (25.0 ... 45.0).contains(longitude) else {
            return nil
        }

        let city = resolveCityFromCoords(latitude: latitude, longitude: longitude)
        let district = resolveDistrictFromNearbyStations(city: city, stations: stations, latitude: latitude, longitude: longitude)
        return ResolvedGeoArea(city: city, district: district)
    }

    private static func normalizeDistrictLabel(city: String, district: String, stations: [EPDKStation]) -> String {
        let trimmed = district.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        let official = districts(for: city, stations: stations)
        guard !official.isEmpty else { return trimmed }

        if official.contains(trimmed) {
            return trimmed
        }

        if let fuzzy = official.first(where: { $0.compare(trimmed, options: .caseInsensitive, locale: Locale(identifier: "tr_TR")) == .orderedSame }) {
            return fuzzy
        }

        return trimmed
    }

    private static func resolveDistrictFromNearbyStations(
        city: String,
        stations: [EPDKStation],
        latitude: Double,
        longitude: Double
    ) -> String {
        let cityStations = stations.filter { $0.city == city }
        let pool = cityStations.isEmpty ? stations : cityStations
        let nearest = stationsNear(latitude: latitude, longitude: longitude, from: pool, limit: 12, maxDistanceKm: 40)

        var votes: [String: Int] = [:]
        for (station, distanceKm) in nearest {
            let candidate = station.district.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? (parseDistrictFromAddress(station.address, city: city) ?? "")
                : station.district.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !candidate.isEmpty else { continue }

            let weight = distanceKm <= 8 ? 3 : (distanceKm <= 20 ? 2 : 1)
            votes[candidate, default: 0] += weight
        }

        var bestDistrict = ""
        var bestScore = 0
        for (district, score) in votes where score > bestScore {
            bestScore = score
            bestDistrict = district
        }

        if bestDistrict.isEmpty, let first = nearest.first, first.1 <= 40 {
            let station = first.0
            bestDistrict = station.district.trimmingCharacters(in: .whitespacesAndNewlines)
            if bestDistrict.isEmpty {
                bestDistrict = parseDistrictFromAddress(station.address, city: city) ?? ""
            }
        }

        return normalizeDistrictLabel(city: city, district: bestDistrict, stations: stations)
    }

    static func filteredNearbyStations(
        city: String,
        district: String,
        latitude: Double?,
        longitude: Double?,
        limit: Int = 8
    ) -> [EPDKStation] {
        var pool = allStations()

        if !city.isEmpty {
            pool = pool.filter { $0.city == city }
            if district != "Tümü" {
                pool = pool.filter { stationMatchesDistrict($0, city: city, district: district) }
            }
        }

        if let latitude, let longitude {
            return stationsNear(latitude: latitude, longitude: longitude, from: pool.isEmpty ? allStations() : pool, limit: limit)
                .map(\.0)
        }

        return Array(pool.prefix(limit))
    }

    private static func parseDistrictFromAddress(_ address: String, city: String) -> String? {
        guard address.contains("/") else { return nil }
        let parts = address.split(separator: "/").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count >= 2 else { return nil }
        let addrCityRaw = parts[parts.count - 1]
        if addrCityRaw.allSatisfy(\.isNumber) || addrCityRaw.count < 3 { return nil }
        guard addrCityRaw.caseInsensitiveCompare(city) == .orderedSame else { return nil }
        let districtPart = parts[parts.count - 2]
        if districtPart.count > 40 || districtPart.contains(" - ") { return nil }
        var tokens = districtPart.split(separator: " ").map(String.init)
        while let first = tokens.first, first.allSatisfy(\.isNumber) {
            tokens.removeFirst()
        }
        guard let district = tokens.last,
              !district.isEmpty,
              !district.allSatisfy(\.isNumber),
              district.count <= 24,
              !["Merkez", "Türkiye", "Turkiye", "Bölge", "Evleri", "Kisim", "Ac", "Vzx"].contains(district) else {
            return nil
        }
        return district
    }

    static func stations(for city: String) -> [EPDKStation] {
        allStations().filter { $0.city == city }
    }

    static var cities: [String] {
        cities(from: allStations())
    }

    private static func normalizeStation(_ station: EPDKStation) -> EPDKStation {
        let city = normalizeCityName(station.city)
        let district = station.district.trimmingCharacters(in: .whitespacesAndNewlines)
        return EPDKStation(
            id: station.id,
            epdkId: station.epdkId,
            operatorName: station.operatorName,
            operatorKey: station.operatorKey,
            stationName: station.stationName.trimmingCharacters(in: .whitespacesAndNewlines),
            city: city,
            district: district,
            latitude: station.latitude,
            longitude: station.longitude,
            address: station.address.trimmingCharacters(in: .whitespacesAndNewlines),
            sockets: station.sockets,
            hasAc: station.hasAc,
            hasDc: station.hasDc,
            hasHpc: station.hasHpc,
            maxPowerKw: station.maxPowerKw,
            serviceType: station.serviceType,
            phone: station.phone
        )
    }

    @MainActor
    static func refreshFromServerIfNeeded() async {
        struct StationsResponse: Decodable {
            let stations: [SeedStationDTO]
        }

        guard let response: StationsResponse = try? await APIClient().get("charging-stations"),
              !response.stations.isEmpty else {
            return
        }

        remoteSeedCache = response.stations
            .map { $0.toStation() }
            .filter { EpdkStationsData.isInTurkey($0) && !EpdkStationsData.normalizeCityName($0.city).isEmpty }
    }

    private static var remoteSeedCache: [EPDKStation]?

    static let licensedSeed: [EPDKStation] = loadLicensedSeed()

    private static func loadLicensedSeed() -> [EPDKStation] {
        guard let url = Bundle.main.url(forResource: "epdk-stations-seed", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([SeedStationDTO].self, from: data) else {
            return []
        }
        return decoded.map { $0.toStation() }
    }

    static func stationsNear(
        latitude: Double,
        longitude: Double,
        from stations: [EPDKStation],
        limit: Int = 6,
        maxDistanceKm: Double = 120
    ) -> [(EPDKStation, Double)] {
        stations
            .filter { isInTurkey($0) }
            .map { station -> (EPDKStation, Double) in
                (station, distanceKm(from: latitude, longitude: longitude, to: station))
            }
            .filter { $0.1 <= maxDistanceKm }
            .sorted { $0.1 < $1.1 }
            .prefix(limit)
            .map { ($0.0, $0.1) }
    }

    static func stationsNear(latitude: Double, longitude: Double, limit: Int = 6, maxDistanceKm: Double = 120) -> [EPDKStation] {
        stationsNear(
            latitude: latitude,
            longitude: longitude,
            from: allStations(),
            limit: limit,
            maxDistanceKm: maxDistanceKm
        ).map(\.0)
    }

    static func resolveCityFromCoords(latitude: Double, longitude: Double) -> String {
        var best = "İstanbul"
        var bestDistance = Double.greatestFiniteMagnitude
        for (city, lat, lng) in provinceCentroids {
            let origin = CLLocation(latitude: latitude, longitude: longitude)
            let target = CLLocation(latitude: lat, longitude: lng)
            let distance = origin.distance(from: target) / 1000.0
            if distance < bestDistance {
                bestDistance = distance
                best = city
            }
        }
        return best
    }

    private static let provinceCentroids: [(String, Double, Double)] = [
        ("Adana", 37.0, 35.32), ("Adıyaman", 37.76, 38.28), ("Afyonkarahisar", 38.76, 30.54),
        ("Ağrı", 39.72, 43.05), ("Aksaray", 38.37, 34.03), ("Amasya", 40.65, 35.83),
        ("Ankara", 39.93, 32.86), ("Antalya", 36.89, 30.71), ("Ardahan", 41.11, 42.7),
        ("Artvin", 41.18, 41.82), ("Aydın", 37.85, 27.84), ("Balıkesir", 39.65, 27.89),
        ("Bartın", 41.63, 32.34), ("Batman", 37.88, 41.13), ("Bayburt", 40.26, 40.23),
        ("Bilecik", 40.14, 29.98), ("Bingöl", 38.88, 40.5), ("Bitlis", 38.4, 42.11),
        ("Bolu", 40.74, 31.61), ("Burdur", 37.72, 30.29), ("Bursa", 40.19, 29.06),
        ("Çanakkale", 40.15, 26.41), ("Çankırı", 40.6, 33.62), ("Çorum", 40.55, 34.95),
        ("Denizli", 37.78, 29.09), ("Diyarbakır", 37.91, 40.23), ("Düzce", 40.84, 31.16),
        ("Edirne", 41.68, 26.56), ("Elazığ", 38.67, 39.22), ("Erzincan", 39.75, 39.49),
        ("Erzurum", 39.9, 41.27), ("Eskişehir", 39.78, 30.52), ("Gaziantep", 37.07, 37.38),
        ("Giresun", 40.92, 38.39), ("Gümüşhane", 40.46, 39.48), ("Hakkari", 37.57, 43.74),
        ("Hatay", 36.2, 36.16), ("Iğdır", 39.92, 44.05), ("Isparta", 37.76, 30.56),
        ("İstanbul", 41.01, 28.97), ("İzmir", 38.42, 27.14), ("Kahramanmaraş", 37.58, 36.93),
        ("Karabük", 41.2, 32.63), ("Karaman", 37.18, 33.22), ("Kars", 40.6, 43.1),
        ("Kastamonu", 41.38, 33.78), ("Kayseri", 38.73, 35.48), ("Kilis", 36.72, 37.12),
        ("Kırıkkale", 39.85, 33.51), ("Kırklareli", 41.73, 27.22), ("Kırşehir", 39.15, 34.16),
        ("Kocaeli", 40.77, 29.96), ("Konya", 37.87, 32.48), ("Kütahya", 39.42, 29.98),
        ("Malatya", 38.35, 38.31), ("Manisa", 38.62, 27.43), ("Mardin", 37.31, 40.73),
        ("Mersin", 36.8, 34.64), ("Muğla", 37.22, 28.36), ("Muş", 38.73, 41.49),
        ("Nevşehir", 38.62, 34.72), ("Niğde", 37.97, 34.68), ("Ordu", 40.98, 37.88),
        ("Osmaniye", 37.07, 36.25), ("Rize", 41.02, 40.52), ("Sakarya", 40.78, 30.4),
        ("Samsun", 41.29, 36.33), ("Şanlıurfa", 37.16, 38.79), ("Siirt", 37.93, 41.94),
        ("Sinop", 42.03, 35.15), ("Sivas", 39.75, 37.02), ("Şırnak", 37.52, 42.46),
        ("Tekirdağ", 40.98, 27.51), ("Tokat", 40.31, 36.55), ("Trabzon", 41.0, 39.72),
        ("Tunceli", 39.11, 39.55), ("Uşak", 38.68, 29.41), ("Van", 38.49, 43.38),
        ("Yalova", 40.65, 29.27), ("Yozgat", 39.82, 34.8), ("Zonguldak", 41.45, 31.79),
    ]

    static func isInTurkey(_ station: EPDKStation) -> Bool {
        (35.5 ... 42.5).contains(station.latitude) && (25.0 ... 45.0).contains(station.longitude)
    }

    static func licensedSocketCount(for station: EPDKStation) -> Int {
        station.sockets.reduce(0) { $0 + $1.count }
    }

    static func googleMapsURL(for station: EPDKStation, originLat: Double? = nil, originLng: Double? = nil) -> URL? {
        var items = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(name: "destination", value: "\(station.latitude),\(station.longitude)"),
        ]
        if let originLat, let originLng {
            items.append(URLQueryItem(name: "origin", value: "\(originLat),\(originLng)"))
        }
        var components = URLComponents(string: "https://www.google.com/maps/dir/")!
        components.queryItems = items
        return components.url
    }

    static func yandexMapsURL(for station: EPDKStation, originLat: Double? = nil, originLng: Double? = nil) -> URL? {
        let destination = "\(station.latitude),\(station.longitude)"
        if let originLat, let originLng {
            return URL(string: "https://yandex.com.tr/maps/?rtext=\(originLat),\(originLng)~\(destination)&rtt=auto")
        }
        return URL(string: "https://yandex.com.tr/maps/?rtext=~\(destination)&rtt=auto")
    }

    static func mapsURL(for station: EPDKStation) -> URL? {
        URL(string: "https://maps.apple.com/?daddr=\(station.latitude),\(station.longitude)&dirflg=d")
    }

    static func distanceKm(from latitude: Double, longitude: Double, to station: EPDKStation) -> Double {
        let origin = CLLocation(latitude: latitude, longitude: longitude)
        let target = CLLocation(latitude: station.latitude, longitude: station.longitude)
        return origin.distance(from: target) / 1000.0
    }

    static func formattedDistance(from latitude: Double, longitude: Double, to station: EPDKStation) -> String {
        let km = distanceKm(from: latitude, longitude: longitude, to: station)
        if km < 1 { return String(format: "%.0f m", km * 1000) }
        return String(format: "%.1f km", km)
    }
}

private struct SeedStationDTO: Decodable {
    struct SocketDTO: Decodable {
        let type: String
        let powerKw: Int
        let count: Int
        let socketNumbers: [String]?
    }

    let id: String
    let epdkId: Int?
    let operatorName: String
    let operatorKey: String
    let stationName: String
    let city: String
    let district: String
    let latitude: Double
    let longitude: Double
    let address: String
    let sockets: [SocketDTO]
    let hasAc: Bool
    let hasDc: Bool
    let hasHpc: Bool
    let maxPowerKw: Int
    let serviceType: String?
    let phone: String?

    func toStation() -> EPDKStation {
        EPDKStation(
            id: id,
            epdkId: epdkId ?? Int(id.replacingOccurrences(of: "epdk-", with: "")) ?? 0,
            operatorName: operatorName,
            operatorKey: operatorKey,
            stationName: stationName,
            city: city,
            district: district,
            latitude: latitude,
            longitude: longitude,
            address: address,
            sockets: sockets.map {
                EPDKSocket(
                    type: $0.type,
                    powerKw: $0.powerKw,
                    count: $0.count,
                    socketNumbers: $0.socketNumbers ?? []
                )
            },
            hasAc: hasAc,
            hasDc: hasDc,
            hasHpc: hasHpc,
            maxPowerKw: maxPowerKw,
            serviceType: serviceType,
            phone: phone
        )
    }
}

struct StationVehicleOption: Identifiable, Hashable {
    let id: String
    let label: String
    let batteryKwh: Double
    let dcMaxKw: Double
}

enum StationCalculator {
    static let vehicles: [StationVehicleOption] = [
        .init(id: "togg-t10x", label: "Togg T10X Long Range", batteryKwh: 88.5, dcMaxKw: 180),
        .init(id: "tesla-my", label: "Tesla Model Y LR", batteryKwh: 75, dcMaxKw: 250),
        .init(id: "hyundai-ioniq5", label: "Hyundai Ioniq 5", batteryKwh: 77.4, dcMaxKw: 233),
        .init(id: "byd-atto3", label: "BYD Atto 3", batteryKwh: 60.5, dcMaxKw: 115),
        .init(id: "custom", label: "Özel Araç", batteryKwh: 65, dcMaxKw: 150),
    ]

    static func chargeDurationMinutes(
        batteryKwh: Double,
        startPercent: Double,
        targetPercent: Double,
        powerKw: Double
    ) -> Double {
        let kwh = batteryKwh * max(0, targetPercent - startPercent) / 100
        return max(10, (kwh / max(1, powerKw)) * 60)
    }
}
