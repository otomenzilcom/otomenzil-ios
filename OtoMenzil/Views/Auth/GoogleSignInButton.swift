import SwiftUI
import WebKit

struct GoogleSignInRow: View {
    let clientId: String
    let mode: String
    var onCredential: (String) -> Void

    @State private var showSheet = false

    var body: some View {
        Button { showSheet = true } label: {
            HStack(spacing: 12) {
                GoogleLogoMark(size: 20)
                Text(mode == "signup" ? "Google ile kaydol" : "Google ile giriş yap")
                    .font(.web(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.stone700)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showSheet) {
            GoogleSignInSheet(clientId: clientId, mode: mode) { credential in
                showSheet = false
                onCredential(credential)
            }
        }
    }
}

struct GoogleLogoMark: View {
    var size: CGFloat = 18

    var body: some View {
        ZStack {
            Circle().trim(from: 0.70, to: 1.0)
                .stroke(Color(hex: 0xEA4335), style: StrokeStyle(lineWidth: size * 0.2, lineCap: .butt))
                .rotationEffect(.degrees(-90))
            Circle().trim(from: 0.45, to: 0.70)
                .stroke(Color(hex: 0xFBBC05), style: StrokeStyle(lineWidth: size * 0.2, lineCap: .butt))
                .rotationEffect(.degrees(-90))
            Circle().trim(from: 0.20, to: 0.45)
                .stroke(Color(hex: 0x34A853), style: StrokeStyle(lineWidth: size * 0.2, lineCap: .butt))
                .rotationEffect(.degrees(-90))
            Circle().trim(from: 0.0, to: 0.20)
                .stroke(Color(hex: 0x4285F4), style: StrokeStyle(lineWidth: size * 0.2, lineCap: .butt))
                .rotationEffect(.degrees(-90))
            RoundedRectangle(cornerRadius: 1)
                .fill(Color(hex: 0x4285F4))
                .frame(width: size * 0.44, height: size * 0.2)
                .offset(x: size * 0.1)
            RoundedRectangle(cornerRadius: 1)
                .fill(Color(hex: 0x4285F4))
                .frame(width: size * 0.2, height: size * 0.28)
                .offset(x: size * 0.1, y: -size * 0.04)
        }
        .frame(width: size, height: size)
    }
}

struct GoogleSignInSheet: View {
    let clientId: String
    let mode: String
    var onCredential: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GoogleSignInWebView(clientId: clientId, mode: mode, onCredential: onCredential)
                .navigationTitle(mode == "signup" ? "Google ile Kaydol" : "Google ile Giriş")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

private struct GoogleSignInWebView: UIViewRepresentable {
    let clientId: String
    let mode: String
    var onCredential: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCredential: onCredential)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "googleAuth")
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        context.coordinator.load(in: webView, clientId: clientId, mode: mode)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var onCredential: (String) -> Void

        init(onCredential: @escaping (String) -> Void) {
            self.onCredential = onCredential
        }

        func load(in webView: WKWebView, clientId: String, mode: String) {
            let text = mode == "signup" ? "signup_with" : "signin_with"
            let html = """
            <!DOCTYPE html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
            <script src="https://accounts.google.com/gsi/client" async defer></script>
            <style>
            html, body { margin: 0; padding: 24px 16px; font-family: -apple-system, sans-serif; background: #fff; }
            #btn { width: 100%; min-height: 48px; display: flex; justify-content: center; align-items: center; }
            p { color: #78716c; font-size: 13px; text-align: center; margin-bottom: 20px; }
            </style></head><body>
            <p>Devam etmek için Google hesabınızı seçin.</p>
            <div id="btn"></div>
            <script>
            function initGoogle() {
              if (!window.google?.accounts?.id) { setTimeout(initGoogle, 200); return; }
              const width = Math.min(360, Math.floor(document.body.clientWidth - 32));
              google.accounts.id.initialize({
                client_id: '\(clientId)',
                callback: (resp) => {
                  if (resp.credential) {
                    window.webkit.messageHandlers.googleAuth.postMessage(resp.credential);
                  }
                },
                auto_select: false,
                cancel_on_tap_outside: true
              });
              google.accounts.id.renderButton(document.getElementById('btn'), {
                type: 'standard',
                theme: 'outline',
                size: 'large',
                text: '\(text)',
                shape: 'rectangular',
                logo_alignment: 'left',
                width: width,
                locale: 'tr'
              });
            }
            window.onload = initGoogle;
            </script></body></html>
            """
            webView.loadHTMLString(html, baseURL: URL(string: "https://www.otomenzil.com"))
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "googleAuth", let credential = message.body as? String {
                onCredential(credential)
            }
        }
    }
}
