import SwiftUI

private enum StationBrowseMode: String, CaseIterable, Identifiable {
    case city = "İl / İlçe"
    case nearby = "Konumum"

    var id: String { rawValue }
}

struct StationsView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var browseMode: StationBrowseMode = .city
    @State private var locationService = UserLocationService()
    @State private var selectedCity = ""
    @State private var selectedDistrict = "Tümü"
    @State private var powerFilter = "all"
    @State private var operatorFilter = "all"
    @State private var search = ""
    @State private var selectedStation: EPDKStation?
    @State private var page = 1
    @State private var vehicleId = StationCalculator.vehicles[0].id
    @State private var startPercent = 20.0
    @State private var targetPercent = 80.0
    @State private var chargeMode = "dc"
    @State private var stationsRevision = 0
    @State private var isLoadingStations = true
    @State private var stationsLoadError: String?
    @State private var locationToastMessage: String?
    @State private var locationToastIsError = false

    private let pageSize = 8

    private var cityStations: [EPDKStation] {
        EpdkStationsData.stations(for: selectedCity)
    }

    private var districts: [String] {
        EpdkStationsData.districts(for: selectedCity)
    }

    private var baseStations: [EPDKStation] {
        switch browseMode {
        case .city:
            return cityStations
        case .nearby:
            guard let coordinate = locationService.coordinate else { return [] }
            return EpdkStationsData.stationsNear(
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                limit: 120
            )
        }
    }

    private var filtered: [EPDKStation] {
        baseStations.filter { station in
            let q = search.lowercased()
            let searchOK = q.isEmpty || station.stationName.lowercased().contains(q) || station.address.lowercased().contains(q)
            let districtOK = browseMode == .nearby || selectedDistrict == "Tümü" || EpdkStationsData.stationMatchesDistrict(station, city: selectedCity, district: selectedDistrict)
            let opOK = operatorFilter == "all" || station.operatorKey == operatorFilter
            let powerOK: Bool = {
                switch powerFilter {
                case "ac": return station.hasAc && !station.hasDc
                case "dc": return station.hasDc && !station.hasHpc
                case "hpc": return station.hasHpc
                default: return true
                }
            }()
            return searchOK && districtOK && opOK && powerOK
        }
    }

    private var paged: [EPDKStation] {
        let start = (page - 1) * pageSize
        guard start < filtered.count else { return [] }
        return Array(filtered[start ..< min(start + pageSize, filtered.count)])
    }

    private var vehicleOptions: [StationVehicleOption] {
        var options = StationCalculator.vehicles
        if let car = auth.primaryGarageCar(from: store) {
            let garageOption = StationVehicleOption(
                id: car.id,
                label: car.displayTitle,
                batteryKwh: car.batteryKwh ?? 65,
                dcMaxKw: Double(GarageChargeCalculator.estimateDcMaxKw(for: car))
            )
            if !options.contains(where: { $0.id == car.id }) {
                options.insert(garageOption, at: 0)
            }
        }
        return options
    }

    private var selectedVehicle: StationVehicleOption {
        vehicleOptions.first(where: { $0.id == vehicleId }) ?? vehicleOptions[0]
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    hero
                    statsRow
                    locationSelector
                    filters
                    stationList
                    if let selectedStation {
                        stationDetail(selectedStation)
                            .id("station-detail")
                    }
                    calculator
                }
                .padding(16)
                .padding(.bottom, 24)
            }
            .background(AppTheme.pageBackground)
            .onAppear {
                applyDefaultVehicle()
                locationService.request()
                Task { await reloadStations() }
            }
            .onChange(of: locationService.coordinate?.latitude) { _, _ in
                resolveGeoSelection()
            }
            .onChange(of: browseMode) { _, mode in
                page = 1
                selectedStation = nil
                if mode == .nearby {
                    locationService.request()
                }
            }
            .onChange(of: auth.primaryGarageCarId) { _, _ in applyDefaultVehicle() }
            .onChange(of: selectedCity) { _, _ in
                selectedDistrict = "Tümü"
                page = 1
                selectedStation = nil
            }
            .onChange(of: selectedStation?.id) { _, newValue in
                guard newValue != nil else { return }
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo("station-detail", anchor: .top)
                }
            }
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

    private var locationSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("İSTASYON ARAMA")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone450)
                .tracking(1)

            Picker("Arama modu", selection: $browseMode) {
                ForEach(StationBrowseMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if browseMode == .city {
                if locationService.outsideTurkey {
                    Label("Konumunuz Türkiye dışında görünüyor. Oto Menzil yalnızca Türkiye sınırları içindeki EPDK istasyonlarını listeler.", systemImage: "exclamationmark.triangle.fill")
                        .font(.web(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.amber800)
                } else if locationService.coordinate != nil {
                    Label("Konumunuza göre \(selectedCity.isEmpty ? "il" : selectedCity) seçildi.", systemImage: "location.fill")
                        .font(.web(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.emerald700)
                }

                HStack(spacing: 10) {
                    Menu {
                        ForEach(EpdkStationsData.cities, id: \.self) { city in
                            Button(city) { selectedCity = city }
                        }
                    } label: {
                        selectorLabel("🇹🇷 \(selectedCity.isEmpty ? "İl seçin" : selectedCity)", trailing: "▼")
                    }

                    Menu {
                        Button("📍 Tüm İlçeler") { selectedDistrict = "Tümü" }
                        ForEach(districts, id: \.self) { district in
                            Button(district) { selectedDistrict = district }
                        }
                    } label: {
                        selectorLabel(selectedDistrict == "Tümü" ? "📍 Tüm İlçeler" : selectedDistrict, trailing: "▼")
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    if locationService.outsideTurkey {
                        Label("Konumunuz Türkiye dışında görünüyor.", systemImage: "exclamationmark.triangle.fill")
                            .font(.web(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.amber800)
                    } else if locationService.coordinate != nil {
                        Label("Konumunuza göre en yakın istasyonlar listeleniyor", systemImage: "location.fill")
                            .font(.web(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.emerald700)
                    } else if locationService.authorizationDenied {
                        Label("Konum izni kapalı. Ayarlar → Oto Menzil → Konum iznini açın.", systemImage: "location.slash")
                            .font(.web(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.amber800)
                    } else {
                        Label("Konum alınıyor…", systemImage: "location")
                            .font(.web(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.stone500)
                    }

                    Button {
                        handleGeoUpdate()
                    } label: {
                        Text("Konumu güncelle")
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.emerald700)
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            HStack(spacing: 8) {
                Circle().fill(AppTheme.emerald500).frame(width: 8, height: 8)
                Text(browseMode == .nearby ? "Konuma göre sıralı" : (selectedDistrict == "Tümü" ? "Şehir genelinde" : "\(selectedDistrict) ilçesinde"))
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.stone600)
                Text("\(filtered.count) istasyon")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            Text("Veriler EPDK Şarj@TR kaynağından alınır. Canlı müsaitlik için EPDK veya operatör uygulamasına bakın.")
                .font(.web(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func selectorLabel(_ title: String, trailing: String) -> some View {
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

    private var hero: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                .fill(LinearGradient(colors: [AppTheme.emerald700, Color(hex: 0x0F766E), AppTheme.stone950], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 160)
            VStack(alignment: .leading, spacing: 8) {
                Text("EPDK LİSANSLI · \(isLoadingStations ? "…" : "\(EpdkStationsData.cities.count)") İL")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(.white.opacity(0.9))
                Text("Şarj İstasyonları Haritası")
                    .font(.web(size: 22, weight: .black))
                    .foregroundStyle(.white)
                Text(store.settings?.stationsSyncMessage ?? "Lisanslı soket sayısı ve güç bilgisi EPDK kayıtlarından gelir.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(20)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            statChip("\(EpdkStationsData.allStations().count)", label: "EPDK")
            statChip("\(filtered.count)", label: "Filtreli")
            statChip("\(EpdkStationsData.operators.count)", label: "Operatör")
        }
    }

    private func statChip(_ value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.web(size: 18, weight: .black))
            Text(label.uppercased()).font(.web(size: 9, weight: .bold)).foregroundStyle(AppTheme.stone500)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GELİŞMİŞ İSTASYON FİLTRELERİ")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone500)

            HStack(spacing: 10) {
                filterMenu(title: "GÜÇ SOKET TİPİ", selection: $powerFilter, options: [
                    ("all", "Tümü (AC & DC & HPC)"),
                    ("ac", "AC (22kW)"),
                    ("dc", "DC (60-120kW)"),
                    ("hpc", "HPC (150kW+)"),
                ])
                filterMenu(title: "OPERATÖR", selection: $operatorFilter, options:
                    [("all", "Tümü")] + EpdkStationsData.operators.map { ($0.id, $0.name.components(separatedBy: " ").first ?? $0.name) }
                )
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(AppTheme.stone400)
                TextField("İlçe, cadde, otel/AVM veya istasyon ara…", text: $search)
                    .font(.web(size: 12, weight: .bold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func filterMenu(title: String, selection: Binding<String>, options: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Menu {
                ForEach(options, id: \.0) { value, label in
                    Button(label) { selection.wrappedValue = value }
                }
            } label: {
                Text(options.first(where: { $0.0 == selection.wrappedValue })?.1 ?? "Tümü")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(AppTheme.stone800)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(AppTheme.stone50)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var stationList: some View {
        VStack(spacing: 10) {
            ForEach(paged) { station in
                Button {
                    selectedStation = station
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(station.operatorName)
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(AppTheme.emerald600)
                            Text(station.stationName)
                                .font(.web(size: 14, weight: .black))
                                .foregroundStyle(AppTheme.stone900)
                                .multilineTextAlignment(.leading)
                            Text("\(station.district), \(station.city)")
                                .font(.web(size: 11, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                            if browseMode == .nearby, let coordinate = locationService.coordinate {
                                Text(EpdkStationsData.formattedDistance(
                                    from: coordinate.latitude,
                                    longitude: coordinate.longitude,
                                    to: station
                                ))
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(AppTheme.emerald700)
                            }
                            HStack(spacing: 6) {
                                badge(EpdkStationsData.formatStationPowerLabel(for: station))
                                badge("\(EpdkStationsData.licensedSocketCount(for: station)) lisanslı soket")
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(AppTheme.stone400)
                    }
                    .padding(14)
                    .background(selectedStation?.id == station.id ? AppTheme.emerald50 : AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(selectedStation?.id == station.id ? AppTheme.emerald250 : AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }

            HStack {
                Button { page = max(1, page - 1) } label: { Image(systemName: "chevron.left") }
                    .disabled(page <= 1)
                Spacer()
                Text("Sayfa \(page)")
                    .font(.web(size: 11, weight: .bold))
                Spacer()
                Button { page += 1 } label: { Image(systemName: "chevron.right") }
                    .disabled(page * pageSize >= filtered.count)
            }
            .padding(.top, 4)
        }
    }

    private func stationDetail(_ station: EPDKStation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("İSTASYON DETAYI")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            Text(station.stationName)
                .font(.web(size: 18, weight: .black))
            Text(station.address)
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone600)
            Text("EPDK Kayıt: \(station.epdkId)")
                .font(.web(size: 10, weight: .semibold))
                .foregroundStyle(AppTheme.stone500)

            ForEach(station.sockets) { socket in
                HStack {
                    Text("\(socket.type) · \(socket.powerKw) kW")
                        .font(.web(size: 12, weight: .bold))
                    Spacer()
                    Text("\(socket.count) adet (lisanslı)")
                        .font(.web(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.emerald700)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Yol Tarifi Al")
                    .font(.web(size: 14, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Text("Harita uygulamanızda doğru adresle navigasyonu açın.")
                    .font(.web(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)

                VStack(spacing: 8) {
                    if let url = EpdkStationsData.googleMapsURL(for: station) {
                        mapLinkButton(title: "Google Maps", badge: "G", tint: Color(hex: 0x4285F4), url: url)
                    }
                    if let url = EpdkStationsData.yandexMapsURL(for: station) {
                        mapLinkButton(title: "Yandex Navigasyon", badge: "Y", tint: Color(hex: 0xFC3F1D), url: url)
                    }
                    if let url = EpdkStationsData.mapsURL(for: station) {
                        mapLinkButton(title: "Apple Haritalar", badge: "", tint: AppTheme.stone800, url: url)
                    }
                }
            }
            .padding(14)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))

        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.emerald100))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var calculator: some View {
        let powerKw: Double = {
            switch chargeMode {
            case "ac": return 22
            case "hpc":
                return Double(selectedStation.map { EpdkStationsData.effectiveMaxPowerKw(for: $0) } ?? 180)
            default:
                let stationKw = selectedStation.map { EpdkStationsData.effectiveMaxPowerKw(for: $0) } ?? 120
                return Double(min(stationKw, Int(selectedVehicle.dcMaxKw)))
            }
        }()
        let minutes = StationCalculator.chargeDurationMinutes(
            batteryKwh: selectedVehicle.batteryKwh,
            startPercent: startPercent,
            targetPercent: targetPercent,
            powerKw: powerKw
        )
        let kwh = selectedVehicle.batteryKwh * max(0, targetPercent - startPercent) / 100

        return VStack(alignment: .leading, spacing: 12) {
            Text("ŞARJ SÜRESİ TAHMİNİ")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.emerald600)
            Picker("Mod", selection: $chargeMode) {
                Text("AC").tag("ac")
                Text("DC").tag("dc")
                Text("HPC").tag("hpc")
            }
            .pickerStyle(.segmented)

            vehiclePicker
            sliderRow("Başlangıç", value: $startPercent, max: 95)
            sliderRow("Hedef", value: $targetPercent, max: 100)
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "%.1f kWh", kwh))
                    .font(.web(size: 20, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
                Text("Tahmini süre: \(Int(minutes)) dk · Güncel tarife için EPDK/operatör uygulaması")
                    .font(.web(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var vehiclePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ARAÇ SEÇİN")
                .font(.web(size: 9, weight: .heavy))
                .foregroundStyle(AppTheme.stone400)
            Menu {
                ForEach(vehicleOptions) { vehicle in
                    Button(vehicle.label) { vehicleId = vehicle.id }
                }
            } label: {
                HStack {
                    Text(selectedVehicle.label)
                        .font(.web(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.web(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone500)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, max: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title.uppercased()).font(.web(size: 9, weight: .heavy)).foregroundStyle(AppTheme.stone400)
                Spacer()
                Text("%\(Int(value.wrappedValue))").font(.web(size: 11, weight: .black))
            }
            Slider(value: value, in: 0 ... max, step: 5).tint(AppTheme.emerald600)
        }
    }

    private func mapLinkButton(title: String, badge: String, tint: Color, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 10) {
                Text(badge)
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(tint.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Text(title)
                    .font(.web(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.stone850)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.stone400)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func applyDefaultVehicle() {
        guard auth.isLoggedIn, let car = auth.primaryGarageCar(from: store) else { return }
        if vehicleOptions.contains(where: { $0.id == car.id }) {
            vehicleId = car.id
        }
    }

    @MainActor
    private func reloadStations() async {
        isLoadingStations = true
        stationsLoadError = nil
        await EpdkStationsData.refreshFromServerIfNeeded()
        stationsRevision += 1
        isLoadingStations = false
        resolveGeoSelection()
    }

    private func resolveGeoSelection() {
        guard let coordinate = locationService.coordinate, !locationService.outsideTurkey else { return }
        Task {
            let resolved = await EpdkStationsData.resolveCityDistrictFromGeoAsync(
                stations: EpdkStationsData.allStations(),
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )
            guard let resolved else { return }
            await MainActor.run {
                selectedCity = resolved.city
                selectedDistrict = EpdkStationsData.pickDistrictSelection(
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
                            selectedCity = resolved.city
                            selectedDistrict = EpdkStationsData.pickDistrictSelection(
                                city: resolved.city,
                                district: resolved.district,
                                stations: EpdkStationsData.allStations()
                            )
                            let district = selectedDistrict == "Tümü" ? "" : " / \(selectedDistrict)"
                            locationToastIsError = false
                            locationToastMessage = "Konum güncellendi: \(resolved.city)\(district)"
                        } else {
                            resolveGeoSelection()
                            locationToastIsError = false
                            locationToastMessage = "Konum güncellendi."
                        }
                    }
                }
            case .denied:
                locationToastIsError = true
                locationToastMessage = "Konum izni reddedildi. Ayarlar → Oto Menzil → Konum iznini açın."
            case .timeout:
                locationToastIsError = true
                locationToastMessage = "Konum isteği zaman aşımına uğradı. Tekrar deneyin."
            case .outsideTurkey:
                locationToastIsError = true
                locationToastMessage = "Konumunuz Türkiye dışında görünüyor. Simülatörde Features → Location ile Türkiye koordinatı seçin."
            case .unavailable(let message):
                locationToastIsError = true
                locationToastMessage = message.isEmpty ? "Konum alınamadı." : message
            }
        }
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.web(size: 9, weight: .bold))
            .foregroundStyle(AppTheme.stone700)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(AppTheme.stone50)
            .clipShape(Capsule())
    }
}

private struct FlowLayoutTags: View {
    let items: [String]
    var body: some View {
        WrapHStack(items: items) { item in
            Text(item)
                .font(.web(size: 10, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(AppTheme.emerald50)
                .clipShape(Capsule())
        }
    }
}

private struct WrapHStack<Item: Hashable, Content: View>: View {
    let items: [Item]
    let content: (Item) -> Content
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 6)], spacing: 6) {
            ForEach(items, id: \.self) { item in content(item) }
        }
    }
}
