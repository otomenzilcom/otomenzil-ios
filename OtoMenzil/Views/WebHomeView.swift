import SwiftUI

struct WebHomeView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var selectedBrand = "all"
    @State private var selectedBodyType = "all"
    @State private var selectedRange = 0
    @State private var selectedMaxPrice = 6_000_000

    private var brands: [String] {
        let fromFilter = store.filterOptions?.brands ?? []
        let fromCars = store.catalogCars.map(\.brand)
        return Array(Set(fromFilter + fromCars)).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var bodyTypes: [String] {
        let fromFilter = store.filterOptions?.bodyTypes ?? []
        let fromCars = store.catalogCars.compactMap(\.bodyType)
        return Array(Set(fromFilter + fromCars)).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var catalogTotal: Int { store.catalogCars.count }

    private var matchingCount: Int {
        store.catalogCars.filter { car in
            if selectedBrand != "all", car.brand != selectedBrand { return false }
            if selectedBodyType != "all", car.bodyType != selectedBodyType { return false }
            if selectedRange > 0, (car.rangeKm ?? 0) < selectedRange { return false }
            if appliesPriceFilter, car.trAvailable != false, (car.priceTL ?? 0) > Double(selectedMaxPrice) { return false }
            return true
        }.count
    }

    private var appliesPriceFilter: Bool {
        selectedMaxPrice > 0 && selectedMaxPrice < 6_000_000
    }

    private var hasActiveFilters: Bool {
        selectedBrand != "all"
            || selectedBodyType != "all"
            || selectedRange > 0
            || appliesPriceFilter
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                AdSlotView(slot: .homeTop, config: store.adSlotConfig(for: .homeTop))
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                GarageHomeSection(
                    store: store,
                    auth: auth,
                    onOpenGarage: { store.navigate(.garage) },
                    onLogin: { auth.openAuth(message: "Aracını garajına eklemek için giriş yapın.") }
                )

                heroSection
                searchFormSection
                brandCarouselSection
                vehicleLoanBanner
                if !store.popularDuels.isEmpty {
                    popularDuelsSection
                }
                featuredSection

                AdSlotView(slot: .homeMid, config: store.adSlotConfig(for: .homeMid))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                bodyTypeSection
                if let blogs = store.homeData?.latestBlogs, !blogs.isEmpty {
                    blogSection(blogs)
                }
            }
        }
        .background(AppTheme.pageBackground)
        .refreshable { await store.refreshHome() }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text(store.generalTagline.uppercased())
                    .font(.web(size: 10, weight: .black))
                    .tracking(1.2)
                    .foregroundStyle(AppTheme.emerald700)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.emerald50)
                    .overlay(Capsule().stroke(AppTheme.emerald100))
                    .clipShape(Capsule())

                VStack(alignment: .leading, spacing: 2) {
                    Text("Elektrikli Araç")
                        .font(.web(size: 28, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(heroTitleSuffix)
                        .font(.web(size: 28, weight: .black))
                        .foregroundStyle(AppTheme.heroGradient)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Text(store.settings?.homeHeroSubtitle ?? "")
                    .font(.web(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.stone600)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                quickLinksGrid(store.navigation.heroQuickLinks, columns: 2)
                quickLinksGrid(store.navigation.rankedGuides, columns: 2)
            }

            spotlightPanel
        }
        .padding(16)
        .background(AppTheme.heroBackground)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
    }

    private var heroTitleSuffix: String {
        let title = store.settings?.homeHeroTitle ?? "Karşılaştırma"
        if title.localizedCaseInsensitiveContains("Karşılaştırma") {
            return "Karşılaştırma"
        }
        return title
    }

    private var spotlightPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(store.homeData?.featuredCarsTitle ?? "Oto Menzil Şampiyonları", systemImage: "trophy.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.stone800)
                    .textCase(.uppercase)
                Spacer()
                Text("Editör seçkisi")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(AppTheme.stone400)
                    .textCase(.uppercase)
            }

            ForEach(store.spotlightCards) { card in
                Button { store.openCarDetail(card.car) } label: {
                    HStack(spacing: 10) {
                        AsyncImage(url: card.car.heroImageURL) { phase in
                            if case .success(let image) = phase {
                                image.resizable().scaledToFill()
                            } else {
                                AppTheme.stone100
                            }
                        }
                        .frame(width: 52, height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.label.uppercased())
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(AppTheme.stone400)
                            Text(card.car.displayTitle)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(AppTheme.stone900)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(card.badge)
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(spotlightTone(card.tone).opacity(0.12))
                                .foregroundStyle(spotlightTone(card.tone))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            Text("İncele →")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(AppTheme.stone400)
                        }
                    }
                    .padding(8)
                    .background(AppTheme.pageBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppTheme.border, lineWidth: 1)
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(spotlightTone(card.tone))
                                    .frame(width: 3)
                            }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var searchFormSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(AppTheme.emerald)
                Text("AKILLI FİLTRELEME VE ARAMA ROBOTU")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
            }
            .padding(.bottom, 4)
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.border).frame(height: 1).offset(y: 8)
            }

            VStack(spacing: 12) {
                WebFilterField(title: "Üretici Marka", selection: $selectedBrand, options: brandFilterOptions)
                WebFilterField(title: "Kasa Türü", selection: $selectedBodyType, options: bodyTypeFilterOptions)
                WebFilterField(title: "Asgari Menzil (WLTP)", selection: $selectedRange, options: rangeFilterOptions)
                WebFilterField(title: "Maksimum Bütçe", selection: $selectedMaxPrice, options: priceFilterOptions)
            }

            VStack(spacing: 12) {
                if hasActiveFilters {
                    HStack(spacing: 4) {
                        Text("Seçili filtreye uyan")
                        Text("\(matchingCount)")
                            .foregroundStyle(Color(hex: 0xDC2626))
                            .fontWeight(.black)
                        Text("model.")
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text("Marka, kasa, menzil veya bütçe seçerek katalogda aradığınız aracı daraltın.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    store.navigate(.search)
                } label: {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.emerald)
                        Text(
                            hasActiveFilters
                                ? (matchingCount > 0 ? "\(matchingCount) Modeli Listele" : "Eşleşen Araç Bulunamadı")
                                : "Araç Kataloğuna Git"
                        )
                            .font(.system(size: 12, weight: .black))
                            .textCase(.uppercase)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background((!hasActiveFilters || matchingCount > 0) ? AppTheme.stone950 : AppTheme.stone100)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .disabled(hasActiveFilters && matchingCount == 0)
            }
            .padding(.top, 8)
        }
        .padding(20)
        .background(AppTheme.cardBackground)
        .overlay(alignment: .top) {
            Rectangle().fill(AppTheme.emerald).frame(height: 3)
        }
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
    }

    private var brandCarouselSection: some View {
        VStack(spacing: 12) {
            Text("ÜRETİCİ MARKA HAVUZU HIZLI SEÇİM")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
                .tracking(1.2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(brands, id: \.self) { brand in
                        let count = store.catalogCars.filter { $0.brand == brand }.count
                        Button {
                            store.navigate(.brands)
                        } label: {
                            VStack(spacing: 6) {
                                brandLogoView(for: brand)
                                    .frame(width: 44, height: 44)
                                Text(brand)
                                    .font(.system(size: 10, weight: .black))
                                    .foregroundStyle(AppTheme.stone800)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                    .frame(width: 88)
                                Text("\(count) Model")
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundStyle(AppTheme.stone400)
                            }
                            .padding(10)
                            .frame(width: 88)
                            .background(AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 16)
        .background(AppTheme.stone50)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
    }

    private var vehicleLoanBanner: some View {
        Button {
            store.navigate(.vehicleLoan)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                Label("BDDK 2026 · Yerli EV", systemImage: "function")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0xA7F3D0))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.heroOverlayStroke)
                    .clipShape(Capsule())

                Text("Elektrikli Araç Taşıt Kredisi")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(.white)

                Text("7,5 milyon TL'ye kadar yerli üretim tam elektrikli araçlarda %70'e varan kredilendirme, 48 aya kadar vade ve nihai faturaya göre anlık taksit hesabı.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .multilineTextAlignment(.leading)

                Text("Hesapla ve Rehberi Oku →")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(AppTheme.stone950)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(AppTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [AppTheme.stone950, Color(hex: 0x064E3B), Color(hex: 0x115E59)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .overlay(RoundedRectangle(cornerRadius: 32).stroke(AppTheme.emerald100))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
    }

    private var popularDuelsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Sık Karşılaştırılanlar", systemImage: "arrow.left.arrow.right")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0x6EE7B7))
                Text("En Çok Karşılaştırılan Elektrikli Araç Modelleri")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(.white)
                Text("Menzil, fiyat ve segment verilerine göre öne çıkan elektrikli araç karşılaştırmalarını tek tıkla başlatın.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0xD6D3D1))
            }

            ForEach(store.popularDuels) { duel in
                Button {
                    store.navigate(.compare)
                } label: {
                    duelCard(duel)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [AppTheme.stone950, Color(hex: 0x1C1917), Color(hex: 0x064E3B)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Popüler Seçimler")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0xEF4444))
                    .textCase(.uppercase)
                Text("Öne Çıkan Elektrikli Araçlar")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)

            Button {
                store.navigate(.search)
            } label: {
                Text("Tüm Kataloğu İncele →")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.emerald)
            }
            .padding(.horizontal, 16)

            LazyVStack(spacing: 14) {
                ForEach(store.homeData?.featuredCars ?? []) { car in
                    CarCatalogCardView(
                        car: car,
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
                        onBrandTap: { store.openBrand(car.brand) }
                    )
                    .padding(.horizontal, 16)
                }
            }
        }
        .padding(.bottom, 20)
    }

    private var bodyTypeSection: some View {
        VStack(spacing: 12) {
            Text("Gövde Tipine Göre Elektrikli Araç Bul")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .multilineTextAlignment(.center)
            Text("Kasa tipini seçin, filtrelenmiş arşive geçin")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 108), spacing: 8)], spacing: 8) {
                ForEach(store.bodyTypeCounts) { item in
                    Button {
                        store.navigate(.search)
                    } label: {
                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(AppTheme.emerald50)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Image(systemName: bodyTypeIcon(item.type))
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(AppTheme.emerald)
                                )
                            Text(item.type)
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(AppTheme.stone900)
                                .lineLimit(1)
                            Text("\(item.count)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(AppTheme.stone400)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .disabled(item.count == 0)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 24)
    }

    private func blogSection(_ blogs: [BlogPost]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Blog & Haber")
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(AppTheme.emerald)
                .textCase(.uppercase)
            Text("Oto Menzil Blog")
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("Elektrikli araç dünyasından güncel haberler, rehberler ve analiz yazıları.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            VStack(spacing: 14) {
                ForEach(blogs.prefix(3)) { blog in
                    BlogPostCardView(blog: blog, layout: .list) {
                        store.openBlogDetail(blog)
                    }
                }
            }

            Button {
                store.navigate(.blog)
            } label: {
                Text("Tüm Yazıları Gör →")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(AppTheme.emerald)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 24)
        .overlay(alignment: .top) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
    }

    private var brandFilterOptions: [(value: String, label: String)] {
        [("all", "Tüm Markalar (Hepsi)")] + brands.map { ($0, $0) }
    }

    private var bodyTypeFilterOptions: [(value: String, label: String)] {
        [("all", "Tüm Kasalar (Hepsi)")] + bodyTypes.map { ($0, $0) }
    }

    private var rangeFilterOptions: [(value: Int, label: String)] {
        [
            (0, "Fark Etmez (Tümü)"),
            (400, "400 km ve üzeri"),
            (500, "500 km ve üzeri"),
            (600, "600 km ve üzeri"),
        ]
    }

    private var priceFilterOptions: [(value: Int, label: String)] {
        [
            (6_000_000, "Sınırsız bütçe"),
            (1_500_000, "1.500.000 TL'ye kadar"),
            (2_500_000, "2.500.000 TL'ye kadar"),
            (4_000_000, "4.000.000 TL'ye kadar"),
        ]
    }

    private func quickLinksGrid(_ items: [NavItem], columns: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
            ForEach(items, id: \.self) { item in
                if let view = AppViewID(rawValue: item.id) {
                    Button {
                        store.navigate(view)
                    } label: {
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(AppTheme.emerald50)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Image(systemName: NavIconHelper.systemName(for: item.icon))
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(AppTheme.emerald)
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.label.uppercased())
                                    .font(.system(size: 8, weight: .black))
                                    .foregroundStyle(AppTheme.emerald)
                                Text(item.title ?? item.label)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(AppTheme.stone900)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func brandLogoView(for brand: String) -> some View {
        if let urlString = store.brandLogos[brand], let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFit()
                } else {
                    brandInitials(brand)
                }
            }
        } else {
            brandInitials(brand)
        }
    }

    private func brandInitials(_ brand: String) -> some View {
        Text(String(brand.prefix(2)).uppercased())
            .font(.system(size: 14, weight: .black))
            .foregroundStyle(AppTheme.stone600)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.stone100)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func duelCard(_ duel: CompareDuel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(duel.matchReason.uppercased())
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(Color(hex: 0x6EE7B7))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppTheme.emerald50.opacity(0.5))
                    .clipShape(Capsule())
                Spacer()
                Text("Karşılaştır →")
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.stone400)
            }

            HStack(spacing: 8) {
                duelImage(for: duel.car1.id, brand: duel.car1.brand)
                Text("VS")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0xF87171))
                    .frame(width: 36, height: 36)
                    .background(AppTheme.stone950)
                    .overlay(Circle().stroke(Color.red.opacity(0.7)))
                    .clipShape(Circle())
                duelImage(for: duel.car2.id, brand: duel.car2.brand)
            }

            Text(duel.title)
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(.white)

            HStack(spacing: 8) {
                duelStat("Menzil", value: "\(duel.car1.rangeKm ?? 0) km")
                duelStat("Menzil", value: "\(duel.car2.rangeKm ?? 0) km")
            }
        }
        .padding(14)
        .background(AppTheme.heroOverlayFill)
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.heroOverlayStroke))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func duelImage(for id: String, brand: String) -> some View {
        let car = store.catalogCars.first(where: { $0.id == id })
        return Group {
            if let url = car?.heroImageURL {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        AppTheme.stone800
                    }
                }
            } else {
                Text(brand.prefix(3).uppercased())
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone400)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.stone800.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func duelStat(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(AppTheme.stone400)
            Text(value)
                .font(.system(size: 11, weight: .black))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.black.opacity(0.2))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.heroOverlayFill))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func bodyTypeIcon(_ type: String) -> String {
        switch type {
        case "SUV": return "car.fill"
        case "Sedan": return "car.side.fill"
        case "Hatchback": return "shippingbox.fill"
        case "Crossover": return "square.stack.3d.up.fill"
        case "Tır": return "truck.box.fill"
        default: return "car.fill"
        }
    }

    private func spotlightTone(_ tone: String) -> Color {
        switch tone {
        case "stone": return AppTheme.stone550
        case "rose": return Color(hex: 0xF43F5E)
        case "blue": return Color(hex: 0x3B82F6)
        case "amber": return Color(hex: 0xF59E0B)
        default: return AppTheme.emerald
        }
    }
}