import SwiftUI
import CoreLocation

// MARK: - Copyable profile URL

struct CopyableProfileUrlView: View {
    let memberSlug: String
    var showOpenLink: Bool = true

    @State private var copied = false

    private var profilePath: String { "/uye/\(memberSlug)/" }
    private var profileURL: String {
        AppConfig.siteBaseURL + profilePath
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("PROFİL ADRESİ")
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(AppTheme.stone400)
                    Text(profilePath)
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone800)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Button {
                    UIPasteboard.general.string = profileURL
                    copied = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        copied = false
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 14, weight: .bold))
                        Text(copied ? "Kopyalandı" : "Kopyala")
                            .font(.web(size: 8, weight: .black))
                    }
                    .foregroundStyle(copied ? AppTheme.emerald600 : AppTheme.stone600)
                    .frame(width: 72, height: 56)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                if showOpenLink, let url = URL(string: profileURL) {
                    Link(destination: url) {
                        VStack(spacing: 4) {
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 14, weight: .bold))
                            Text("Aç")
                                .font(.web(size: 8, weight: .black))
                        }
                        .foregroundStyle(AppTheme.emerald700)
                        .frame(width: 72, height: 56)
                        .background(AppTheme.emerald50)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.emerald100))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
            }

            Text(profileURL)
                .font(.web(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .lineLimit(1)
        }
    }
}

// MARK: - Garage

