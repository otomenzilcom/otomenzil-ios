import SwiftUI
import WebKit

struct AdSlotView: View {
    let slot: AdSlotKey
    var config: AdSlotConfig?
    var contactURL: URL?

    var body: some View {
        Group {
            if let config, let rendered = renderedContent(config) {
                rendered
            } else {
                placeholderView
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func renderedContent(_ config: AdSlotConfig) -> AnyView? {
        let mode = config.mode ?? "disabled"

        if mode == "image", let image = config.image?.trimmingCharacters(in: .whitespacesAndNewlines), !image.isEmpty, let url = URL(string: image) {
            let imageView = AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                default:
                    ProgressView()
                        .frame(height: 90)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))

            if let link = config.link?.trimmingCharacters(in: .whitespacesAndNewlines), !link.isEmpty, let linkURL = URL(string: link) {
                return AnyView(Link(destination: linkURL) { imageView })
            }
            return AnyView(imageView)
        }

        if mode == "code", let html = config.code?.trimmingCharacters(in: .whitespacesAndNewlines), !html.isEmpty {
            return AnyView(AdSlotHTMLView(html: html).frame(minHeight: slot == .detailSidebar ? 250 : 90))
        }

        if mode == "adsense", let adsenseSlot = config.adsenseSlot?.trimmingCharacters(in: .whitespacesAndNewlines), !adsenseSlot.isEmpty {
            return AnyView(
                AdSlotHTMLView(html: """
                <ins class="adsbygoogle" style="display:block" data-ad-slot="\(adsenseSlot)" data-ad-format="auto" data-full-width-responsive="true"></ins>
                """)
                .frame(minHeight: slot == .detailSidebar ? 250 : 90)
            )
        }

        if mode != "disabled" {
            return AnyView(placeholderView)
        }

        return nil
    }

    private var placeholderView: some View {
        let meta = slot.placeholder
        let url = contactURL ?? URL(string: AppConfig.siteBaseURL + "/iletisim/")!

        return Link(destination: url) {
            if meta.layout == "sidebar" {
                VStack(spacing: 12) {
                    HStack {
                        Spacer()
                        Text(meta.badge)
                            .font(.system(size: 7.5, weight: .bold))
                            .foregroundStyle(AppTheme.stone600)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(AppTheme.stone300)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    VStack(spacing: 8) {
                        Text("otomenzil sponsor alanı")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(AppTheme.stone400)
                            .textCase(.uppercase)
                        Text(meta.title)
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(AppTheme.stone800)
                            .multilineTextAlignment(.center)
                    }
                    Text(meta.cta)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(AppTheme.emerald600)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.emerald50.opacity(0.5))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(16)
                .frame(minHeight: 200)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
            } else {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Text(meta.badge)
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(AppTheme.stone700)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.stone300)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        Text(meta.title)
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(AppTheme.stone800)
                            .multilineTextAlignment(.leading)
                    }
                    Text(meta.cta)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(AppTheme.emerald600)
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(AppTheme.stone100)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.innerRadius)
                        .stroke(style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        .foregroundStyle(AppTheme.stone300)
                )
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
            }
        }
    }
}

private struct AdSlotHTMLView: UIViewRepresentable {
    let html: String

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString("""
        <!DOCTYPE html><html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>body{margin:0;padding:0;background:transparent;} img{max-width:100%;height:auto;}</style></head>
        <body>\(html)</body></html>
        """, baseURL: URL(string: AppConfig.siteBaseURL))
    }
}
