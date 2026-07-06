import SwiftUI

struct BlogArchiveView: View {
    @Bindable var store: AppNavigationStore
    @State private var blogs: [BlogPost] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var gundemIndex = 0

    private let categories = ["all", "Rehber", "Teknoloji", "İnceleme", "Şarj İstasyonları", "Sektör"]
    private let api = APIClient()

    private var categoryMeta: BlogCategoryArchive? {
        guard store.blogCategoryFilter != "all" else { return nil }
        return store.homeData?.blogCategories?[store.blogCategoryFilter]
    }

    private var filteredBlogs: [BlogPost] {
        blogs.filter { blog in
            let categoryOK = store.blogCategoryFilter == "all" || blog.category == store.blogCategoryFilter
            let query = store.blogSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let searchOK = query.isEmpty
                || blog.title.lowercased().contains(query)
                || (blog.excerpt?.lowercased().contains(query) ?? false)
            return categoryOK && searchOK
        }
    }

    var body: some View {
        Group {
            if let errorMessage, blogs.isEmpty && !isLoading {
                ErrorStateView(message: errorMessage) { Task { await load() } }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        headerSection
                        searchBar
                        if !breakingNews.isEmpty { gundemTicker }
                        categoryChips
                        headlineCarousel
                        LazyVStack(spacing: 12) {
                            ForEach(filteredBlogs) { blog in
                                BlogPostCardView(blog: blog, layout: .list, onCategoryTap: { category in
                                    store.openBlogCategory(category)
                                }) {
                                    store.openBlogDetail(blog)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.pageBackground)
        .task { await load() }
        .refreshable { await load() }
    }

    private var headerSection: some View {
        Group {
            if let meta = categoryMeta {
                VStack(alignment: .leading, spacing: 12) {
                    Button {
                        store.blogCategoryFilter = "all"
                    } label: {
                        Label("Tüm Haberler", systemImage: "chevron.left")
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(AppTheme.emerald600)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("KATEGORİ ARŞİVİ")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.emerald600)
                            .tracking(1)

                        HStack(alignment: .top, spacing: 12) {
                            Text(meta.emoji)
                                .font(.system(size: 32))
                            VStack(alignment: .leading, spacing: 6) {
                                Text(meta.name)
                                    .font(.system(size: 24, weight: .black))
                                    .foregroundStyle(AppTheme.stone900)
                                Text(meta.description)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("\(meta.count) makale")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(AppTheme.emerald700)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Elektrikli Mobilite Haber Merkezi")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.emerald)
                        .tracking(1)
                    Text("Elektrikli Araç Rehberleri ve Haberler")
                        .font(.system(size: 24, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text("Teknoloji, sektör ve karşılaştırma rehberleri — güncel elektrikli araç haberleri ve analizler.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
                .padding(.bottom, 4)
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.stone450)
            TextField("Haber ara…", text: $store.blogSearchQuery)
                .font(.system(size: 14, weight: .medium))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var breakingNews: [BlogPost] {
        Array(blogs.prefix(5))
    }

    private var gundemTicker: some View {
        HStack(spacing: 0) {
            HStack(spacing: 6) {
                Circle().fill(AppTheme.emerald).frame(width: 6, height: 6)
                Text("Gündem")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(AppTheme.stone950)

            Button {
                store.openBlogDetail(breakingNews[gundemIndex])
            } label: {
                Text(breakingNews[gundemIndex].title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone800)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
            }
            .buttonStyle(.plain)
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { _ in
                guard breakingNews.count > 1 else { return }
                gundemIndex = (gundemIndex + 1) % breakingNews.count
            }
        }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories, id: \.self) { category in
                    Button {
                        if category == "all" {
                            store.blogCategoryFilter = "all"
                        } else {
                            store.openBlogCategory(category)
                        }
                    } label: {
                        Text(category == "all" ? "Tümü" : category)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(store.blogCategoryFilter == category ? .white : (AppTheme.isDark ? .white : .black))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(store.blogCategoryFilter == category ? AppTheme.emerald600 : AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var headlineCarousel: some View {
        TabView {
            ForEach(Array(blogs.prefix(3))) { blog in
                Button { store.openBlogDetail(blog) } label: {
                    ZStack(alignment: .bottomLeading) {
                        AsyncImage(url: blog.heroImageURL) { phase in
                            switch phase {
                            case .success(let image): image.resizable().scaledToFill()
                            default: AppTheme.stone100
                            }
                        }
                        .frame(height: 200)
                        .clipped()

                        LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(blog.category?.uppercased() ?? "HABER")
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(AppTheme.emerald)
                            Text(blog.title)
                                .font(.system(size: 18, weight: .black))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                                .lineLimit(3)
                        }
                        .padding(16)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 200)
        .tabViewStyle(.page(indexDisplayMode: .automatic))
    }

    @MainActor
    private func load() async {
        isLoading = blogs.isEmpty
        errorMessage = nil
        if isLoading { store.pageLoadingMessage = "Haberler yükleniyor…" }
        defer {
            store.pageLoadingMessage = nil
            isLoading = false
        }

        do {
            blogs = try await api.fetchBlogs()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
