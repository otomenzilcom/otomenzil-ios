import SwiftUI
import WebKit

struct HTMLContentView: UIViewRepresentable {
    enum ProseStyle {
        case article
        case legal
    }

    let html: String
    let isDarkMode: Bool
    @Binding var contentHeight: CGFloat
    var scrollToHeadingId: String?
    var onHeadingOffset: ((CGFloat) -> Void)?
    var proseStyle: ProseStyle = .article

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "heightChanged")
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.navigationDelegate = context.coordinator
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if let headingId = scrollToHeadingId, !headingId.isEmpty {
            context.coordinator.pendingHeadingId = headingId
            context.coordinator.scrollToHeading(headingId, in: webView)
        }

        let signature = "\(isDarkMode)-\(proseStyle)-\(html.hashValue)"
        guard context.coordinator.loadedSignature != signature else { return }
        context.coordinator.loadedSignature = signature
        webView.loadHTMLString(wrappedHTML, baseURL: URL(string: AppConfig.siteBaseURL))
    }

    private var wrappedHTML: String {
        let textColor = isDarkMode ? "#E7E5E4" : "#44403C"
        let headingColor = isDarkMode ? "#F5F5F4" : "#1C1917"
        let mutedColor = isDarkMode ? "#A8A29E" : "#57534E"
        let tableBg = isDarkMode ? "#1A1D22" : "#FFFFFF"
        let tableHeadBg = isDarkMode ? "#064E3B" : "#ECFDF5"
        let tableHeadColor = isDarkMode ? "#A7F3D0" : "#166534"
        let tableBorder = isDarkMode ? "#2F3540" : "#E7E5E4"
        let tableStripe = isDarkMode ? "#22262C" : "#FAFAF9"
        let blockquoteBg = isDarkMode ? "#22262C" : "#FAFAF9"
        let h2Bg = isDarkMode ? "#22262C" : "#FAFAF9"
        let linkColor = isDarkMode ? "#34D399" : "#059669"

        let h2Style: String
        let blockquoteStyle: String
        if proseStyle == .legal {
            h2Style = "font-size: 1.05rem; margin: 2rem 0 0.85rem; padding-bottom: 0.5rem; border-bottom: 1px solid \(isDarkMode ? "#2F3540" : "#E7E5E4"); color: \(headingColor); scroll-margin-top: 96px;"
            blockquoteStyle = "margin: 1.25rem 0; padding: 0.85rem 1rem; border-left: 3px solid \(linkColor); background: linear-gradient(90deg, \(isDarkMode ? "#022C22" : "#ECFDF5"), transparent); border-radius: 0 0.75rem 0.75rem 0; color: \(mutedColor);"
        } else {
            h2Style = "font-size: 1.25rem; margin: 1.75rem 0 0.85rem; padding: 0.65rem 1rem; background: \(h2Bg); border-left: 4px solid \(linkColor); border-radius: 0 1rem 1rem 0; color: \(headingColor); scroll-margin-top: 96px;"
            blockquoteStyle = "margin: 1rem 0; padding: 0.75rem 1rem; border-left: 4px solid \(tableBorder); background: \(blockquoteBg); border-radius: 0 12px 12px 0; color: \(mutedColor);"
        }

        return """
        <!DOCTYPE html>
        <html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
        <meta name="color-scheme" content="\(isDarkMode ? "dark" : "light")">
        <style>
        @font-face { font-family: 'Outfit'; src: local('Outfit'); }
        html, body { overflow-x: hidden; max-width: 100%; }
        body {
          font-family: 'Outfit', -apple-system, BlinkMacSystemFont, sans-serif;
          color: \(textColor); font-size: 14px; line-height: 1.65; margin: 0; padding: 0;
          background: transparent; word-wrap: break-word;
        }
        img, video, iframe, embed, object { max-width: 100% !important; height: auto !important; display: block; margin: 12px auto; border-radius: 12px; box-sizing: border-box; }
        figure, .wp-block-image, .wp-caption { max-width: 100% !important; margin: 12px 0; }
        figure img { width: 100% !important; object-fit: contain; }
        table { width: 100% !important; max-width: 100% !important; border-collapse: separate; border-spacing: 0; display: block; overflow-x: auto; font-size: 13px; border: 1px solid \(tableBorder); border-radius: 14px; background: \(tableBg); box-shadow: 0 1px 3px rgba(0,0,0,0.04); }
        thead { background: \(tableHeadBg); }
        th { border-bottom: 1px solid \(tableBorder); padding: 11px 14px; text-align: left; font-size: 11px; font-weight: 800; text-transform: uppercase; letter-spacing: 0.04em; color: \(tableHeadColor); }
        td { border-bottom: 1px solid \(tableBorder); padding: 10px 14px; word-break: break-word; color: \(textColor); vertical-align: top; }
        tbody tr:last-child td { border-bottom: none; }
        tbody tr:nth-child(even) { background: \(tableStripe); }
        pre, code { white-space: pre-wrap; word-break: break-word; max-width: 100%; overflow-x: auto; color: \(textColor); }
        h1 { font-size: 1.5rem; margin: 2rem 0 1rem; padding-bottom: 0.5rem; border-bottom: 2px solid \(linkColor); color: \(headingColor); scroll-margin-top: 96px; }
        h2 { \(h2Style) }
        h3 { font-size: \(proseStyle == .legal ? "0.95rem" : "1.05rem"); margin: 1.35rem 0 0.65rem; color: \(headingColor); scroll-margin-top: 96px; }
        h4 { font-size: 0.95rem; margin: 1rem 0 0.5rem; color: \(mutedColor); scroll-margin-top: 96px; }
        ul, ol { margin: 0.85rem 0 1rem; padding-left: 1.35rem; }
        li { margin: 0.35rem 0; }
        li::marker { color: \(linkColor); }
        blockquote { \(blockquoteStyle) }
        strong, b { color: \(headingColor); font-weight: 800; }
        a { color: \(linkColor); font-weight: 600; text-decoration: underline; text-underline-offset: 3px; }
        p, ul, ol, blockquote { margin: 0 0 1em; max-width: 100%; }
        .alignwide, .alignfull, .size-full, .size-large { max-width: 100% !important; width: 100% !important; }
        </style>
        <script>
        function reportHeight() {
          const h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
          window.webkit.messageHandlers.heightChanged.postMessage(h);
        }
        window.addEventListener('load', reportHeight);
        document.querySelectorAll('img').forEach(img => {
          img.addEventListener('load', reportHeight);
          img.addEventListener('error', reportHeight);
        });
        setTimeout(reportHeight, 400);
        setTimeout(reportHeight, 1200);
        </script>
        </head><body>\(html)</body></html>
        """
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var parent: HTMLContentView
        var loadedSignature: String?
        var pendingHeadingId: String?

        init(parent: HTMLContentView) {
            self.parent = parent
        }

        func scrollToHeading(_ id: String, in webView: WKWebView) {
            let escaped = id
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "'", with: "\\'")
            let script = """
            (function() {
              var el = document.getElementById('\(escaped)');
              if (!el) return -1;
              var y = 0;
              var node = el;
              while (node) {
                y += node.offsetTop || 0;
                node = node.offsetParent;
              }
              return y;
            })();
            """
            webView.evaluateJavaScript(script) { result, _ in
                guard let offset = result as? Double, offset >= 0 else { return }
                DispatchQueue.main.async {
                    self.parent.onHeadingOffset?(CGFloat(offset))
                }
            }
        }

        func retryPendingHeadingScroll(in webView: WKWebView) {
            guard let headingId = parent.scrollToHeadingId else { return }
            scrollToHeading(headingId, in: webView)
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "heightChanged", let height = message.body as? Double, height > 0 {
                publishHeight(CGFloat(height) + 12)
            }
        }

        private var pendingHeightTask: Task<Void, Never>?

        private func publishHeight(_ height: CGFloat) {
            pendingHeightTask?.cancel()
            pendingHeightTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(80))
                guard !Task.isCancelled else { return }
                if abs(self.parent.contentHeight - height) > 1 {
                    self.parent.contentHeight = height
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.evaluateJavaScript("Math.max(document.body.scrollHeight, document.documentElement.scrollHeight)") { result, _ in
                if let height = result as? Double, height > 0 {
                    DispatchQueue.main.async {
                        self.publishHeight(CGFloat(height) + 12)
                    }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                if let headingId = self.pendingHeadingId ?? self.parent.scrollToHeadingId {
                    self.scrollToHeading(headingId, in: webView)
                }
            }
        }
    }
}

struct ShellBackBar: View {
    let title: String
    let action: () -> Void

    var body: some View {
        HStack {
            Button(action: action) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                        .font(.web(size: 12, weight: .black))
                    Text(title)
                        .font(.web(size: 11, weight: .black))
                }
                .foregroundStyle(AppTheme.stone650)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(AppTheme.pageBackground)
    }
}
