import SwiftUI

struct CarDetailView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore
    let slug: String

    @State private var car: CarDetail?
    @State private var errorMessage: String?
    @State private var activeImageIndex = 0
    @State private var selectedColorIndex = 0
    @State private var expandedSpecGroups: Set<String> = ["Menzil Tahminleri (İklimsel & Parkur)", "Performans Verileri"]
    @State private var galleryExpanded = false
    @State private var showShareSheet = false
    @State private var showReportSheet = false
    @State private var showPDFSheet = false
    @State private var toastMessage: String?

    private let api = APIClient()

    var body: some View {
        let _ = preferences.useDarkMode
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ShellBackBar(title: "Geri") { store.closeOverlay() }

                if let errorMessage, car == nil {
                    ErrorStateView(message: errorMessage) { Task { await load() } }
                        .padding(.horizontal, 16)
                } else if let car {
                    headerCard(car)

                    AdSlotView(slot: .detailTop, config: store.adSlotConfig(for: .detailTop))
                        .padding(.horizontal, 16)

                    gallerySection(car)

                    CarDetailPricePanel(
                        car: car,
                        brandPriceListURL: store.brandPriceListUrls[car.brand].flatMap { URL(string: $0) },
                        isComparing: store.isComparing(car.id),
                        isInGarage: auth.isInGarage(car.id),
                        onCompare: {
                            let summary = store.carSummary(for: car.id) ?? CarSummary(detail: car)
                            store.toggleCompare(summary)
                        },
                        onOpenCompare: { store.navigate(.compare) },
                        onToggleGarage: { Task { await auth.toggleGarageCar(car.id, store: store) } },
                        onDownloadPDF: { showPDFSheet = true }
                    )
                    .padding(.horizontal, 16)

                    CarDetailMetricsGrid(car: car)
                        .padding(.horizontal, 16)

                    CarRatingVoteBar(
                        carId: car.id,
                        average: car.rating ?? 0,
                        count: car.ratingVoteCount ?? 0,
                        nonceProvider: { await auth.currentNonce() }
                    )
                    .padding(.horizontal, 16)

                    CarSummaryCardView(description: car.description)
                        .padding(.horizontal, 16)

                    EngineeringLabSection(car: car)
                        .padding(.horizontal, 16)

                    CarSpecDeckView(
                        rangeKm: car.rangeKm,
                        batteryKwh: car.batteryKwh,
                        powerHp: car.powerHp,
                        accelerationSec: car.accelerationSec
                    )
                    .padding(.horizontal, 16)

                    ChargingSimulatorSection(car: car)
                        .padding(.horizontal, 16)

                    techSpecsSection(car)

                    if let colors = car.colors, !colors.isEmpty {
                        colorsCard(colors)
                    }

                    CarReviewsSection(
                        carId: car.id,
                        auth: auth,
                        nonceProvider: { await auth.currentNonce() }
                    )
                    .padding(.horizontal, 16)

                    similarCarsSection(car)
                    relatedBlogsSection(car)
                    disclaimerCard
                }
            }
            .padding(.bottom, 24)
        }
        .background(AppTheme.detailBackground)
        .fullScreenCover(isPresented: $galleryExpanded) {
            if let car {
                galleryFullscreen(car)
            }
        }
        .onChange(of: galleryExpanded) { _, open in
            store.galleryExpanded = open
        }
        .onDisappear {
            store.galleryExpanded = false
        }
        .sheet(isPresented: $showPDFSheet) {
            if let car, let url = URL(string: "\(AppConfig.siteBaseURL)/arac/\(car.id)/") {
                ShareSheet(items: ["\(car.displayTitle) — Oto Menzil Kataloğu", url])
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let car, let url = URL(string: "\(AppConfig.siteBaseURL)/arac/\(car.id)/") {
                ShareSheet(items: ["\(car.displayTitle) — Oto Menzil", url])
            }
        }
        .sheet(isPresented: $showReportSheet) {
            if let car {
                ReportErrorSheet(car: car, auth: auth) {
                    toastMessage = "Bildiriminiz gönderildi — teşekkürler!"
                    Task {
                        try? await Task.sleep(for: .seconds(3))
                        await MainActor.run { toastMessage = nil }
                    }
                }
            }
        }
        .overlay(alignment: .top) {
            if let toastMessage {
                ToastBannerView(message: toastMessage)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(20)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: toastMessage)
        .onChange(of: slug) { _, newSlug in
            if car?.id != newSlug {
                car = store.cachedCarDetail(for: newSlug)
                activeImageIndex = 0
                selectedColorIndex = 0
                galleryExpanded = false
            }
        }
        .task(id: slug) { await load() }
        .task(id: slug) {
            if let nonce = await auth.currentNonce() {
                await api.trackCarView(carId: slug, nonce: nonce)
            }
        }
    }

    @ViewBuilder
    private func headerCard(_ car: CarDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Button { store.openBrand(car.brand) } label: {
                    BrandLogoView(brand: car.brand, logoURL: store.brandLogos[car.brand], size: 44)
                }
                .buttonStyle(.plain)

                Button { store.openBrand(car.brand) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(car.brand.uppercased())
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.emerald)
                            .tracking(0.8)
                        Text(car.displayTitle)
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                        Text("\(car.year.map(String.init) ?? "—") · \(car.bodyType ?? "—")")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.stone500)
                    }
                }
                .buttonStyle(.plain)

                Spacer()
            }

            HStack(spacing: 8) {
                if let bodyType = car.bodyType { badge(bodyType.uppercased()) }
                badge(String(format: "%.1f/5 (%d oylama)", car.rating ?? 0, car.ratingVoteCount ?? 0))
            }

            VStack(spacing: 8) {
                ShareMetaPillButton(title: "PAYLAŞ", systemImage: "square.and.arrow.up") {
                    showShareSheet = true
                }

                Button { showReportSheet = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "flag.fill")
                        Text("BİLDİR")
                    }
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0x92400E))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.amber50)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.amber200))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                DataVerificationBadgeView(verified: car.dataVerified == true, compact: true)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func gallerySection(_ car: CarDetail) -> some View {
        VStack(spacing: 10) {
            ZStack {
                TabView(selection: $activeImageIndex) {
                    ForEach(Array(car.galleryURLs.enumerated()), id: \.offset) { index, url in
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image): image.resizable().scaledToFill()
                            default: AppTheme.stone100
                            }
                        }
                        .tag(index)
                    }
                }
                .frame(height: 280)
                .tabViewStyle(.page(indexDisplayMode: .never))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
                .onTapGesture { galleryExpanded = true }

                if car.galleryURLs.count > 1 {
                    HStack {
                        galleryNavButton(systemName: "chevron.left") {
                            activeImageIndex = max(0, activeImageIndex - 1)
                        }
                        Spacer()
                        galleryNavButton(systemName: "chevron.right") {
                            activeImageIndex = min(car.galleryURLs.count - 1, activeImageIndex + 1)
                        }
                    }
                    .padding(.horizontal, 8)
                }

                VStack {
                    HStack {
                        Text("Görsel \(activeImageIndex + 1) / \(max(car.galleryURLs.count, 1))")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.black.opacity(0.7))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        Spacer()
                        Button { galleryExpanded = true } label: {
                            Label("Büyüt", systemImage: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(AppTheme.stone900)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(AppTheme.galleryControlBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(12)
                    Spacer()
                }
            }

            if car.galleryURLs.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(car.galleryURLs.enumerated()), id: \.offset) { index, url in
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image): image.resizable().scaledToFill()
                                default: AppTheme.stone100
                                }
                            }
                            .frame(width: 72, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(index == activeImageIndex ? AppTheme.emerald : AppTheme.border, lineWidth: index == activeImageIndex ? 2 : 1)
                            )
                            .onTapGesture { activeImageIndex = index }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func galleryNavButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(.black.opacity(0.55))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func techSpecsSection(_ car: CarDetail) -> some View {
        let groups = CarTechSpecBuilder.groups(for: car, settings: store.settings)
        let totalFields = groups.reduce(0) { $0 + $1.1.count }
        VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TEKNİK PARAMETRE TABLOSU")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.stone400)
                    Text("Tüm Karşılaştırma Parametreleri")
                        .font(.system(size: 17, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text("Karşılaştırma sayfası ve WordPress panelindeki teknik parametrelerle aynı \(totalFields) alan.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
                .padding(16)
                .overlay(alignment: .bottom) { Divider() }

                ForEach(groups, id: \.0) { group in
                    let isExpanded = expandedSpecGroups.contains(group.0)
                    Button {
                        if isExpanded { expandedSpecGroups.remove(group.0) }
                        else { expandedSpecGroups.insert(group.0) }
                    } label: {
                        HStack {
                            Text("\(group.0) (\(group.1.count))")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(AppTheme.stone800)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .rotationEffect(.degrees(isExpanded ? 180 : 0))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(AppTheme.stone400)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(AppTheme.stone50.opacity(0.6))
                    }
                    .buttonStyle(.plain)

                    if isExpanded {
                        ForEach(Array(group.1.enumerated()), id: \.offset) { _, row in
                            HStack(alignment: .top) {
                                Text(row.0)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppTheme.stone600)
                                Spacer(minLength: 12)
                                Text(row.1)
                                    .font(.system(size: 12, weight: .black))
                                    .foregroundStyle(AppTheme.stone900)
                                    .multilineTextAlignment(.trailing)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .overlay(alignment: .bottom) { Divider() }
                        }
                    }
                }
            }
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
            .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func relatedBlogsSection(_ car: CarDetail) -> some View {
        let blogs = store.relatedBlogs(for: car)
        if !blogs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppTheme.sky500)
                        .frame(width: 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("İlgili Haberler")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(AppTheme.stone900)
                        Text("Bu model ve markayla ilişkili rehber / haber içerikleri")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.stone450)
                    }
                }
                .padding(.horizontal, 16)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(blogs) { blog in
                            BlogPostCardView(blog: blog, layout: .sidebar) {
                                store.openBlogDetail(blog)
                            }
                            .frame(width: 280)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    @ViewBuilder
    private func similarCarsSection(_ car: CarDetail) -> some View {
        let similar = SimilarCarsEngine.similar(to: store.carSummary(for: car.id) ?? CarSummary(detail: car), in: store.catalogCars, limit: 6)
        if !similar.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppTheme.emerald500)
                        .frame(width: 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Benzer Elektrikli Seçenekleri")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(AppTheme.stone900)
                        Text("Alternatif segment veya bütçe dostu elektrikli modeller")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.stone450)
                    }
                }
                .padding(.horizontal, 16)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(similar) { item in
                            CarCatalogCardView(
                                car: item,
                                identityCompact: true,
                                brandLogos: store.brandLogos,
                                isComparing: store.isComparing(item.id),
                                isFavorite: auth.isFavorite(item.id),
                                isInGarage: auth.isInGarage(item.id),
                                isLoggedIn: auth.isLoggedIn,
                                garageBusy: auth.busyGarageCarIds.contains(item.id),
                                garageBusyAction: auth.busyGarageCarActions[item.id],
                                onDetail: { store.openCarDetail(slug: item.id) },
                                onCompare: { store.toggleCompare(item) },
                                onToggleFavorite: {
                                    Task {
                                        let wasFavorite = auth.isFavorite(item.id)
                                        await auth.toggleFavorite(item.id)
                                        if !wasFavorite {
                                            toastMessage = "Favorilerinize eklendi."
                                            try? await Task.sleep(for: .seconds(2.5))
                                            await MainActor.run { toastMessage = nil }
                                        }
                                    }
                                },
                                onToggleGarage: { Task { await auth.toggleGarageCar(item.id, store: store) } }
                            )
                            .frame(width: 280)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private var disclaimerCard: some View {
        Text("Fiyat, menzil ve teknik veriler üretici duyuruları ve bağımsız testlerden derlenmiştir. Nihai değerler donanım paketine göre değişebilir.")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(AppTheme.stone450)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func galleryFullscreen(_ car: CarDetail) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $activeImageIndex) {
                ForEach(Array(car.galleryURLs.enumerated()), id: \.offset) { index, url in
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFit()
                        default: ProgressView().tint(.white)
                        }
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))

            if car.galleryURLs.count > 1 {
                HStack {
                    galleryNavButton(systemName: "chevron.left") {
                        activeImageIndex = max(0, activeImageIndex - 1)
                    }
                    Spacer()
                    galleryNavButton(systemName: "chevron.right") {
                        activeImageIndex = min(car.galleryURLs.count - 1, activeImageIndex + 1)
                    }
                }
                .padding(.horizontal, 16)
            }

            VStack {
                HStack {
                    Text("Görsel \(activeImageIndex + 1) / \(max(car.galleryURLs.count, 1))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    Spacer()
                    Button { galleryExpanded = false } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(.white.opacity(0.15))
                            .clipShape(Circle())
                    }
                }
                .padding()
                Spacer()
            }
        }
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(AppTheme.stone900)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func colorsCard(_ colors: [CarColor]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LANSMAN BOYA SEÇENEKLERİ")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            HStack(spacing: 12) {
                ForEach(Array(colors.enumerated()), id: \.element.id) { index, color in
                    Circle()
                        .fill(Color.fromHexString(color.hex) ?? AppTheme.stone100)
                        .frame(width: 32, height: 32)
                        .overlay(Circle().stroke(index == selectedColorIndex ? AppTheme.emerald : AppTheme.border, lineWidth: index == selectedColorIndex ? 2 : 1))
                        .onTapGesture { selectedColorIndex = index }
                }
            }
            Text("Seçilen: \(colors[selectedColorIndex].name)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.stone600)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
        .padding(.horizontal, 16)
    }

    @MainActor
    private func load() async {
        if car == nil, let summary = store.carSummary(for: slug) {
            car = CarDetail(summary: summary)
        }
        if let cached = store.cachedCarDetail(for: slug) {
            car = cached
        }
        errorMessage = nil

        do {
            let fetched = try await api.fetchCar(slug: slug)
            car = fetched
            store.cacheCarDetail(fetched)
        } catch {
            if car == nil {
                errorMessage = error.localizedDescription
            }
        }
    }
}

private extension Color {
    static func fromHexString(_ hex: String) -> Color? {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard let value = UInt(cleaned, radix: 16) else { return nil }
        if cleaned.count == 6 {
            return Color(hex: value)
        }
        return nil
    }
}
