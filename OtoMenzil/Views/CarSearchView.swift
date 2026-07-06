import SwiftUI

struct CarSearchView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var searchQuery = ""
    @State private var debouncedSearchQuery = ""
    @State private var selectedBrand = "all"
    @State private var selectedBodyType = "all"
    @State private var minPrice = CarSearchFilters.defaultPriceFloor
    @State private var maxPrice = CarSearchFilters.defaultPriceCeiling
    @State private var minRange = 0
    @State private var minBattery: Double = 0
    @State private var selectedDrive = "all"
    @State private var sortBy: CarSortOption = .newest
    @State private var layout: CarCatalogLayout = .grid
    @State private var currentPage = 1

    private var brands: [String] {
        Array(Set(store.catalogCars.map(\.brand))).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var bodyTypes: [String] {
        Array(Set(store.catalogCars.compactMap(\.bodyType))).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var filteredCars: [CarSummary] {
        CarSearchFilters.filter(
            cars: store.catalogCars,
            brand: selectedBrand,
            bodyType: selectedBodyType,
            query: debouncedSearchQuery,
            minPrice: minPrice,
            maxPrice: maxPrice,
            minRange: minRange,
            minBattery: minBattery,
            drive: selectedDrive
        )
    }

    private var sortedCars: [CarSummary] {
        CarSearchFilters.sort(filteredCars, by: sortBy)
    }

    private var totalPages: Int {
        max(1, Int(ceil(Double(sortedCars.count) / Double(CarSearchFilters.pageSize))))
    }

    private var paginatedCars: [CarSummary] {
        let safePage = min(max(currentPage, 1), totalPages)
        let start = (safePage - 1) * CarSearchFilters.pageSize
        let end = min(start + CarSearchFilters.pageSize, sortedCars.count)
        guard start < end else { return [] }
        return Array(sortedCars[start ..< end])
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                AdSlotView(slot: .searchTop, config: store.adSlotConfig(for: .searchTop))

                headerSection
                searchBar
                mobileFilterBar
                rankedGuidesSection
                resultsToolbar
                resultsSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
        .onChange(of: searchQuery) { _, query in
            Task {
                try? await Task.sleep(for: .milliseconds(250))
                guard searchQuery == query else { return }
                debouncedSearchQuery = query
            }
        }
        .overlay {
            if store.mobileFiltersOpen {
                mobileFilterDrawer
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            if !store.pendingSearchQuery.isEmpty {
                searchQuery = store.pendingSearchQuery
                store.pendingSearchQuery = ""
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ELEKTRİKLİ ARABA KARŞILAŞTIRMA KATALOĞU")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(AppTheme.emerald)
                .textCase(.uppercase)
            Text(store.settings?.carArchiveTitle ?? "Elektrikli Araçlar")
                .font(.system(size: 28, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text(store.settings?.carArchiveSubtitle ?? "Filtreleyin, karşılaştırın ve teknik detayları inceleyin.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1).offset(y: 12)
        }
        .padding(.bottom, 12)
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.stone400)
            TextField("Kelimeye göre hızlı filtreleyin... (örn: Togg, Tesla, Sedan)", text: $searchQuery)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.stone900)
                .textInputAutocapitalization(.never)
            if !searchQuery.isEmpty {
                Button { searchQuery = "" } label: {
                    Image(systemName: "xmark")
                        .foregroundStyle(AppTheme.stone400)
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .onChange(of: searchQuery) { _, _ in currentPage = 1 }
    }

    private var mobileFilterBar: some View {
        HStack(spacing: 8) {
            Button { store.mobileFiltersOpen = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .foregroundStyle(AppTheme.emerald)
                    Text("FİLTRELERİ GÖSTER")
                        .font(.system(size: 12, weight: .black))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(AppTheme.stone950)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Button(action: resetFilters) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.stone650)
                    .frame(width: 52, height: 52)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            }
            .buttonStyle(.plain)
        }
    }

    private var rankedGuidesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SIRALAMA REHBERLERİ")
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(AppTheme.emerald)
            Text("Elektrikli Araç Karşılaştırma Listeleri")
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("En iyi modeller, menzil liderleri ve en verimli araçlar — katalogdan bağımsız güncel sıralama sayfaları.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            HStack(spacing: 8) {
                rankedChip("En İyi", view: .bestCars)
                rankedChip("Menzil", view: .longestRange)
                rankedChip("Verim", view: .lowestConsumption)
                rankedChip("Bagaj", view: .trunk)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var resultsToolbar: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(resultSummary)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(AppTheme.stone550)

            HStack(spacing: 8) {
                layoutToggle(.grid, icon: "square.grid.2x2")
                layoutToggle(.list, icon: "list.bullet")

                Spacer()

                Menu {
                    ForEach(CarSortOption.allCases, id: \.self) { option in
                        Button(option.label) { sortBy = option }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.arrow.down")
                            .foregroundStyle(AppTheme.emerald)
                        Text(sortBy.label)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppTheme.stone850)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(AppTheme.inputBackground)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .tint(AppTheme.stone850)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    @ViewBuilder
    private var resultsSection: some View {
        if sortedCars.isEmpty {
            emptyState
        } else if layout == .grid {
            LazyVStack(spacing: 16) {
                ForEach(paginatedCars) { car in
                    carLink(car)
                }
                pagination
            }
        } else {
            LazyVStack(spacing: 14) {
                ForEach(paginatedCars) { car in
                    carLink(car, list: true)
                }
                pagination
            }
        }
    }

    private func carLink(_ car: CarSummary, list: Bool = false) -> some View {
        CarCatalogCardView(
            car: car,
            layout: list ? .list : .grid,
            brandLogos: store.brandLogos,
            isComparing: store.isComparing(car.id),
            isFavorite: auth.isFavorite(car.id),
            isInGarage: auth.isInGarage(car.id),
            isLoggedIn: auth.isLoggedIn,
            garageBusy: false,
            onDetail: { store.openCarDetail(car) },
            onCompare: { store.toggleCompare(car) },
            onToggleFavorite: { Task { await auth.toggleFavorite(car.id) } },
            onToggleGarage: { Task { await auth.toggleGarageCar(car.id, store: store) } },
            onBrandTap: { store.navigate(.brands) }
        )
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(Color(hex: 0xF43F5E))
            Text("Aradığınız Araç Bulunamadı")
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(AppTheme.stone850)
                .textCase(.uppercase)
            Text("Belirttiğiniz filtre kurallarına uyan model bulunamadı. Filtrelerinizi gevşeterek yeniden deneyin.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .multilineTextAlignment(.center)
            Button(action: resetFilters) {
                Text("ARAMAYI SIFIRLA")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(AppTheme.stone950)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var pagination: some View {
        Group {
            if totalPages > 1 {
                HStack {
                    Button { currentPage = max(1, currentPage - 1) } label: {
                        Label("Önceki", systemImage: "chevron.left")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .disabled(currentPage <= 1)

                    Spacer()
                    Text("Sayfa \(min(currentPage, totalPages)) / \(totalPages)")
                        .font(.system(size: 12, weight: .black))
                    Spacer()

                    Button { currentPage = min(totalPages, currentPage + 1) } label: {
                        Label("Sonraki", systemImage: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .labelStyle(.titleAndIcon)
                    }
                    .disabled(currentPage >= totalPages)
                }
                .padding(16)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var mobileFilterDrawer: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture { store.mobileFiltersOpen = false }

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Label("Arama Filtreleri", systemImage: "slider.horizontal.3")
                            .font(.system(size: 12, weight: .black))
                        Spacer()
                        Button("✕ Kapat") { store.mobileFiltersOpen = false }
                            .font(.system(size: 11, weight: .black))
                    }
                    .padding(.bottom, 8)
                    .overlay(alignment: .bottom) { Rectangle().fill(AppTheme.border).frame(height: 1) }

                    WebFilterField(title: "Üretici Marka", selection: $selectedBrand, options: brandOptions)
                    WebFilterField(title: "Gövde Tipi", selection: $selectedBodyType, options: bodyTypeOptions)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("ASGARİ MENZİL (WLTP)")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(AppTheme.stone450)
                            Spacer()
                            Text("\(minRange) km +")
                                .font(.system(size: 12, weight: .black))
                                .foregroundStyle(AppTheme.emerald)
                        }
                        Slider(value: Binding(
                            get: { Double(minRange) },
                            set: { minRange = Int($0) }
                        ), in: 0 ... 600, step: 25)
                        .tint(AppTheme.emerald)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("MİNİMUM BATARYA")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(AppTheme.stone450)
                            Spacer()
                            Text("\(Int(minBattery)) kWh")
                                .font(.system(size: 12, weight: .black))
                        }
                        Slider(value: $minBattery, in: 0 ... 100, step: 5)
                            .tint(AppTheme.emerald)
                    }

                    WebFilterField(title: "Maksimum Bütçe", selection: $maxPrice, options: maxPriceOptions)

                    Button {
                        store.mobileFiltersOpen = false
                        currentPage = 1
                    } label: {
                        Text(hasActiveFilters ? "\(filteredCars.count) MODELİ GÖSTER" : "KATALOĞU GÖSTER")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(AppTheme.stone950)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .frame(width: 310)
            .background(AppTheme.cardBackground)
        }
    }

    private var brandOptions: [(value: String, label: String)] {
        [("all", "Tüm Markalar (Hepsi)")] + brands.map { ($0, $0) }
    }

    private var bodyTypeOptions: [(value: String, label: String)] {
        [("all", "Tüm Kasalar (Hepsi)")] + bodyTypes.map { ($0, $0) }
    }

    private var maxPriceOptions: [(value: Int, label: String)] {
        [
            (6_000_000, "Sınırsız bütçe"),
            (1_500_000, "1.500.000 TL'ye kadar"),
            (2_500_000, "2.500.000 TL'ye kadar"),
            (4_000_000, "4.000.000 TL'ye kadar"),
        ]
    }

    private var hasActiveFilters: Bool {
        selectedBrand != "all"
            || selectedBodyType != "all"
            || !debouncedSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || minRange > 0
            || minBattery > 0
            || selectedDrive != "all"
            || minPrice > CarSearchFilters.defaultPriceFloor
            || maxPrice < CarSearchFilters.defaultPriceCeiling
    }

    private var resultSummary: String {
        if hasActiveFilters {
            return "\(filteredCars.count) araç listeleniyor"
        }
        return "Elektrikli araç kataloğu"
    }

    private func layoutToggle(_ value: CarCatalogLayout, icon: String) -> some View {
        Button {
            layout = value
        } label: {
            Label(value == .grid ? "Grid" : "Liste", systemImage: icon)
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(layout == value ? .white : AppTheme.stone500)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(layout == value ? AppTheme.stone950 : AppTheme.stone50)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func rankedChip(_ title: String, view: AppViewID) -> some View {
        Button { store.navigate(view) } label: {
            Text(title)
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone800)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
        }
        .buttonStyle(.plain)
    }

    private func resetFilters() {
        selectedBrand = "all"
        selectedBodyType = "all"
        searchQuery = ""
        minPrice = CarSearchFilters.defaultPriceFloor
        maxPrice = CarSearchFilters.defaultPriceCeiling
        minRange = 0
        minBattery = 0
        selectedDrive = "all"
        sortBy = .newest
        currentPage = 1
    }
}
