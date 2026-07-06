import SwiftUI

struct BrandLogoView: View {
    let brand: String
    var logoURL: String?
    var size: CGFloat = 24

    var body: some View {
        Group {
            if let logoURL, let url = URL(string: logoURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFit()
                    } else {
                        initials
                    }
                }
            } else {
                initials
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var initials: some View {
        Text(String(brand.prefix(2)).uppercased())
            .font(.system(size: size * 0.38, weight: .black))
            .foregroundStyle(AppTheme.stone600)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.stone100)
    }
}
