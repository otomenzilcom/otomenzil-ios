import SwiftUI

private let legalSupportEmail = "destek@otomenzil.com"

struct LegalRelatedLink: Identifiable, Hashable {
    let id: String
    let label: String
    let view: AppViewID
    var description: String?

    init(label: String, view: AppViewID, description: String? = nil) {
        self.id = view.rawValue
        self.label = label
        self.view = view
        self.description = description
    }
}

enum LegalPageKind {
    case about, cookies, privacy, terms, contact

    var badge: String {
        switch self {
        case .about: return "BİZ KİMİZ?"
        case .cookies: return "ÇEREZLER"
        case .privacy: return "KVKK & GİZLİLİK"
        case .terms: return "KULLANIM KOŞULLARI"
        case .contact: return "BİZE ULAŞIN"
        }
    }

    var icon: String {
        switch self {
        case .about: return "sparkles"
        case .cookies: return "fork.knife"
        case .privacy: return "shield.fill"
        case .terms: return "scalemass.fill"
        case .contact: return "envelope.fill"
        }
    }

    var defaultExcerpt: String {
        switch self {
        case .about: return "Türkiye'nin bağımsız elektrikli araç karşılaştırma ve bilgi platformu."
        case .cookies: return "Zorunlu, tercih ve analitik çerezler; yönetim seçenekleriniz."
        case .privacy: return "6698 sayılı KVKK kapsamında kişisel verilerinizin işlenmesi ve haklarınız."
        case .terms: return "Platform kullanım kuralları, sorumluluk sınırları ve üyelik şartları."
        case .contact: return "\(legalSupportEmail) üzerinden veya form ile bize ulaşın."
        }
    }
}

/// Web `LegalPageLayout.tsx` birebir.
struct LegalPageLayoutView<Extra: View>: View {
    let kind: LegalPageKind
    let title: String
    var excerpt: String?
    let htmlContent: String?
    let isDarkMode: Bool
    let relatedLinks: [LegalRelatedLink]
    var onNavigate: (AppViewID) -> Void
    @ViewBuilder var extraContent: () -> Extra

    @State private var contentHeight: CGFloat = 420

    private var showHtml: Bool {
        guard let htmlContent, !htmlContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        let plain = htmlContent.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return plain.count >= 200
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                heroSection
                if showHtml, let htmlContent {
                    HTMLContentView(
                        html: htmlContent,
                        isDarkMode: isDarkMode,
                        contentHeight: $contentHeight,
                        proseStyle: .legal
                    )
                    .frame(height: contentHeight)
                    .padding(20)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                } else {
                    extraContent()
                }
                if !showHtml {
                    helpBanner
                }
                relatedSection
            }
            .padding(16)
        }
        .background(AppTheme.pageBackground)
    }

    private var heroSection: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [AppTheme.emerald500, AppTheme.emerald400, Color(hex: 0x2DD4BF)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 4)

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.cardBackground)
                        .frame(width: 64, height: 64)
                        .overlay(
                            Image(systemName: kind.icon)
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(AppTheme.emerald600)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.emerald500.opacity(0.2)))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 10, weight: .bold))
                                Text(kind.badge)
                                    .font(.web(size: 10, weight: .black))
                                    .tracking(1.4)
                            }
                            .foregroundStyle(AppTheme.emerald800)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.emerald500.opacity(0.15))
                            .overlay(Capsule().stroke(AppTheme.emerald500.opacity(0.2)))
                            .clipShape(Capsule())

                            Text("Güncellenmiş metin")
                                .font(.web(size: 10, weight: .semibold))
                                .foregroundStyle(AppTheme.stone400)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.cardBackground.opacity(0.6))
                                .clipShape(Capsule())
                        }

                        Text(title)
                            .font(.web(size: 28, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(excerpt ?? kind.defaultExcerpt)
                            .font(.web(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.stone600)
                            .fixedSize(horizontal: false, vertical: true)

                        FlowLayout(spacing: 8) {
                            ForEach(relatedLinks.prefix(3)) { link in
                                Button {
                                    onNavigate(link.view)
                                } label: {
                                    Text(link.label)
                                        .font(.web(size: 11, weight: .bold))
                                        .foregroundStyle(AppTheme.stone600)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(AppTheme.cardBackground.opacity(0.8))
                                        .overlay(Capsule().stroke(AppTheme.border))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(20)
            .background(
                LinearGradient(
                    colors: [AppTheme.cardBackground, AppTheme.emerald50.opacity(0.35), AppTheme.stone50],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(AppTheme.border.opacity(0.8)))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }

    private var helpBanner: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Yardıma mı ihtiyacınız var?")
                .font(.web(size: 14, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("Gizlilik, çerez veya kullanım koşulları hakkında bize yazın.")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
            Link(destination: URL(string: "mailto:\(legalSupportEmail)")!) {
                HStack(spacing: 8) {
                    Image(systemName: "envelope.fill")
                    Text(legalSupportEmail.uppercased())
                        .font(.web(size: 11, weight: .black))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.emerald600)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [AppTheme.emerald50.opacity(0.6), AppTheme.cardBackground],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.emerald100))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var relatedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("İLGİLİ YASAL SAYFALAR")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
                .tracking(1.2)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(relatedLinks) { link in
                    Button {
                        onNavigate(link.view)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(link.label)
                                .font(.web(size: 13, weight: .black))
                                .foregroundStyle(AppTheme.stone900)
                                .multilineTextAlignment(.leading)
                            if let description = link.description {
                                Text(description)
                                    .font(.web(size: 11, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            HStack(spacing: 4) {
                                Text("Oku")
                                    .font(.web(size: 11, weight: .bold))
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(AppTheme.emerald600)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

extension LegalPageLayoutView where Extra == EmptyView {
    init(
        kind: LegalPageKind,
        title: String,
        excerpt: String? = nil,
        htmlContent: String?,
        isDarkMode: Bool,
        relatedLinks: [LegalRelatedLink],
        onNavigate: @escaping (AppViewID) -> Void
    ) {
        self.kind = kind
        self.title = title
        self.excerpt = excerpt
        self.htmlContent = htmlContent
        self.isDarkMode = isDarkMode
        self.relatedLinks = relatedLinks
        self.onNavigate = onNavigate
        self.extraContent = { EmptyView() }
    }
}

/// Simple wrapping layout for hero quick links.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

enum LegalRelatedDefaults {
    static let all: [LegalRelatedLink] = [
        .init(label: "Hakkımızda", view: .about, description: "Platformumuzun misyonu ve bağımsızlık ilkesi."),
        .init(label: "Gizlilik Politikası", view: .privacy, description: "KVKK kapsamında veri işleme beyanımız."),
        .init(label: "Çerez Politikası", view: .cookies, description: "Teknik çerezler ve tercih yönetimi."),
        .init(label: "Kullanım Koşulları", view: .terms, description: "Platform kullanım şartları."),
        .init(label: "İletişim", view: .contact, description: "Destek ekibine ulaşın."),
    ]
}
