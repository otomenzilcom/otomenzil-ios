import SwiftUI

struct CarCardIdentityView: View {
    let car: CarSummary
    var brandLogos: [String: String] = [:]
    var compact = false
    var onBrandTap: (() -> Void)?
    var onModelTap: (() -> Void)?

    var body: some View {
        if compact {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Button(action: { onBrandTap?() }) {
                        BrandLogoView(brand: car.brand, logoURL: brandLogos[car.brand], size: 20)
                    }
                    .buttonStyle(.plain)

                    Button(action: { onBrandTap?() }) {
                        Text(car.brand.uppercased())
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(AppTheme.emerald)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: { onModelTap?() }) {
                    Text(car.model)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
        } else {
            standardLayout
        }
    }

    private var standardLayout: some View {
        HStack(spacing: 6) {
            Button(action: { onBrandTap?() }) {
                BrandLogoView(brand: car.brand, logoURL: brandLogos[car.brand], size: 22)
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Button(action: { onBrandTap?() }) {
                    Text(car.brand.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(AppTheme.emerald)
                }
                .buttonStyle(.plain)

                Text("·")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.stone300)

                Button(action: { onModelTap?() }) {
                    Text(car.model)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