struct GarageView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var pickerQuery = ""
    @State private var activeCarId = ""
    @State private var selectedStation: EPDKStation?
    @State private var locationService = UserLocationService()
    @State private var nearbyCity = ""
    @State private var nearbyDistrict = "Tümü"
    @State private var locationToastMessage: String?
    @State private var locationToastIsError = false

    private var garageCities: [String] { EpdkStationsData.cities }

    private var garageDistricts: [String] {
        nearbyCity.isEmpty ? [] : EpdkStationsData.districts(for: nearbyCity)
    }

    private var nearbyStationsList: [EPDKStation] {
        EpdkStationsData.filteredNearbyStations(
            city: nearbyCity,
            district: nearbyDistrict,
            latitude: locationService.coordinate?.latitude,
            longitude: locationService.coordinate?.longitude,
            limit: 8
        )
    }

    private var garageCars: [CarSummary] {
        auth.garageCars(from: store)
    }

    private var garageCount: Int {
        auth.garageCarIds.count
    }

    private var primaryCar: CarSummary? {
        auth.primaryGarageCar(from: store)
    }

    private var displayCar: CarSummary? {
        if let match = garageCars.first(where: { $0.id == activeCarId }) { return match }
        return primaryCar ?? garageCars.first
    }

    private var otherGarageCars: [CarSummary] {
        let primaryId = auth.primaryGarageCarId.isEmpty ? primaryCar?.id : auth.primaryGarageCarId
        return garageCars.filter { $0.id != primaryId }
    }

    private var pickerResults: [CarSummary] {
        let query = pickerQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let pool: [CarSummary]
        if query.isEmpty {
            pool = Array(store.catalogCars.prefix(12))
        } else {
            pool = store.catalogCars.filter {
                $0.displayTitle.lowercased().contains(query)
            }
        }
        return pool.filter { !auth.isInGarage($0.id) }.prefix(12).map { $0 }
    }

    var body: some View {
        Group {
            if !auth.isLoggedIn {
                GuestGarageGateView {
                    auth.openAuth(message: "Aracını garajına eklemek için giriş yapın.")
                }
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        heroSection
                        if displayCar != nil {
                            calculatorSection
                        }
                        managementSection
                    }
                }
                .background(AppTheme.pageBackground)
                .onAppear {
                    syncActiveCar()
                    locationService.request()
                }
                .onChange(of: auth.garageCarIds) { _, _ in syncActiveCar() }
                .onChange(of: auth.primaryGarageCarId) { _, _ in syncActiveCar() }
                .onChange(of: locationService.coordinate?.latitude) { _, _ in syncNearbyFromGeo() }
                .onChange(of: locationService.coordinate?.longitude) { _, _ in syncNearbyFromGeo() }
                .alert(
                    locationToastIsError ? "Konum güncellenemedi" : "Konum güncellendi",
                    isPresented: Binding(
                        get: { locationToastMessage != nil },
                        set: { if !$0 { locationToastMessage = nil } }
                    )
                ) {
                    Button("Tamam", role: .cancel) { locationToastMessage = nil }
                } message: {
                    Text(locationToastMessage ?? "")
                }
            }
        }
    }

    private func syncActiveCar() {
        guard !auth.garageCarIds.isEmpty else {
            activeCarId = ""
            return
        }
        let primaryId = auth.primaryGarageCarId.isEmpty ? primaryCar?.id : auth.primaryGarageCarId
        if garageCars.contains(where: { $0.id == activeCarId }) { return }
        if let primaryId, auth.garageCarIds.contains(primaryId) {
            activeCarId = primaryId
        } else if let firstId = auth.garageCarIds.first {
            activeCarId = firstId
        }
    }

    // MARK: Hero

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            loggedInHero
        }
        .padding(16)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
    }

    private var loggedInHero: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                Text("Kişisel garaj")
                    .font(.web(size: 10, weight: .black))
                    .tracking(1.2)
            }
            .foregroundStyle(AppTheme.emerald700)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(AppTheme.emerald50)
            .overlay(Capsule().stroke(AppTheme.emerald100))
            .clipShape(Capsule())

            Text("Garajım")
                .font(.web(size: 28, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("Araçlarınızı yönetin, port bazlı menzil hesaplayın ve konumunuza göre yakın şarj noktalarını görün.")
                .font(.web(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .fixedSize(horizontal: false, vertical: true)

            if let primary = primaryCar {
                GarageCarShowcaseCard(
                    car: primary,
                    isPrimary: true,
                    brandLogos: store.brandLogos,
                    onOpenDetail: { store.openCarDetail(primary) }
                )
                if !otherGarageCars.isEmpty {
                    GarageOtherCarsStrip(
                        cars: otherGarageCars,
                        activeCarId: displayCar?.id ?? "",
                        brandLogos: store.brandLogos,
                        onSelect: { activeCarId = $0 }
                    )
                }
            } else if auth.garageCarIds.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(Color(hex: 0x6EE7B7))
                    Text("Henüz garajınızda araç yok")
                        .font(.web(size: 16, weight: .black))
                        .foregroundStyle(.white)
                    Text("Aşağıdan katalogda arayıp ilk aracınızı ekleyin.")
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone400)
                }
                .frame(maxWidth: .infinity)
                .padding(28)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.heroOverlayStroke, style: StrokeStyle(lineWidth: 1, dash: [6])))
                .clipShape(RoundedRectangle(cornerRadius: 24))
            } else {
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(Color(hex: 0x6EE7B7))
                    Text("\(garageCount) araç garajınızda yükleniyor…")
                        .font(.web(size: 14, weight: .black))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(28)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.heroOverlayStroke, style: StrokeStyle(lineWidth: 1, dash: [6])))
                .clipShape(RoundedRectangle(cornerRadius: 24))
            }
        }
    }

    private func syncNearbyFromGeo() {
        guard let coordinate = locationService.coordinate, !locationService.outsideTurkey else { return }
        Task {
            let resolved = await EpdkStationsData.resolveCityDistrictFromGeoAsync(
                stations: EpdkStationsData.allStations(),
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )
            guard let resolved else { return }
            await MainActor.run {
                nearbyCity = resolved.city
                nearbyDistrict = EpdkStationsData.pickDistrictSelection(
                    city: resolved.city,
                    district: resolved.district,
                    stations: EpdkStationsData.allStations()
                )
            }
        }
    }

    private func handleGeoUpdate() {
        locationService.request(withFeedback: true) { result in
            switch result {
            case .success(let latitude, let longitude):
                Task {
                    let resolved = await EpdkStationsData.resolveCityDistrictFromGeoAsync(
                        stations: EpdkStationsData.allStations(),
                        latitude: latitude,
                        longitude: longitude
                    )
                    await MainActor.run {
                        if let resolved {
                            nearbyCity = resolved.city
                            nearbyDistrict = EpdkStationsData.pickDistrictSelection(
                                city: resolved.city,
                                district: resolved.district,
                                stations: EpdkStationsData.allStations()
                            )
                            let district = resolved.district.isEmpty ? "" : " / \(resolved.district)"
                            locationToastIsError = false
                            locationToastMessage = "Konum güncellendi: \(resolved.city)\(district)"
                        } else {
                            syncNearbyFromGeo()
                            locationToastIsError = false
                            locationToastMessage = "Konum güncellendi."
                        }
                    }
                }
            case .denied:
                locationToastIsError = true
                locationToastMessage = "Konum izni reddedildi. Ayarlar → Oto Menzil → Konum → «Uygulama Kullanılırken» seçeneğini açın."
            case .timeout:
                locationToastIsError = true
                locationToastMessage = "Konum isteği zaman aşımına uğradı. GPS sinyalinizi kontrol edip tekrar deneyin."
            case .outsideTurkey:
                locationToastIsError = true
                locationToastMessage = "Konumunuz Türkiye dışında görünüyor. Simülatör kullanıyorsanız Features → Location → Custom Location ile Türkiye koordinatı seçin."
            case .unavailable(let message):
                locationToastIsError = true
                locationToastMessage = message.isEmpty ? "Konum alınamadı." : message
            }
        }
    }

    // MARK: Calculator + stations

    @ViewBuilder
    private var calculatorSection: some View {
        if let car = displayCar {
            VStack(spacing: 16) {
                nearbyStationsCard(for: car)
                GaragePortChargeCalculator(car: car, nearbyStation: selectedStation)
            }
            .padding(16)
        }
    }

    private func nearbyStationsCard(for car: CarSummary) -> some View {
        let stations = nearbyStationsList

        return VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [AppTheme.emerald600, AppTheme.emerald700],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 92)

                HStack(alignment: .bottom, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.18))
                            .frame(width: 44, height: 44)
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(car.brand) \(car.model)")
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                        Text("Yakın şarj istasyonları")
                            .font(.web(size: 18, weight: .black))
                            .foregroundStyle(.white)
                        if locationService.coordinate != nil {
                            Text("Konumunuza göre sıralandı")
                                .font(.web(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.8))
                        } else if locationService.authorizationDenied {
                            Text("Konum izni kapalı — Ayarlar'dan açın")
                                .font(.web(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        } else if locationService.isLoading {
                            Text("Konum alınıyor…")
                                .font(.web(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        } else if !nearbyCity.isEmpty {
                            Text("\(nearbyCity) bölgesindeki istasyonlar")
                                .font(.web(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        } else {
                            Text("Konum veya il seçerek istasyonları görün")
                                .font(.web(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
            }

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Menu {
                        Button("İl seçin (isteğe bağlı)") {
                            nearbyCity = ""
                            nearbyDistrict = "Tümü"
                        }
                        ForEach(garageCities, id: \.self) { city in
                            Button(city) {
                                nearbyCity = city
                                nearbyDistrict = "Tümü"
                            }
                        }
                    } label: {
                        garageSelectorLabel("🇹🇷 \(nearbyCity.isEmpty ? "İl seçin" : nearbyCity)", trailing: "▼")
                    }

                    Menu {
                        Button("Tüm ilçeler") { nearbyDistrict = "Tümü" }
                        ForEach(garageDistricts, id: \.self) { district in
                            Button(district) { nearbyDistrict = district }
                        }
                    } label: {
                        garageSelectorLabel(
                            nearbyDistrict == "Tümü" ? "📍 Tüm ilçeler" : nearbyDistrict,
                            trailing: "▼"
                        )
                    }
                    .disabled(nearbyCity.isEmpty)
                    .opacity(nearbyCity.isEmpty ? 0.55 : 1)
                }

                Button(action: handleGeoUpdate) {
                    HStack(spacing: 8) {
                        Image(systemName: locationService.isLoading ? "location.circle" : "location.fill")
                        Text(locationService.isLoading ? "Konum alınıyor…" : "Konumu güncelle")
                            .font(.web(size: 10, weight: .black))
                    }
                    .foregroundStyle(AppTheme.emerald700)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.emerald50)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(locationService.isLoading)

                if locationService.isLoading && locationService.coordinate == nil && nearbyCity.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Konumunuz alınıyor…")
                            .font(.web(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.stone500)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                if stations.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "location.slash")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(AppTheme.stone400)
                        if locationService.coordinate == nil {
                            if locationService.authorizationDenied {
                                VStack(spacing: 8) {
                                    Text("Yakın istasyonları görmek için konum izni gerekli.")
                                        .font(.web(size: 12, weight: .semibold))
                                        .foregroundStyle(AppTheme.stone700)
                                        .multilineTextAlignment(.center)
                                    Text("Ayarlar → Oto Menzil → Konum → «Uygulama Kullanılırken» seçeneğini açın.")
                                        .font(.web(size: 11, weight: .medium))
                                        .foregroundStyle(AppTheme.stone500)
                                        .multilineTextAlignment(.center)
                                }
                            } else if locationService.isLoading && nearbyCity.isEmpty {
                                Text("Konumunuz alınıyor…")
                                    .font(.web(size: 12, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                                    .multilineTextAlignment(.center)
                            } else if nearbyCity.isEmpty {
                                Text("Konum izni verin veya yukarıdan il seçerek istasyonları listeleyin.")
                                    .font(.web(size: 12, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                                    .multilineTextAlignment(.center)
                            } else {
                                Text("Seçilen bölgede istasyon bulunamadı. İlçe filtresini genişletin.")
                                    .font(.web(size: 12, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                                    .multilineTextAlignment(.center)
                            }
                        } else {
                            Text("120 km çevrenizde şarj istasyonu bulunamadı. Daha geniş arama için tüm istasyonlar sayfasına gidebilirsiniz.")
                                .font(.web(size: 12, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(stations) { station in
                                stationPreviewCard(station, selected: selectedStation?.id == station.id)
                            }
                        }
                        .padding(.horizontal, 2)
                    }

                    if let selectedStation {
                        stationDetailPanel(selectedStation)
                    }
                }

                Button { store.navigate(.stations) } label: {
                    HStack {
                        Text("Tüm şarj istasyonlarını gör")
                            .font(.web(size: 11, weight: .black))
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(AppTheme.emerald700)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(AppTheme.emerald50)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }

    private func garageSelectorLabel(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title)
                .font(.web(size: 13, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(trailing)
                .font(.web(size: 10, weight: .bold))
                .foregroundStyle(AppTheme.stone500)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(AppTheme.elevatedSurface)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func stationPreviewCard(_ station: EPDKStation, selected: Bool) -> some View {
        Button {
            selectedStation = station
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(String(station.operatorName.prefix(1)).uppercased())
                        .font(.web(size: 12, weight: .black))
                        .foregroundStyle(AppTheme.emerald700)
                        .frame(width: 32, height: 32)
                        .background(AppTheme.emerald50)
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(station.operatorName)
                            .font(.web(size: 9, weight: .black))
                            .foregroundStyle(AppTheme.emerald600)
                            .lineLimit(1)
                        Text(station.district)
                            .font(.web(size: 9, weight: .medium))
                            .foregroundStyle(AppTheme.stone500)
                    }
                }

                Text(station.stationName)
                    .font(.web(size: 12, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(height: 34, alignment: .topLeading)

                HStack(spacing: 6) {
                    if let coordinate = locationService.coordinate {
                        Label(
                            EpdkStationsData.formattedDistance(
                                from: coordinate.latitude,
                                longitude: coordinate.longitude,
                                to: station
                            ),
                            systemImage: "location.fill"
                        )
                        .font(.web(size: 9, weight: .bold))
                        .foregroundStyle(AppTheme.stone600)
                    }
                    Label("\(EpdkStationsData.formatStationPowerLabel(for: station))", systemImage: "bolt.fill")
                        .font(.web(size: 9, weight: .bold))
                        .foregroundStyle(AppTheme.emerald700)
                }

                Text("\(EpdkStationsData.licensedSocketCount(for: station)) lisanslı soket")
                    .font(.web(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.emerald50)
                    .clipShape(Capsule())
            }
            .padding(12)
            .frame(width: 196, alignment: .leading)
            .background(selected ? AppTheme.emerald50 : AppTheme.stone50)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(selected ? AppTheme.emerald500 : AppTheme.border, lineWidth: selected ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private func stationDetailPanel(_ station: EPDKStation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(station.stationName)
                .font(.web(size: 14, weight: .black))
                .foregroundStyle(AppTheme.stone900)

            Text("\(station.operatorName) · \(station.address)")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            HStack(spacing: 8) {
                if station.hasDc {
                    portTypeChip("DC", power: station.maxPowerKw)
                }
                if station.hasAc {
                    portTypeChip("AC", power: min(station.maxPowerKw, 22))
                }
                if station.hasHpc {
                    portTypeChip("HPC", power: station.maxPowerKw)
                }
            }

            stationDirectionsButtons(station)
        }
        .padding(14)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func portTypeChip(_ label: String, power: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Text("\(power) kW")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone900)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func stationDirectionsButtons(_ station: EPDKStation) -> some View {
        let originLat = locationService.coordinate?.latitude
        let originLng = locationService.coordinate?.longitude

        return VStack(alignment: .leading, spacing: 8) {
            Text("Yol Tarifi Al")
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            VStack(spacing: 8) {
                if let url = EpdkStationsData.googleMapsURL(for: station, originLat: originLat, originLng: originLng) {
                    garageMapLinkButton(title: "Google Maps", badge: "G", tint: Color(hex: 0x4285F4), url: url)
                }
                if let url = EpdkStationsData.yandexMapsURL(for: station, originLat: originLat, originLng: originLng) {
                    garageMapLinkButton(title: "Yandex Navigasyon", badge: "Y", tint: Color(hex: 0xFC3F1D), url: url)
                }
                if let url = EpdkStationsData.mapsURL(for: station) {
                    garageMapLinkButton(title: "Apple Haritalar", badge: "", tint: AppTheme.stone800, url: url)
                }
            }
        }
        .padding(12)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func garageMapLinkButton(title: String, badge: String, tint: Color, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 10) {
                Text(badge)
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Text(title)
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.stone850)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.web(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.stone400)
            }
            .padding(10)
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: Management

    private var managementSection: some View {
        VStack(spacing: 16) {
            garageGridSection
            carPickerSection
        }
        .padding(16)
        .padding(.bottom, 24)
    }

    private var garageGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "car.fill")
                    .foregroundStyle(AppTheme.emerald500)
                Text("Garajdaki Araçlar (\(garageCount))")
                    .font(.web(size: 12, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
            }

            if !auth.isLoggedIn {
                Text("Garajınızı görmek için giriş yapın.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            } else if auth.garageCarIds.isEmpty {
                Text("Garajınız boş")
                    .font(.web(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.stone600)
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(AppTheme.stone50)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, style: StrokeStyle(lineWidth: 1, dash: [5])))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(garageCars) { car in
                        garageManagementCard(car)
                    }
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func garageManagementCard(_ car: CarSummary) -> some View {
        let isPrimary = car.id == auth.primaryGarageCarId || (auth.primaryGarageCarId.isEmpty && car.id == primaryCar?.id)
        let isActive = car.id == displayCar?.id

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button { activeCarId = car.id } label: {
                    AsyncImage(url: car.heroImageURL) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        } else {
                            AppTheme.stone100
                        }
                    }
                    .frame(width: 72, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text(car.displayTitle)
                        .font(.web(size: 12, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(2)
                    Text("\(car.rangeKm ?? 0) km · \(car.batteryDisplay ?? "—")")
                        .font(.web(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
            }

            HStack(spacing: 12) {
                if isPrimary {
                    Label("Ana araç", systemImage: "crown.fill")
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(AppTheme.emerald700)
                } else {
                    Button {
                        Task { await auth.setPrimaryGarageCar(car.id) }
                    } label: {
                        Label("Ana araç yap", systemImage: "crown")
                            .font(.web(size: 9, weight: .black))
                            .foregroundStyle(AppTheme.emerald700)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    Task { await auth.toggleGarageCar(car.id, store: store) }
                } label: {
                    Label("Kaldır", systemImage: "trash")
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(AppTheme.red600)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
            .overlay(alignment: .top) {
                Rectangle().fill(AppTheme.borderLight).frame(height: 1).offset(y: -6)
            }
        }
        .padding(12)
        .background(isActive ? AppTheme.emerald50.opacity(0.6) : AppTheme.stone50.opacity(0.5))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isActive ? AppTheme.emerald500.opacity(0.5) : AppTheme.border)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var carPickerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Araç Ara")
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("Katalogdan aracınızı bulup garajınıza ekleyin.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.stone400)
                TextField("Marka veya model ara...", text: $pickerQuery)
                    .font(.web(size: 13, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            if pickerResults.isEmpty {
                Text("Sonuç bulunamadı.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                    ForEach(pickerResults) { car in
                        CarCatalogCardView(
                            car: car,
                            layout: .grid,
                            brandLogos: store.brandLogos,
                            isComparing: store.isComparing(car.id),
                            isFavorite: auth.isFavorite(car.id),
                            isInGarage: auth.isInGarage(car.id),
                            isLoggedIn: auth.isLoggedIn,
                            garageBusy: auth.busyGarageCarIds.contains(car.id),
                            onDetail: { store.openCarDetail(car) },
                            onCompare: { store.toggleCompare(car) },
                            onToggleFavorite: { Task { await auth.toggleFavorite(car.id) } },
                            onToggleGarage: { Task { await auth.toggleGarageCar(car.id, store: store) } },
                            onBrandTap: { store.openBrand(car.brand) }
                        )
                    }
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }
}

// MARK: - Garage subviews

private struct GarageCarShowcaseCard: View {
    let car: CarSummary
    let isPrimary: Bool
    var brandLogos: [String: String]
    var onOpenDetail: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onOpenDetail) {
                ZStack(alignment: .bottomLeading) {
                    AsyncImage(url: car.heroImageURL) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        } else {
                            AppTheme.stone900
                                .overlay(Image(systemName: "car.fill").font(.system(size: 40)).foregroundStyle(AppTheme.stone600))
                        }
                    }
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
                    .clipped()

                    LinearGradient(colors: [.clear, AppTheme.stone950.opacity(0.85)], startPoint: .center, endPoint: .bottom)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            BrandLogoView(brand: car.brand, logoURL: brandLogos[car.brand], size: 22)
                            if isPrimary {
                                Label("Ana araç", systemImage: "crown.fill")
                                    .font(.web(size: 9, weight: .black))
                                    .foregroundStyle(Color(hex: 0xA7F3D0))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(AppTheme.emerald500.opacity(0.2))
                                    .overlay(Capsule().stroke(AppTheme.emerald500.opacity(0.3)))
                                    .clipShape(Capsule())
                            }
                        }
                        Text(car.displayTitle)
                            .font(.web(size: 22, weight: .black))
                            .foregroundStyle(.white)
                        if let year = car.year, let body = car.bodyType, let segment = car.segment, let drive = car.driveType {
                            Text("\(year) · \(body) · \(segment) segment · \(drive)")
                                .font(.web(size: 12, weight: .medium))
                                .foregroundStyle(AppTheme.stone300)
                        }
                    }
                    .padding(16)
                }
            }
            .buttonStyle(.plain)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                showcaseStat("WLTP Menzil", value: "\(car.rangeKm ?? 0) km", icon: "gauge.with.dots.needle.67percent")
                showcaseStat("Batarya", value: car.batteryDisplay ?? "—", icon: "battery.100.bolt")
                showcaseStat("10-80 DC", value: car.chargingDisplay ?? "—", icon: "bolt.fill")
                showcaseStat("Güç", value: car.powerDisplay ?? "—", icon: "sparkles")
                showcaseStat("0-100", value: car.accelerationDisplay ?? "—", icon: "gauge.with.dots.needle.67percent")
                showcaseStat("Bagaj", value: car.trunkLiters.map { "\($0) L" } ?? "—", icon: "shippingbox.fill")
            }
            .padding(16)
            .background(AppTheme.cardBackground)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
    }

    private func showcaseStat(_ label: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.emerald600)
            Text(label.uppercased())
                .font(.web(size: 8, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Text(value)
                .font(.web(size: 14, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.elevatedSurface)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct GarageOtherCarsStrip: View {
    let cars: [CarSummary]
    let activeCarId: String
    var brandLogos: [String: String]
    var onSelect: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Diğer araçlarınız")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
                .tracking(1)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(cars) { car in
                        Button { onSelect(car.id) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                carThumbnail(car)
                                    .frame(width: 160, height: 90)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(car.id == activeCarId ? AppTheme.emerald500 : AppTheme.border, lineWidth: car.id == activeCarId ? 2 : 1)
                                    )

                                Text(car.displayTitle)
                                    .font(.web(size: 11, weight: .black))
                                    .foregroundStyle(car.id == activeCarId ? AppTheme.emerald700 : AppTheme.stone900)
                                    .lineLimit(1)
                                Text("\(car.rangeKm ?? 0) km · \(car.batteryDisplay ?? "—")")
                                    .font(.web(size: 9, weight: .semibold))
                                    .foregroundStyle(AppTheme.stone600)
                            }
                            .padding(10)
                            .frame(width: 180)
                            .background(
                                car.id == activeCarId
                                    ? AppTheme.emerald50
                                    : AppTheme.cardBackground
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(car.id == activeCarId ? AppTheme.emerald500 : AppTheme.border, lineWidth: car.id == activeCarId ? 2 : 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(car.id == activeCarId ? 0.08 : 0.04), radius: 8, y: 3)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func carThumbnail(_ car: CarSummary) -> some View {
        AsyncImage(url: car.heroImageURL) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            default:
                AppTheme.stone800
            }
        }
    }
}

private struct GarageCarPickerCard: View {
    let car: CarSummary
    var brandLogos: [String: String]
    var onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: car.heroImageURL) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    AppTheme.stone100
                }
            }
            .frame(height: 80)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Text(car.displayTitle)
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .lineLimit(2)

            Button(action: onAdd) {
                Text("Garaja Ekle")
                    .font(.web(size: 9, weight: .black))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(AppTheme.emerald600)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct GaragePortChargeCalculator: View {
    let car: CarSummary
    var nearbyStation: EPDKStation?

    @State private var selectedPortId: String = GarageChargeCalculator.defaultPorts[2].id
    @State private var startPercent: Double = 20
    @State private var targetPercent: Double = 80

    private var portOptions: [GaragePortOption] {
        GarageChargeCalculator.defaultPorts
    }

    private var selectedPort: GaragePortOption {
        portOptions.first(where: { $0.id == selectedPortId }) ?? portOptions[0]
    }

    private var session: GarageChargeSession {
        GarageChargeCalculator.calculate(
            car: car,
            port: selectedPort,
            startPercent: Int(startPercent),
            targetPercent: Int(targetPercent)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            VStack(alignment: .leading, spacing: 16) {
                portChips
                batteryGauge
                sliders
                statCards
                footerNote
            }
            .padding(16)
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "gauge.with.dots.needle.67percent")
                .font(.system(size: 20))
                .foregroundStyle(Color(hex: 0x6EE7B7))
                .frame(width: 40, height: 40)
                .background(AppTheme.emerald500.opacity(0.2))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald500.opacity(0.3)))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text("Menzil hesaplayıcı")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0x6EE7B7))
                Text(car.displayTitle)
                    .font(.web(size: 16, weight: .black))
                    .foregroundStyle(.white)
                Text(nearbyStation.map { "\($0.stationName) · seçili port gücüne göre süre ve menzil kazancı" } ?? "Genel port güçleriyle tahmini şarj süresi ve menzil kazancı")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone400)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [AppTheme.stone950, AppTheme.stone900, Color(hex: 0x064E3B)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
    }

    private var portChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Şarj portu", systemImage: "powerplug.fill")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            FlowWrap(spacing: 8) {
                ForEach(portOptions) { port in
                    Button { selectedPortId = port.id } label: {
                        Text(port.label)
                            .font(.web(size: 9, weight: .black))
                            .foregroundStyle(selectedPortId == port.id ? .white : AppTheme.stone600)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(selectedPortId == port.id ? AppTheme.stone950 : AppTheme.stone50)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(selectedPortId == port.id ? AppTheme.stone950 : AppTheme.border)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var batteryGauge: some View {
        let fillColor: Color = {
            if targetPercent <= 20 { return AppTheme.red600 }
            if targetPercent <= 55 { return Color(hex: 0xF59E0B) }
            if targetPercent <= 80 { return Color(hex: 0x3B82F6) }
            return AppTheme.emerald500
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Batarya simülasyonu")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone500)
                Spacer()
                Text("%\(Int(targetPercent))")
                    .font(.web(size: 14, weight: .black))
                    .foregroundStyle(AppTheme.emerald600)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.stone300)
                    Capsule()
                        .fill(fillColor)
                        .frame(width: geo.size.width * targetPercent / 100)
                    Rectangle()
                        .fill(AppTheme.stone900.opacity(0.3))
                        .frame(width: 2)
                        .offset(x: geo.size.width * startPercent / 100 - 1)
                }
            }
            .frame(height: 14)

            HStack {
                Text("Başlangıç %\(Int(startPercent))")
                Spacer()
                Text("Hedef %\(Int(targetPercent))")
            }
            .font(.web(size: 10, weight: .bold))
            .foregroundStyle(AppTheme.stone500)
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var sliders: some View {
        VStack(spacing: 12) {
            sliderBlock(title: "Mevcut şarj", value: $startPercent, max: 90, accent: AppTheme.stone800) {
                if startPercent >= targetPercent {
                    targetPercent = min(100, startPercent + 10)
                }
            }
            sliderBlock(title: "Hedef şarj", value: $targetPercent, min: startPercent + 10, max: 100, accent: AppTheme.emerald600, highlighted: true)
        }
    }

    private func sliderBlock(
        title: String,
        value: Binding<Double>,
        min: Double = 0,
        max: Double,
        accent: Color,
        highlighted: Bool = false,
        onChange: (() -> Void)? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title.uppercased())
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(highlighted ? AppTheme.emerald700 : AppTheme.stone500)
                Spacer()
                Text("%\(Int(value.wrappedValue))")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(highlighted ? AppTheme.emerald700 : AppTheme.stone800)
            }
            Slider(value: value, in: min ... max, step: 5)
                .tint(accent)
                .onChange(of: value.wrappedValue) { _, _ in onChange?() }
        }
        .padding(12)
        .background(highlighted ? AppTheme.emerald50.opacity(0.5) : AppTheme.stone50)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(highlighted ? AppTheme.emerald250 : AppTheme.border)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var statCards: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            calcStat(icon: "battery.100.bolt", label: "Aktarılan enerji", value: "\(session.energyKwh) kWh", accent: false)
            calcStat(icon: "timer", label: "Tahmini süre", value: "~\(session.durationMins) dk", accent: false)
            calcStat(icon: "gauge.with.dots.needle.67percent", label: "Kazanılan menzil", value: "+\(session.rangeGainedKm) km", accent: true)
            calcStat(icon: "bolt.fill", label: "Etkin güç", value: "\(session.effectiveSpeedKw) kW", accent: false)
        }
    }

    private func calcStat(icon: String, label: String, value: String, accent: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(accent ? AppTheme.emerald600 : AppTheme.stone400)
            Text(label.uppercased())
                .font(.web(size: 8, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Text(value)
                .font(.web(size: 15, weight: .black))
                .foregroundStyle(accent ? AppTheme.emerald700 : AppTheme.stone900)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(accent ? AppTheme.emerald50 : AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(accent ? AppTheme.emerald250 : AppTheme.border)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var footerNote: some View {
        let battery = car.batteryKwh ?? 65
        let range = car.rangeKm ?? 400
        let dcMax = GarageChargeCalculator.estimateDcMaxKw(for: car)
        return Text("\(battery.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", battery) : String(format: "%.1f", battery)) kWh batarya · \(range) km WLTP · DC üst sınır \(dcMax) kW. %80 üzeri dolumda koruma payı eklenir.")
            .font(.web(size: 10, weight: .medium))
            .foregroundStyle(AppTheme.stone500)
            .padding(.top, 4)
            .overlay(alignment: .top) {
                Rectangle().fill(AppTheme.borderLight).frame(height: 1).offset(y: -8)
            }
    }
}

private struct FlowWrap<Content: View>: View {
    var spacing: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: spacing)], spacing: spacing) {
            content()
        }
    }
}

// MARK: - Profile (read-only)

struct ProfileView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    private var favoriteCars: [CarSummary] {
        auth.favorites.compactMap { store.carSummary(for: $0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if auth.isLoggedIn, let user = auth.currentUser {
                    profileCard(user)
                } else {
                    loggedOutPrompt
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
    }

    private var loggedOutPrompt: some View {
        VStack(spacing: 14) {
            Image(systemName: "exclamationmark.octagon.fill")
                .font(.system(size: 28))
                .foregroundStyle(AppTheme.amber800)
            Text("Oturum Açmanız Gerekiyor")
                .font(.web(size: 16, weight: .black))
            Text("Üye profilinizi görüntülemek için giriş yapmalısınız.")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .multilineTextAlignment(.center)
            Button {
                auth.openAuth(message: "Profil sayfasını görebilmek için giriş yapmanız gerekir.")
            } label: {
                Text("GİRİŞ YAP VEYA KAYDOL")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(AppTheme.stone950)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppTheme.emerald500)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func profileCard(_ user: UserProfile) -> some View {
        let isAdmin = user.isAdmin == true
        let avatarColor = user.avatarColor ?? "emerald"

        return VStack(spacing: 0) {
            if isAdmin {
                adminBanner
            }

            VStack(spacing: 0) {
                Rectangle()
                    .fill(isAdmin ? Color(hex: 0x7C3AED) : AppTheme.emerald500)
                    .frame(height: 6)

                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top, spacing: 16) {
                        Text((user.username).prefix(1).uppercased())
                            .font(.web(size: 28, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 80, height: 80)
                            .background(ProfileAvatarTheme.color(for: avatarColor))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.stone100, lineWidth: 3))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(user.username.uppercased())
                                .font(.web(size: 20, weight: .black))
                                .foregroundStyle(AppTheme.stone900)
                            if isAdmin {
                                Label("Yönetici", systemImage: "shield.fill")
                                    .font(.web(size: 10, weight: .black))
                                    .foregroundStyle(Color(hex: 0x7C3AED))
                            }
                            if let slug = user.memberSlug, !slug.isEmpty {
                                Text("@\(slug)")
                                    .font(.web(size: 13, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                            }
                            Text(isAdmin ? "Site Yöneticisi" : "Aktif Üye")
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(isAdmin ? Color(hex: 0x7C3AED) : AppTheme.emerald700)
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        infoTile(title: "E-posta", value: user.email, icon: "envelope")
                        infoTile(title: "Üyelik tarihi", value: user.memberSince ?? "—", icon: nil)
                        infoTile(title: "Durum", value: isAdmin ? "YÖNETİCİ ÜYE" : "AKTİF ÜYE", icon: nil)
                    }

                    if let slug = user.memberSlug, !slug.isEmpty {
                        CopyableProfileUrlView(memberSlug: slug)
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                        statTile("Yorum", value: "0")
                        statTile("Favori", value: "\(auth.favorites.count)")
                        statTile("Rozet", value: "0")
                        statTile("Garaj", value: "\(auth.garageCarIds.count)")
                    }

                    profileFavoritesSection

                    Button { store.navigate(.settings) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "gearshape.fill")
                            Text("Hesap bilgilerini düzenle (Ayarlar)")
                                .font(.web(size: 11, weight: .black))
                        }
                        .foregroundStyle(AppTheme.emerald600)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                    .overlay(alignment: .top) {
                        Rectangle().fill(AppTheme.borderLight).frame(height: 1).offset(y: -12)
                    }
                }
                .padding(20)
            }
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
        }
    }

    private var adminBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Label("Site Yöneticisi", systemImage: "crown.fill")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0xC4B5FD))
                Text("Yönetici Profili")
                    .font(.web(size: 18, weight: .black))
                    .foregroundStyle(.white)
            }
            Spacer()
        }
        .padding(16)
        .background(
            LinearGradient(colors: [Color(hex: 0x4C1D95), Color(hex: 0x312E81), AppTheme.stone950], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
        .padding(.bottom, 12)
    }

    private func infoTile(title: String, value: String, icon: String?, mono: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone400)
                }
                Text(value)
                    .font(.web(size: mono ? 11 : 12, weight: .semibold))
                    .foregroundStyle(AppTheme.stone800)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func statTile(_ label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(label.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            Text(value)
                .font(.web(size: 18, weight: .black))
                .foregroundStyle(AppTheme.stone900)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var profileFavoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Favori Araçlarım (\(favoriteCars.count))", systemImage: "heart.fill")
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(AppTheme.rose500)
            Text("İlgilendiğiniz modeller; garajınızdaki sahip olduğunuz araçlardan ayrıdır.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            if favoriteCars.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "heart")
                        .font(.system(size: 28))
                        .foregroundStyle(AppTheme.stone300)
                    Text("Henüz favori aracınız yok.")
                        .font(.web(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone500)
                    Button { store.navigate(.search) } label: {
                        Text("Araç Kataloğuna Git")
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(AppTheme.stone950)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, style: StrokeStyle(lineWidth: 1, dash: [5])))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(favoriteCars) { car in
                            Button { store.openCarDetail(car) } label: {
                                HStack(spacing: 10) {
                                    AsyncImage(url: car.heroImageURL) { phase in
                                        if case .success(let image) = phase {
                                            image.resizable().scaledToFill()
                                        } else {
                                            AppTheme.stone100
                                        }
                                    }
                                    .frame(width: 52, height: 52)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(car.displayTitle)
                                            .font(.web(size: 11, weight: .black))
                                            .foregroundStyle(AppTheme.stone900)
                                            .lineLimit(2)
                                        Text("→ İncele")
                                            .font(.web(size: 9, weight: .bold))
                                            .foregroundStyle(AppTheme.emerald600)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(10)
                                .background(AppTheme.stone50.opacity(0.5))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                            .overlay(alignment: .topTrailing) {
                                Button {
                                    Task { await auth.toggleFavorite(car.id) }
                                } label: {
                                    Image(systemName: "heart.fill")
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.rose500)
                                        .padding(8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxHeight: favoriteCars.count > 4 ? 320 : nil)
            }
        }
        .padding(.top, 4)
        .overlay(alignment: .top) {
            Rectangle().fill(AppTheme.borderLight).frame(height: 1).offset(y: -12)
        }
    }
}

// MARK: - Settings

struct AccountSettingsView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore

    @State private var username = ""
    @State private var email = ""
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var avatarColor = "emerald"
    @State private var notice = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if auth.isLoggedIn {
                    settingsHero
                    accountFormCard
                    preferencesCard
                    avatarThemeCard
                    quickLinks
                    logoutButton
                } else {
                    settingsLoggedOut
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
        .onAppear { syncFields() }
        .onChange(of: auth.currentUser?.email) { _, _ in syncFields() }
    }

    private var settingsLoggedOut: some View {
        VStack(spacing: 16) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 36))
                .foregroundStyle(AppTheme.emerald500)
            Text("Ayarlar")
                .font(.web(size: 22, weight: .black))
            Text("Tercihlerinizi ve hesap ayarlarınızı yönetmek için giriş yapmalısınız.")
                .font(.web(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .multilineTextAlignment(.center)
            Button {
                auth.openAuth(message: "Ayarlarınızı yönetmek için giriş yapın.")
            } label: {
                Text("Giriş Yap")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(AppTheme.emerald600)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    private var settingsHero: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hesap")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(Color(hex: 0x6EE7B7))
            Text("Ayarlar")
                .font(.web(size: 26, weight: .black))
                .foregroundStyle(.white)
            Text("Ad, e-posta, şifre, profil teması ve favoriler. Üye profilinizi görüntülemek için profil sayfanıza gidin.")
                .font(.web(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.stone300)
                .fixedSize(horizontal: false, vertical: true)

            Button { store.navigate(.profile) } label: {
                Text("Profil sayfasına git →")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(Color(hex: 0x6EE7B7))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [AppTheme.stone950, AppTheme.stone900, Color(hex: 0x064E3B)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var accountFormCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Hesap bilgileri", systemImage: "key.fill")
                .font(.web(size: 13, weight: .black))
                .foregroundStyle(AppTheme.stone900)

            if !notice.isEmpty {
                Text(notice)
                    .font(.web(size: 11, weight: .semibold))
                    .foregroundStyle(notice.contains("kaydedildi") ? AppTheme.emerald700 : .red)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.emerald50)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            settingsField(title: "Ad Soyad", text: $username)

            VStack(alignment: .leading, spacing: 6) {
                Text("PROFİL KULLANICI ADI")
                    .font(.web(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.stone450)
                if let slug = auth.currentUser?.memberSlug, !slug.isEmpty {
                    CopyableProfileUrlView(memberSlug: slug, showOpenLink: false)
                    Text("Kullanıcı adı üyelik sırasında seçilir ve değiştirilemez.")
                        .font(.web(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                } else {
                    Text("Kullanıcı adı tanımlı değil.")
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
            }

            settingsField(title: "E-posta", text: $email, keyboard: .emailAddress)

            Divider()

            settingsSecureField(title: "Mevcut şifre", text: $currentPassword)
            settingsSecureField(title: "Yeni şifre", text: $newPassword, placeholder: "Değiştirmek istiyorsanız girin")

            Button {
                Task {
                    if let message = await auth.updateProfile(
                        username: username,
                        email: email,
                        currentPassword: currentPassword,
                        newPassword: newPassword,
                        avatarColor: avatarColor
                    ) {
                        notice = message
                        currentPassword = ""
                        newPassword = ""
                    } else if let error = auth.lastError {
                        notice = error
                    }
                }
            } label: {
                Group {
                    if auth.isSubmitting { ProgressView().tint(.white) }
                    else {
                        Label("Hesap bilgilerini kaydet", systemImage: "square.and.arrow.down")
                    }
                }
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.emerald600)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(auth.isSubmitting)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Uygulama tercihleri")
                .font(.web(size: 13, weight: .black))
            Text("Uygulama tercihleri cihazınızda saklanır.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            toggleRow(title: "Bildirimler", subtitle: "Kampanya ve güncelleme bildirimleri", isOn: Binding(get: { preferences.pushNotificationsEnabled }, set: { preferences.pushNotificationsEnabled = $0 }))
            toggleRow(title: "Veri doğrulama", subtitle: "Yalnızca doğrulanmış teknik verileri vurgula", isOn: Binding(get: { preferences.showVerifiedDataOnly }, set: { preferences.showVerifiedDataOnly = $0 }))
            toggleRow(title: "Analitik", subtitle: "Anonim kullanım istatistiklerini paylaş", isOn: Binding(get: { preferences.analyticsEnabled }, set: { preferences.analyticsEnabled = $0 }))
            toggleRow(title: "Kompakt kartlar", subtitle: "Katalog listesinde daha sıkı kart düzeni", isOn: Binding(get: { preferences.compactCatalogCards }, set: { preferences.compactCatalogCards = $0 }))
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var avatarThemeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Profil teması", systemImage: "paintpalette.fill")
                .font(.web(size: 13, weight: .black))
            Text("Menü ve profil avatarınızda kullanılan renk teması.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            HStack(spacing: 12) {
                Text((username.isEmpty ? "U" : username).prefix(1).uppercased())
                    .font(.web(size: 18, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(ProfileAvatarTheme.color(for: avatarColor))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                Text("Önizleme")
                    .font(.web(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.stone600)
            }

            FlowWrap(spacing: 8) {
                ForEach(ProfileAvatarTheme.options, id: \.key) { option in
                    Button {
                        avatarColor = option.key
                    } label: {
                        HStack(spacing: 6) {
                            Circle().fill(option.color).frame(width: 10, height: 10)
                            Text(option.label)
                                .font(.web(size: 10, weight: .bold))
                        }
                        .foregroundStyle(avatarColor == option.key ? .white : AppTheme.stone600)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(avatarColor == option.key ? AppTheme.stone950 : AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(avatarColor == option.key ? AppTheme.stone950 : AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var quickLinks: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            quickLink(title: "Garajım", subtitle: "Araçlarınızı yönetin", icon: "car.fill", action: { store.navigate(.garage) })
            quickLink(title: "Profilim", subtitle: "Üye profilini görüntüle", icon: "person.fill", action: { store.navigate(.profile) })
        }
    }

    private func quickLink(title: String, subtitle: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(AppTheme.emerald600)
                    .frame(width: 40, height: 40)
                    .background(AppTheme.emerald50)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.web(size: 13, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text(subtitle)
                        .font(.web(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var logoutButton: some View {
        Button {
            Task {
                await auth.logout(store: store)
            }
        } label: {
            Label("Oturumu Kapat", systemImage: "rectangle.portrait.and.arrow.right")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.red600)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.dangerBackground)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.dangerBorder))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func syncFields() {
        username = auth.currentUser?.username ?? ""
        email = auth.currentUser?.email ?? ""
        avatarColor = auth.currentUser?.avatarColor ?? "emerald"
    }

    private func settingsField(title: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone450)
            TextField(title, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.inputBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func settingsSecureField(title: String, text: Binding<String>, placeholder: String = "") -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone450)
            SecureField(placeholder.isEmpty ? title : placeholder, text: text)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.inputBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.web(size: 13, weight: .black))
                Text(subtitle)
                    .font(.web(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(AppTheme.emerald600)
        }
        .padding(12)
        .background(AppTheme.stone50)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private enum ProfileAvatarTheme {
    struct Option {
        let key: String
        let label: String
        let color: Color
    }

    static let options: [Option] = [
        .init(key: "emerald", label: "Ekolojik Yeşil", color: AppTheme.emerald500),
        .init(key: "indigo", label: "Lityum Mavi", color: Color(hex: 0x4F46E5)),
        .init(key: "amber", label: "Şarj Sarısı", color: Color(hex: 0xF59E0B)),
        .init(key: "purple", label: "Termal Mor", color: Color(hex: 0x9333EA)),
        .init(key: "stone", label: "Karbon Gri", color: AppTheme.stone900),
    ]

    static func color(for key: String) -> Color {
        options.first(where: { $0.key == key })?.color ?? AppTheme.emerald500
    }
}

// MARK: - Contact

struct ContactView: View {
    @Bindable var auth: AuthStore
    @State private var name = ""
    @State private var email = ""
    @State private var subject = "Genel İletişim"
    @State private var message = ""
    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @State private var submitted = false

    private let api = APIClient()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("İletişim")
                    .font(.web(size: 22, weight: .black))
                Text("Sponsorluk, veri düzeltmesi, iş birliği veya genel sorularınız için bize yazın.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone600)

                if submitted {
                    successCard
                } else {
                    formCard
                }
            }
            .padding(16)
        }
        .background(AppTheme.pageBackground)
        .onAppear {
            if name.isEmpty { name = auth.currentUser?.username ?? "" }
            if email.isEmpty { email = auth.currentUser?.email ?? "" }
        }
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            contactField(title: "Ad Soyad", text: $name)
            contactField(title: "E-posta", text: $email, keyboard: .emailAddress)
            contactField(title: "Konu", text: $subject)
            VStack(alignment: .leading, spacing: 4) {
                Text("MESAJ")
                    .font(.web(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.stone450)
                TextEditor(text: $message)
                    .frame(height: 120)
                    .padding(8)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(.web(size: 11, weight: .semibold))
                    .foregroundStyle(.red)
            }
            Button { Task { await submit() } } label: {
                Group {
                    if isSubmitting { ProgressView().tint(.white) }
                    else { Text("MESAJI GÖNDER") }
                }
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.emerald600)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting || message.trimmingCharacters(in: .whitespacesAndNewlines).count < 10)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var successCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(AppTheme.emerald600)
            Text("Mesajınız alındı!")
                .font(.web(size: 16, weight: .black))
            Text("Ekibimiz en kısa sürede size dönüş yapacaktır.")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone600)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func contactField(title: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone450)
            TextField(title, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.inputBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @MainActor
    private func submit() async {
        guard let nonce = await auth.fetchFreshNonce() else { return }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }
        do {
            _ = try await api.submitContact(
                name: name,
                email: email,
                subject: subject,
                message: message,
                nonce: nonce
            )
            submitted = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Legal pages

struct LegalPageView: View {
    let view: AppViewID
    let isDarkMode: Bool
    var onNavigate: (AppViewID) -> Void

    @State private var title = ""
    @State private var html = ""
    @State private var isLoading = true
    @State private var errorMessage: String?

    private var kind: LegalPageKind {
        switch view {
        case .about: return .about
        case .privacy: return .privacy
        case .cookies: return .cookies
        case .terms: return .terms
        default: return .about
        }
    }

    private var pageSlug: String {
        switch view {
        case .about: return "hakkimizda"
        case .privacy: return "gizlilik-politikasi"
        case .cookies: return "cerez-politikasi"
        case .terms: return "kullanim-kosullari"
        default: return ""
        }
    }

    private var fallbackTitle: String {
        switch view {
        case .about: return "Hakkımızda • Oto Menzil"
        case .privacy: return "Gizlilik Politikası"
        case .cookies: return "Çerez Politikası"
        case .terms: return "Kullanım Koşulları"
        default: return "Sayfa"
        }
    }

    private var relatedLinks: [LegalRelatedLink] {
        LegalRelatedDefaults.all.filter { $0.view != view }
    }

    var body: some View {
        Group {
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.pageBackground)
            } else if let errorMessage {
                VStack(spacing: 12) {
                    Text(errorMessage)
                        .font(.web(size: 12, weight: .semibold))
                        .foregroundStyle(.red)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppTheme.pageBackground)
            } else {
                LegalPageLayoutView(
                    kind: kind,
                    title: title.isEmpty ? fallbackTitle : title,
                    excerpt: kind.defaultExcerpt,
                    htmlContent: html,
                    isDarkMode: isDarkMode,
                    relatedLinks: relatedLinks,
                    onNavigate: onNavigate
                )
            }
        }
        .task(id: view) {
            await loadPage()
        }
    }

    @MainActor
    private func loadPage() async {
        isLoading = true
        errorMessage = nil
        html = ""
        title = fallbackTitle

        guard !pageSlug.isEmpty,
              let url = URL(string: "\(AppConfig.siteBaseURL)/wp-json/wp/v2/pages?slug=\(pageSlug)&_fields=title,content") else {
            errorMessage = "Sayfa adresi oluşturulamadı."
            isLoading = false
            return
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode ?? 0)
            }

            struct WPPage: Decodable {
                struct Rendered: Decodable { let rendered: String }
                let title: Rendered
                let content: Rendered
            }

            let pages = try JSONDecoder().decode([WPPage].self, from: data)
            guard let page = pages.first else {
                errorMessage = "Sayfa bulunamadı."
                isLoading = false
                return
            }

            title = page.title.rendered
                .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            html = page.content.rendered
            isLoading = false
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }
}
