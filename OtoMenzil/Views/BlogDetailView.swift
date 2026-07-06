import SwiftUI

struct BlogDetailView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore
    let slug: String

    @State private var blog: BlogPost?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var contentHeight: CGFloat = 320
    @State private var showShareSheet = false
    @State private var likeCount = 0
    @State private var userLiked = false
    @State private var isLiking = false
    @State private var tocOpen = true
    @State private var scrollToHeadingId: String?
    @State private var pendingHeadingScrollY: CGFloat = 0
    @State private var cachedTocItems: [BlogTocItem] = []
    @State private var cachedPreparedHTML = ""
    @State private var cachedArticleKey = ""

    private let api = APIClient()

    var body: some View {
        let isDark = preferences.useDarkMode
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ShellBackBar(title: "Haber Merkezine Dön") { store.closeOverlay() }

                    if let errorMessage, blog == nil {
                        ErrorStateView(message: errorMessage) { Task { await load() } }
                            .padding(.horizontal, 16)
                    } else if let blog {
                        articleView(blog, scrollProxy: proxy)
                    }
                }
                .padding(.bottom, 24)
            }
            .coordinateSpace(name: "blogScroll")
            .background(AppTheme.pageBackground)
        }
        .task { await load() }
        .task(id: slug) {
            if let nonce = await auth.currentNonce() {
                await api.trackBlogView(blogId: slug, nonce: nonce)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let blog, let url = URL(string: "\(AppConfig.siteBaseURL)/haber/\(blog.id)/") {
                ShareSheet(items: [blog.title, url])
            }
        }
    }

    @ViewBuilder
    private func articleView(_ blog: BlogPost, scrollProxy: ScrollViewProxy) -> some View {
        let isDark = preferences.useDarkMode
        let articleKey = "\(blog.id)-\(isDark)"
        let tocItems = cachedArticleKey == articleKey ? cachedTocItems : (blog.content.map { BlogTocExtractor.extract(from: $0) } ?? [])
        let preparedHTML: String = {
            if cachedArticleKey == articleKey, !cachedPreparedHTML.isEmpty {
                return cachedPreparedHTML
            }
            guard let html = blog.content, !html.isEmpty else { return "" }
            return BlogTocExtractor.injectHeadingIds(into: html, items: tocItems)
        }()

        VStack(alignment: .leading, spacing: 16) {
            ZStack(alignment: .topLeading) {
                AsyncImage(url: blog.heroImageURL) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFill()
                    default: AppTheme.stone100
                    }
                }
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 20))

                if let category = blog.category {
                    Button {
                        store.openBlogCategory(category)
                    } label: {
                        Text(category.uppercased())
                            .font(.system(size: 9, weight: .black))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.stone950)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .padding(12)
                }
            }
            .padding(.horizontal, 16)

            VStack(alignment: .leading, spacing: 12) {
                Text(blog.title)
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(AppTheme.stone900)

                HStack(spacing: 8) {
                    if let category = blog.category {
                        Button {
                            store.openBlogCategory(category)
                        } label: {
                            metaChip(icon: "book.fill", text: category)
                        }
                        .buttonStyle(.plain)
                    } else {
                        metaChip(icon: "book.fill", text: "Haber")
                    }
                    if let read = blog.readTimeMin {
                        metaChip(icon: "clock.fill", text: "\(read) dk okuma")
                    }
                    if let date = blog.date {
                        metaChip(icon: "calendar", text: date)
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        Task { await likeBlog(blog) }
                    } label: {
                        Label(
                            userLiked ? "\(likeCount) · Beğenildi" : "\(likeCount) · Beğen",
                            systemImage: userLiked ? "heart.fill" : "heart"
                        )
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(userLiked ? Color.white : AppTheme.rose500)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(userLiked ? AppTheme.rose500 : Color.clear)
                            .overlay(Capsule().stroke(AppTheme.rose500, lineWidth: userLiked ? 0 : 1.5))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isLiking)

                    ShareMetaPillButton(title: "Paylaş", systemImage: "square.and.arrow.up") {
                        showShareSheet = true
                    }
                }

                reportStatsGrid(blog)

                if !tocItems.isEmpty {
                    ArticleTocView(items: tocItems, isOpen: $tocOpen) { item in
                        tocOpen = false
                        scrollToHeadingId = item.id
                    }
                }

                if let html = blog.content, !html.isEmpty {
                    HTMLContentView(
                        html: preparedHTML,
                        isDarkMode: isDark,
                        contentHeight: $contentHeight,
                        scrollToHeadingId: scrollToHeadingId,
                        onHeadingOffset: { headingY in
                            pendingHeadingScrollY = headingY
                            scrollToHeadingId = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                withAnimation(.easeInOut(duration: 0.35)) {
                                    scrollProxy.scrollTo("blog-toc-scroll-marker", anchor: UnitPoint(x: 0.5, y: 0.08))
                                }
                            }
                        }
                    )
                    .frame(height: contentHeight)
                    .id("article-html-\(isDark)")
                    .overlay(alignment: .top) {
                        Color.clear
                            .frame(width: 1, height: 1)
                            .offset(y: max(0, pendingHeadingScrollY - 12))
                            .id("blog-toc-scroll-marker")
                    }
                } else if let excerpt = blog.excerpt {
                    Text(excerpt)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.stone600)
                        .lineSpacing(5)
                }

                relatedCarsSection(blog)

                BlogCommentsSection(
                    blogId: blog.id,
                    auth: auth,
                    nonceProvider: { await auth.currentNonce() }
                )
            }
            .padding(16)
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
            .padding(.horizontal, 16)
        }
        .onAppear {
            syncArticleCache(blog: blog, isDark: isDark)
        }
        .onChange(of: preferences.useDarkMode) { _, isDark in
            syncArticleCache(blog: blog, isDark: isDark)
        }
    }

    private func syncArticleCache(blog: BlogPost, isDark: Bool) {
        let key = "\(blog.id)-\(isDark)"
        guard cachedArticleKey != key else { return }
        let items = blog.content.map { BlogTocExtractor.extract(from: $0) } ?? []
        cachedTocItems = items
        if let html = blog.content, !html.isEmpty {
            cachedPreparedHTML = BlogTocExtractor.injectHeadingIds(into: html, items: items)
        } else {
            cachedPreparedHTML = ""
        }
        cachedArticleKey = key
    }

    private func metaChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.system(size: 10, weight: .bold))
        .foregroundStyle(AppTheme.stone600)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppTheme.stone50)
        .overlay(Capsule().stroke(AppTheme.border))
        .clipShape(Capsule())
    }

    private func reportStatsGrid(_ blog: BlogPost) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            reportStatCell(
                title: "Güvenilirlik",
                value: blog.reportReliability ?? "Yüksek Sınıf",
                highlight: true
            )
            reportStatCell(
                title: "Rapor Kaynağı",
                value: blog.reportSource ?? "otomenzil Lab"
            )
            reportStatCell(
                title: "Güncelleme",
                value: blog.reportUpdated ?? blog.date ?? "—"
            )
            reportStatCell(
                title: "Yayın Modeli",
                value: blog.reportModel ?? "Bağımsız Basın",
                accent: true
            )
        }
        .padding(16)
        .background(AppTheme.elevatedSurface)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func reportStatCell(title: String, value: String, highlight: Bool = false, accent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .heavy))
                .tracking(0.6)
                .foregroundStyle(AppTheme.stone500)
            if highlight {
                HStack(spacing: 6) {
                    Circle()
                        .fill(AppTheme.emerald500)
                        .frame(width: 6, height: 6)
                    Text(value)
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(2)
                }
            } else {
                Text(value)
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(accent ? AppTheme.emerald600 : AppTheme.stone900)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func relatedCarsSection(_ blog: BlogPost) -> some View {
        let ids = blog.relatedCarIds ?? []
        let cars = ids.compactMap { store.carSummary(for: $0) }
        if !cars.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "car.side.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.emerald600)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BU YAZIYLA İLİŞKİLİ")
                            .font(.system(size: 10, weight: .black))
                            .tracking(0.8)
                            .foregroundStyle(AppTheme.emerald700)
                        Text("İlgili Araçlar")
                            .font(.system(size: 18, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                    }
                }

                VStack(spacing: 12) {
                    ForEach(cars) { car in
                        Button { store.openCarDetail(car) } label: {
                            HStack(spacing: 0) {
                                AsyncImage(url: car.heroImageURL) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image.resizable().scaledToFill()
                                    default:
                                        AppTheme.stone100
                                    }
                                }
                                .frame(width: 112, height: 96)
                                .clipped()

                                VStack(alignment: .leading, spacing: 6) {
                                    Text(car.brand.uppercased())
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundStyle(AppTheme.emerald700)
                                    Text(car.displayTitle)
                                        .font(.system(size: 14, weight: .black))
                                        .foregroundStyle(AppTheme.stone900)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    Text("\(car.rangeKm ?? 0) km · \(formatBattery(car.batteryKwh)) kWh")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(AppTheme.stone500)
                                    CarPriceView(
                                        priceTL: car.priceTL,
                                        priceForeign: car.priceForeign,
                                        trAvailable: car.trAvailable,
                                        style: .compact
                                    )
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .background(AppTheme.cardBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(AppTheme.border)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                AppTheme.emerald50.opacity(0.9),
                                AppTheme.cardBackground,
                                Color(hex: 0xF0F9FF).opacity(AppTheme.resolvedIsDark ? 0.08 : 0.85),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(AppTheme.emerald100.opacity(0.9))
            )
        }
    }

    private func formatBattery(_ value: Double?) -> String {
        guard let value else { return "—" }
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }

    @MainActor
    private func load() async {
        isLoading = blog == nil
        errorMessage = nil
        if isLoading { store.pageLoadingMessage = "Makale yükleniyor…" }
        defer {
            store.pageLoadingMessage = nil
            isLoading = false
        }

        do {
            blog = try await api.fetchBlog(slug: slug)
            likeCount = blog?.likes ?? 0
            userLiked = blog?.userLiked ?? false
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func likeBlog(_ blog: BlogPost) async {
        guard auth.isLoggedIn else {
            auth.openAuth(message: "Yazıları beğenebilmek için giriş yapmalısınız.")
            return
        }
        guard !isLiking else { return }

        let previousLiked = userLiked
        let previousCount = likeCount
        userLiked.toggle()
        likeCount = max(0, likeCount + (userLiked ? 1 : -1))

        isLiking = true
        defer { isLiking = false }

        var nonce = await auth.currentNonce() ?? ""
        if nonce.isEmpty {
            nonce = await auth.fetchFreshNonce() ?? ""
        }
        do {
            let response = try await api.likeBlog(blogId: blog.id, nonce: nonce)
            likeCount = response.likes
            userLiked = response.userLiked
        } catch {
            userLiked = previousLiked
            likeCount = previousCount
            errorMessage = error.localizedDescription
        }
    }
}
