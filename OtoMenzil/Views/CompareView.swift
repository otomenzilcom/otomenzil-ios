import SwiftUI
import UIKit

struct CompareView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var onlyDifferences = false
    @State private var emptySearchTerm = ""
    @State private var faqOpenIndex: Int?
    @State private var blogPosts: [BlogPost] = []
    @State private var showCompareShare = false
    @State private var showAddCarPicker = false
    @State private var scrollTarget: String?
    @State private var toastMessage: String?

    private let api = APIClient()

    private var comparePageTitle: String {
        let cars = store.compareList
        guard cars.count >= 2 else { return "Elektrikli Araç Karşılaştırma" }
        let labels = cars.map(\.displayTitle)
        if labels.count == 2 {
            return "\(labels[0]) vs \(labels[1]) Karşılaştırması"
        }
        return labels.joined(separator: " vs ") + " Karşılaştırması"
    }

    private var compareSubtitle: String {
        guard store.compareList.count >= 2 else {
            return "En fazla 3 modeli yan yana teknik verilerle inceleyin."
        }
        return store.compareList.map(\.displayTitle).joined(separator: ", ") + " modellerinin menzil, şarj hızı ve teknik özelliklerini yan yana karşılaştırın."
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if store.compareList.count >= 2 {
                        compareResultsHeader
                    } else {
                        WebSectionHeader(
                            badge: "Karşılaştırma",
                            title: "Elektrikli Araç Karşılaştırma",
                            subtitle: "En fazla 3 modeli yan yana teknik verilerle inceleyin."
                        )
                    }

                    if store.compareList.isEmpty {
                        wizardMode
                    } else {
                        slotPickers
                        if store.compareList.count >= 2 {
                            compareActionBar
                            leaderWidgets
                            onlyDiffToggle
                        }
                        criticalSummary
                        specTable
                        faqSection
                        if store.compareList.count >= 2 {
                            CompareCommentsSection(
                                carIds: ComparisonBuilder.canonicalCompareIds(store.compareList.map(\.id)),
                                cars: store.compareList,
                                auth: auth,
                                nonceProvider: { await auth.fetchFreshNonce() }
                            )
                            .id("compare-comments-section")
                        }
                    }
                }
                .padding(16)
            }
            .onChange(of: store.compareList.count) { _, count in
                if count >= 2 {
                    withAnimation { proxy.scrollTo("compare-top", anchor: .top) }
                }
            }
            .onChange(of: scrollTarget) { _, target in
                guard let target else { return }
                withAnimation { proxy.scrollTo(target, anchor: .top) }
                scrollTarget = nil
            }
        }
        .background(AppTheme.pageBackground)
        .overlay(alignment: .top) {
            if let toastMessage {
                ToastBannerView(message: toastMessage)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: toastMessage)
        .sheet(isPresented: $showCompareShare) {
            if let url = compareShareURL {
                ShareSheet(items: [url])
            }
        }
        .sheet(isPresented: $showAddCarPicker) {
            NavigationStack {
                ScrollView {
                    CompareCarModelPicker(
                        cars: store.catalogCars,
                        excludeIds: store.compareList.map(\.id)
                    ) { car in
                        store.addToCompare(car)
                        showAddCarPicker = false
                    }
                    .padding(16)
                }
                .background(AppTheme.pageBackground)
                .navigationTitle("Araç Ekle")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Kapat") { showAddCarPicker = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        .task {
            if blogPosts.isEmpty {
                blogPosts = (try? await api.fetchBlogs()) ?? []
            }
        }
    }

    private var wizardMode: some View {
        VStack(alignment: .leading, spacing: 16) {
            wizardCard(
                icon: "plus",
                title: "İlk Aracı Seçin",
                subtitle: "Marka, kasa tipi ve model adımlarıyla karşılaştırmaya başlayın"
            ) {
                CompareCarModelPicker(cars: store.catalogCars, excludeIds: store.compareList.map(\.id)) { car in
                    store.addToCompare(car)
                }
            }

            wizardCard(
                icon: "arrow.left.arrow.right",
                title: "Modelleri Süzüp Karşılaştırın",
                subtitle: "Katalogdan araç ismi yazarak hızlıca karşılaştırma tablosuna yansıtın",
                content: {
                    LazyVGrid(columns: [GridItem(.flexible())], spacing: 10) {
                        ForEach(filteredQuickCompareCars) { car in
                            HStack(spacing: 8) {
                                AsyncImage(url: car.heroImageURL) { phase in
                                    if case .success(let image) = phase {
                                        image.resizable().scaledToFill()
                                    } else {
                                        AppTheme.stone100
                                    }
                                }
                                .frame(width: 32, height: 32)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(car.brand.uppercased())
                                        .font(.web(size: 8, weight: .black))
                                        .foregroundStyle(AppTheme.emerald600)
                                    Text(car.model)
                                        .font(.web(size: 11, weight: .black))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Button {
                                    store.addToCompare(car)
                                } label: {
                                    Text("KARŞILAŞTIR")
                                        .font(.web(size: 9, weight: .black))
                                        .foregroundStyle(AppTheme.emerald600)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(AppTheme.cardBackground)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.border))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(10)
                            .background(AppTheme.stone50)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                },
                trailing: {
                    TextField("Marka veya model ismi yazın...", text: $emptySearchTerm)
                        .font(.web(size: 12, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.stone50)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            )

            presetPackagesSection

            if !blogPosts.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        wizardIcon("book.fill")
                        VStack(alignment: .leading, spacing: 2) {
                            Text("BİLGİ AKADEMİSİ")
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(AppTheme.emerald600)
                            Text("Karşılaştırmadan Önce Okumanız Gerekenler")
                                .font(.web(size: 14, weight: .black))
                        }
                        Spacer()
                        Button { store.navigate(.blog) } label: {
                            Text("TÜM REHBERLER")
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(AppTheme.emerald600)
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(blogPosts.prefix(3)) { blog in
                        BlogPostCardView(blog: blog, layout: .sidebar) {
                            store.openBlogDetail(blog)
                        }
                    }
                }
            }

            wizardFAQSection
        }
    }

    private var presetPackagesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Hızlı Karşılaştırma Paketleri")
                .font(.web(size: 14, weight: .black))
                .frame(maxWidth: .infinity)
            Text("Editörlerimizin derlediği popüler karşılaştırma grupları")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .frame(maxWidth: .infinity)

            ForEach(Array(ComparisonBuilder.presets.enumerated()), id: \.offset) { _, preset in
                Button { applyPreset(preset) } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(preset.icon).font(.web(size: 22))
                            Spacer()
                            Text(preset.badge.uppercased())
                                .font(.web(size: 9, weight: .black))
                                .foregroundStyle(AppTheme.emerald700)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.emerald50)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        Text(preset.name)
                            .font(.web(size: 12, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                            .multilineTextAlignment(.leading)
                        Text(preset.desc)
                            .font(.web(size: 10, weight: .medium))
                            .foregroundStyle(AppTheme.stone500)
                        HStack {
                            Text("KARŞILAŞTIRMAYI YÜKLE")
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(AppTheme.emerald600)
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.web(size: 11, weight: .bold))
                                .foregroundStyle(AppTheme.emerald500)
                        }
                        .padding(.top, 6)
                        .overlay(alignment: .top) { Divider() }
                    }
                    .padding(16)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var filteredQuickCompareCars: [CarSummary] {
        let term = emptySearchTerm.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.catalogCars
            .filter { car in
                guard term.isEmpty else {
                    return car.brand.lowercased().contains(term) || car.model.lowercased().contains(term)
                }
                return true
            }
            .prefix(6)
            .map { $0 }
    }

    private var wizardFAQSection: some View {
        wizardCard(icon: "questionmark.circle", title: "Sıkça Sorulan Sorular", subtitle: "S.S.S.") {
            VStack(spacing: 8) {
                ForEach(Array(ComparisonBuilder.faqItems.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 0) {
                        Button {
                            faqOpenIndex = faqOpenIndex == index ? nil : index
                        } label: {
                            HStack {
                                Text(item.0)
                                    .font(.web(size: 12, weight: .black))
                                    .foregroundStyle(AppTheme.stone900)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: faqOpenIndex == index ? "chevron.up" : "chevron.down")
                                    .font(.web(size: 11, weight: .bold))
                                    .foregroundStyle(AppTheme.stone400)
                            }
                            .padding(12)
                        }
                        .buttonStyle(.plain)

                        if faqOpenIndex == index {
                            Text(item.1)
                                .font(.web(size: 11, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.bottom, 12)
                        }
                    }
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    @ViewBuilder
    private func wizardCard<Content: View, Trailing: View>(
        icon: String,
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                wizardIcon(icon)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title.uppercased())
                        .font(.web(size: 12, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text(subtitle)
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
                Spacer(minLength: 0)
            }
            trailing()
            content()
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func wizardIcon(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.web(size: 16, weight: .bold))
            .foregroundStyle(AppTheme.emerald500)
            .frame(width: 40, height: 40)
            .background(AppTheme.emerald50)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var slotPickers: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(0 ..< 3, id: \.self) { index in
                    if index < store.compareList.count {
                        compareSlot(store.compareList[index])
                    } else {
                        emptySlot
                    }
                }
            }
        }
    }

    private var compareResultsHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MÜHENDİSLİK ANALİZ MERKEZİ")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.red600)
            Text(comparePageTitle)
                .font(.web(size: 22, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .fixedSize(horizontal: false, vertical: true)
            Text(compareSubtitle)
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .fixedSize(horizontal: false, vertical: true)
        }
        .id("compare-top")
    }

    private var compareActionBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    compareToolButton(title: "Karşılaştırma Yorumu Yap", icon: "bubble.left.and.bubble.right.fill", tint: AppTheme.emerald600) {
                        scrollTarget = "compare-comments-section"
                    }
                    ShareMetaPillButton(title: "Linki Paylaş", systemImage: "square.and.arrow.up") {
                        showCompareShare = true
                    }
                    compareToolButton(title: "Linki Kopyala", icon: "doc.on.doc", tint: AppTheme.emerald600) {
                        copyCompareLink()
                    }
                    compareToolButton(title: "PDF Özet (Web)", icon: "doc.fill", tint: AppTheme.emerald600) {
                        if let url = compareShareURL {
                            UIApplication.shared.open(url)
                        }
                    }
                    compareToolButton(title: "Listeyi Boşalt", icon: "trash.fill", tint: AppTheme.red600) {
                        store.clearCompare()
                    }
                }
            }
        }
    }

    private func compareToolButton(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(tint)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var leaderWidgets: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Analiz Raporu & Lider Ödülleri", systemImage: "sparkles")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    leaderCard("Maliyet Lideri", icon: "turkishlirasign.circle.fill", car: cheapest, value: cheapest?.priceDisplay ?? "—", tone: AppTheme.emerald50)
                    leaderCard("Menzil Lideri", icon: "road.lanes", car: longestRange, value: longestRange.map { "\($0.rangeKm ?? 0) km" } ?? "—", tone: Color(hex: 0xEFF6FF))
                    leaderCard("Performans Lideri", icon: "bolt.fill", car: mostPower, value: mostPower.map { "\($0.powerHp ?? 0) HP" } ?? "—", tone: Color(hex: 0xFFF7ED))
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func leaderCard(_ title: String, icon: String, car: CarSummary?, value: String, tone: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Text(car?.displayTitle ?? "—")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .lineLimit(2)
            Text(value)
                .font(.web(size: 13, weight: .black))
                .foregroundStyle(AppTheme.emerald700)
        }
        .frame(width: 150, alignment: .leading)
        .padding(12)
        .background(tone)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var cheapest: CarSummary? {
        store.compareList.min { ($0.priceTL ?? .infinity) < ($1.priceTL ?? .infinity) }
    }

    private var longestRange: CarSummary? {
        store.compareList.max { ($0.rangeKm ?? 0) < ($1.rangeKm ?? 0) }
    }

    private var mostPower: CarSummary? {
        store.compareList.max { ($0.powerHp ?? 0) < ($1.powerHp ?? 0) }
    }

    private func compareSlot(_ car: CarSummary) -> some View {
        ZStack(alignment: .topTrailing) {
            CarCatalogCardView(
                car: car,
                identityCompact: true,
                showsFavoriteButton: false,
                brandLogos: store.brandLogos,
                isComparing: true,
                isFavorite: auth.isFavorite(car.id),
                isInGarage: auth.isInGarage(car.id),
                isLoggedIn: auth.isLoggedIn,
                garageBusy: false,
                onDetail: { store.openCarDetail(car) },
                onCompare: { store.removeFromCompare(car.id) },
                onToggleFavorite: { Task { await auth.toggleFavorite(car.id) } },
                onToggleGarage: { Task { await auth.toggleGarageCar(car.id, store: store) } },
                onBrandTap: { store.openBrand(car.brand) }
            )
            .frame(width: 280)

            Button { store.removeFromCompare(car.id) } label: {
                Image(systemName: "trash.fill")
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(AppTheme.red600)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(10)
        }
    }

    private var emptySlot: some View {
        Button { showAddCarPicker = true } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus").font(.web(size: 24, weight: .bold))
                Text("Araç Ekle").font(.web(size: 11, weight: .black))
                Text("Marka · kasa · model")
                    .font(.web(size: 9, weight: .medium))
            }
            .foregroundStyle(AppTheme.stone500)
            .frame(width: 280)
            .frame(minHeight: 420)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border, style: StrokeStyle(dash: [6])))
        }
        .buttonStyle(.plain)
    }

    private var onlyDiffToggle: some View {
        Toggle(isOn: $onlyDifferences) {
            Text("Yalnızca Farkları Göster")
                .font(.web(size: 12, weight: .bold))
        }
        .tint(AppTheme.emerald600)
    }

    private var allSpecRows: [(String, KeyPath<CarSummary, String?>, Bool)] {
        ComparisonBuilder.criticalRows + [
            ("Kasa", \CarSummary.bodyType, false),
            ("Çekiş", \CarSummary.driveType, false),
            ("Segment", \CarSummary.segment, false),
        ]
    }

    private var filteredCriticalRows: [(String, KeyPath<CarSummary, String?>, Bool)] {
        guard onlyDifferences, store.compareList.count >= 2 else { return ComparisonBuilder.criticalRows }
        return ComparisonBuilder.criticalRows.filter { row in
            Set(store.compareList.map { value(for: $0, keyPath: row.1) }).count > 1
        }
    }

    private var filteredSpecRows: [(String, KeyPath<CarSummary, String?>, Bool)] {
        guard onlyDifferences, store.compareList.count >= 2 else { return allSpecRows }
        return allSpecRows.filter { row in
            Set(store.compareList.map { value(for: $0, keyPath: row.1) }).count > 1
        }
    }

    private var criticalSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("KRİTİK KARŞILAŞTIRMA ÖZETİ")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            specTableBody(rows: filteredCriticalRows.isEmpty && onlyDifferences ? [] : filteredCriticalRows)
        }
    }

    private var specTable: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TEKNİK MATRİS")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            specTableBody(rows: filteredSpecRows.isEmpty && onlyDifferences ? [] : filteredSpecRows)
        }
    }

    private func specTableBody(rows: [(String, KeyPath<CarSummary, String?>, Bool)]) -> some View {
        VStack(spacing: 0) {
            if rows.isEmpty {
                Text("Tüm değerler aynı.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
                    .padding(16)
            } else {
                ForEach(rows, id: \.0) { row in
                    HStack(alignment: .top) {
                        Text(row.0.uppercased())
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.stone450)
                            .frame(width: 84, alignment: .leading)
                        ForEach(store.compareList) { car in
                            let text = value(for: car, keyPath: row.1)
                            let isLeader = ComparisonBuilder.leader(for: store.compareList, keyPath: row.1, lowerIsBetter: row.2) == car.id
                            Text(isLeader ? "👑 \(text)" : text)
                                .font(.web(size: 12, weight: .bold))
                                .foregroundStyle(isLeader ? AppTheme.emerald700 : AppTheme.stone900)
                                .frame(maxWidth: .infinity)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 12)
                    .background(AppTheme.cardBackground)
                    .overlay(alignment: .bottom) { Rectangle().fill(AppTheme.border).frame(height: 1) }
                }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var faqSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SIK SORULAN")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.emerald600)
            ForEach(ComparisonBuilder.faqItems, id: \.0) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.0)
                        .font(.web(size: 12, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text(item.1)
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
    }

    private var compareShareURL: URL? {
        let ids = ComparisonBuilder.canonicalCompareIds(store.compareList.map(\.id)).sorted()
        guard ids.count >= 2 else { return nil }
        return URL(string: "\(AppConfig.siteBaseURL)/karsilastirma/\(ids.joined(separator: "-vs-"))/")
    }

    private func copyCompareLink() {
        guard let url = compareShareURL else { return }
        UIPasteboard.general.string = url.absoluteString
        toastMessage = "Karşılaştırma linki panoya kopyalandı."
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            await MainActor.run { toastMessage = nil }
        }
    }

    private func applyPreset(_ preset: ComparePreset) {
        store.clearCompare()
        for id in preset.ids {
            if let car = store.catalogCars.first(where: { $0.id == id }) {
                store.addToCompare(car)
            }
        }
    }

    private func value(for car: CarSummary, keyPath: KeyPath<CarSummary, String?>) -> String {
        if let v = car[keyPath: keyPath] { return v }
        return "—"
    }
}
