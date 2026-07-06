import SwiftUI

enum SearchScope: String, CaseIterable {
    case all
    case cars
    case blogs

    var label: String {
        switch self {
        case .all: return "Tümü"
        case .cars: return "Elektrikli Araçlar"
        case .blogs: return "Makaleler"
        }
    }
}

struct AdvancedSearchModalView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    var onClose: () -> Void

    @State private var query = ""
    @State private var scope: SearchScope = .all
    @FocusState private var focused: Bool

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var carResults: [CarSummary] {
        guard !trimmedQuery.isEmpty, scope != .blogs else { return [] }
        return store.catalogCars.filter { car in
            let haystack = "\(car.brand) \(car.model) \(car.bodyType ?? "") \(car.segment ?? "")".lowercased()
            return haystack.contains(trimmedQuery.lowercased())
        }.prefix(6).map { $0 }
    }

    private var blogResults: [BlogPost] {
        guard !trimmedQuery.isEmpty, scope != .cars else { return [] }
        let blogs = store.homeData?.latestBlogs ?? []
        return blogs.filter { blog in
            let tags = (blog.tags ?? []).joined(separator: " ")
            let haystack = "\(blog.title) \(blog.excerpt ?? "") \(blog.category ?? "") \(tags)".lowercased()
            return haystack.contains(trimmedQuery.lowercased())
        }.prefix(6).map { $0 }
    }

    var body: some View {
        ZStack {
            AppTheme.stone950.opacity(0.5)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 0) {
                header
                formContent
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
            .padding(.horizontal, 16)
            .padding(.top, 48)
            .frame(maxWidth: 640)
        }
        .onAppear {
            query = ""
            scope = .all
            focused = true
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.emerald50)
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: "sparkles")
                        .font(.web(size: 16, weight: .bold))
                        .foregroundStyle(AppTheme.emerald600)
                )
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
            VStack(alignment: .leading, spacing: 2) {
                Text("Gelişmiş Arama")
                    .font(.web(size: 14, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Text("Araç kataloğu ve haber arşivinde arayın")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.web(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.stone500)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.stone50)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(AppTheme.stone50.opacity(0.8))
        .overlay(alignment: .bottom) { Rectangle().fill(AppTheme.border).frame(height: 1) }
    }

    private var formContent: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.stone400)
                TextField("Marka, model, haber başlığı veya konu yazın...", text: $query)
                    .font(.web(size: 14, weight: .semibold))
                    .focused($focused)
                    .submitLabel(.search)
                    .onSubmit(submitSearch)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            HStack(spacing: 8) {
                ForEach(SearchScope.allCases, id: \.self) { item in
                    Button { scope = item } label: {
                        Text(item.label.uppercased())
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(scope == item ? .white : AppTheme.stone650)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(scope == item ? AppTheme.stone950 : AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(scope == item ? AppTheme.stone950 : AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !trimmedQuery.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if scope != .blogs, !carResults.isEmpty {
                            resultHeader("Elektrikli Araçlar (\(carResults.count))", icon: "car.fill")
                            ForEach(carResults) { car in
                                resultRow(
                                    imageURL: car.heroImageURL,
                                    title: car.displayTitle,
                                    subtitle: car.brand.uppercased()
                                ) {
                                    onClose()
                                    store.openCarDetail(car)
                                }
                            }
                        }
                        if scope != .cars, !blogResults.isEmpty {
                            resultHeader("Makaleler (\(blogResults.count))", icon: "book.fill")
                            ForEach(blogResults) { blog in
                                resultRow(
                                    imageURL: blog.heroImageURL,
                                    title: blog.title,
                                    subtitle: blog.category ?? "Blog"
                                ) {
                                    onClose()
                                    store.openBlogDetail(blog)
                                }
                            }
                        }
                        if carResults.isEmpty && blogResults.isEmpty {
                            Text("Sonuç bulunamadı. Farklı bir anahtar kelime deneyin.")
                                .font(.web(size: 12, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                        }
                    }
                }
                .frame(maxHeight: 280)
            }

            Button(action: submitSearch) {
                Text(submitLabel.uppercased())
                    .font(.web(size: 12, weight: .black))
                    .tracking(0.8)
                    .foregroundStyle(trimmedQuery.isEmpty ? AppTheme.stone400 : .white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(trimmedQuery.isEmpty ? AppTheme.stone100 : AppTheme.stone950)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(trimmedQuery.isEmpty)
        }
        .padding(16)
    }

    private var submitLabel: String {
        switch scope {
        case .blogs: return "Makale Arşivinde Ara"
        case .cars: return "Araç Arşivinde Ara"
        case .all: return "Tüm Sonuçları Gör"
        }
    }

    private func submitSearch() {
        guard !trimmedQuery.isEmpty else { return }
        onClose()
        if scope == .blogs {
            store.blogSearchQuery = trimmedQuery
            store.navigate(.blog)
        } else {
            store.pendingSearchQuery = trimmedQuery
            store.navigate(.search)
        }
    }

    private func resultHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.web(size: 12, weight: .bold))
            Text(title.uppercased())
                .font(.web(size: 10, weight: .black))
        }
        .foregroundStyle(AppTheme.stone500)
    }

    private func resultRow(imageURL: URL?, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                AsyncImage(url: imageURL) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        AppTheme.stone100
                    }
                }
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(subtitle.uppercased())
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(AppTheme.stone450)
                    Text(title)
                        .font(.web(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .padding(10)
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
