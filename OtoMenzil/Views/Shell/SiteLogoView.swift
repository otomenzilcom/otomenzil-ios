import SwiftUI

struct SiteLogoView: View {
    let logoURL: String?
    let siteName: String?
    var onTap: (() -> Void)?

    var body: some View {
        Button(action: { onTap?() }) {
            if let logoURL, !logoURL.isEmpty, let url = URL(string: logoURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFit()
                    default:
                        fallbackLogo
                    }
                }
                .frame(height: 36)
                .frame(maxWidth: 200, alignment: .leading)
            } else {
                fallbackLogo
            }
        }
        .buttonStyle(.plain)
    }

    private var fallbackLogo: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.emerald500.opacity(0.9))
                .frame(width: 32, height: 32)
                .overlay(
                    Image(systemName: "gauge.with.dots.needle.67percent")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(.white)
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("oto")
                        .font(.web(size: 17, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text("menzil")
                        .font(.web(size: 17, weight: .black))
                        .foregroundStyle(AppTheme.emerald500)
                    Text(".com")
                        .font(.web(size: 12, weight: .black))
                        .foregroundStyle(AppTheme.stone400)
                }
                Text("ELEKTRİKLİ MOBİLİTE")
                    .font(.web(size: 8, weight: .black))
                    .foregroundStyle(AppTheme.stone400)
                    .tracking(1.6)
            }
        }
    }
}
