import SwiftUI

enum BlogPostCardLayout {
    case list
    case sidebar
}

struct BlogPostCardView: View {
    let blog: BlogPost
    var layout: BlogPostCardLayout = .list
    var onCategoryTap: ((String) -> Void)?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                switch layout {
                case .list:
                    listLayout
                case .sidebar:
                    sidebarLayout
                }
            }
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var listLayout: some View {
        VStack(alignment: .leading, spacing: 0) {
            AsyncImage(url: blog.heroImageURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    AppTheme.stone100
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .clipped()

            VStack(alignment: .leading, spacing: 8) {
                Text(blog.title)
                    .font(.web(size: 18, weight: .bold))
                    .foregroundStyle(AppTheme.stone900)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                if let excerpt = blog.excerpt, !excerpt.isEmpty {
                    Text(excerpt)
                        .font(.web(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.stone600)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }

                blogFooter(dense: false)
            }
            .padding(16)
        }
    }

    private var sidebarLayout: some View {
        VStack(alignment: .leading, spacing: 0) {
            AsyncImage(url: blog.heroImageURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    AppTheme.stone100
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(16 / 9, contentMode: .fill)
            .clipped()

            VStack(alignment: .leading, spacing: 6) {
                Text(blog.title)
                    .font(.web(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.stone900)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if let excerpt = blog.excerpt, !excerpt.isEmpty {
                    Text(excerpt)
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                        .lineLimit(2)
                }

                blogFooter(dense: true)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity)
    }

    private func blogFooter(dense: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Rectangle().fill(AppTheme.border).frame(height: 1)

            BlogMetaBadgesView(
                category: blog.category ?? "Genel",
                readTimeMin: blog.readTimeMin ?? 3,
                date: blog.date,
                dense: dense,
                onCategoryTap: onCategoryTap
            )

            HStack(spacing: 6) {
                Text("Devamını Oku")
                    .font(.web(size: 10, weight: .black))
                    .tracking(0.8)
                Image(systemName: "arrow.right")
                    .font(.web(size: 11, weight: .bold))
            }
            .foregroundStyle(AppTheme.inverseButtonForeground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, dense ? 8 : 10)
            .background(AppTheme.inverseButtonBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.top, dense ? 2 : 4)
    }
}

struct BlogMetaBadgesView: View {
    let category: String
    let readTimeMin: Int
    let date: String?
    var dense: Bool = false
    var onCategoryTap: ((String) -> Void)?

    var body: some View {
        HStack(spacing: 6) {
            if let onCategoryTap {
                Button {
                    onCategoryTap(category)
                } label: {
                    metaPill(
                        text: category.uppercased(),
                        icon: "book.fill",
                        foreground: AppTheme.emerald700,
                        background: AppTheme.emerald50,
                        border: AppTheme.emerald100,
                        dense: dense
                    )
                }
                .buttonStyle(.plain)
            } else {
                metaPill(
                    text: category.uppercased(),
                    icon: "book.fill",
                    foreground: AppTheme.emerald700,
                    background: AppTheme.emerald50,
                    border: AppTheme.emerald100,
                    dense: dense
                )
            }
            metaPill(
                text: dense ? "\(readTimeMin) dk" : "\(readTimeMin) dk okuma",
                icon: "clock.fill",
                foreground: AppTheme.stone600,
                background: AppTheme.stone50,
                border: AppTheme.border,
                dense: dense
            )
            if let date, !date.isEmpty {
                metaPill(
                    text: date,
                    icon: "calendar",
                    foreground: AppTheme.stone500,
                    background: AppTheme.cardBackground,
                    border: AppTheme.border,
                    dense: dense
                )
            }
            Spacer(minLength: 0)
        }
    }

    private func metaPill(
        text: String,
        icon: String,
        foreground: Color,
        background: Color,
        border: Color,
        dense: Bool
    ) -> some View {
        HStack(spacing: dense ? 3 : 5) {
            Image(systemName: icon)
                .font(.system(size: dense ? 8 : 10, weight: .bold))
                .foregroundStyle(AppTheme.emerald500)
            Text(text)
                .font(.web(size: dense ? 8 : 9, weight: .black))
                .lineLimit(1)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, dense ? 8 : 10)
        .padding(.vertical, dense ? 4 : 6)
        .background(background)
        .overlay(Capsule().stroke(border))
        .clipShape(Capsule())
    }
}
