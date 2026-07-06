import SwiftUI

struct BlogListView: View {
    @State private var blogs: [BlogPost] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let api = APIClient()

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Haberler yükleniyor…")
            } else if let errorMessage {
                ErrorStateView(message: errorMessage) {
                    Task { await load() }
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(blogs) { blog in
                            BlogRowView(blog: blog)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.pageBackground)
        .task { await load() }
        .refreshable { await load() }
    }

    @MainActor
    private func load() async {
        isLoading = blogs.isEmpty
        errorMessage = nil

        do {
            blogs = try await api.fetchBlogs()
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}

struct BlogRowView: View {
    let blog: BlogPost

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AsyncImage(url: blog.heroImageURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    AppTheme.stone100
                }
            }
            .frame(width: 88, height: 88)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 6) {
                if let category = blog.category {
                    Text(category.uppercased())
                        .font(.system(size: 9, weight: .black))
                        .foregroundStyle(AppTheme.emerald)
                        .tracking(0.5)
                }
                Text(blog.title)
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                    .lineLimit(3)
                if let excerpt = blog.excerpt {
                    Text(excerpt)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone600)
                        .lineLimit(2)
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.innerRadius)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
    }
}

struct ErrorStateView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(AppTheme.stone600)
            Button("Tekrar dene", action: retry)
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.emerald)
        }
        .padding()
    }
}
