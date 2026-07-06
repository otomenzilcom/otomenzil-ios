import SwiftUI

struct CarPriceView: View {
    let priceTL: Double?
    let priceForeign: String?
    let trAvailable: Bool?
    var style: Style = .compact

    enum Style {
        case compact
        case detail
    }

    var body: some View {
        if CarPriceFormatter.isAvailableInTurkey(trAvailable) {
            Text(CarPriceFormatter.primaryPriceText(priceTL: priceTL, priceForeign: priceForeign, trAvailable: trAvailable))
                .font(style == .detail ? .system(size: 28, weight: .black) : .system(size: 14, weight: .black))
                .foregroundStyle(AppTheme.emerald)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        } else {
            VStack(alignment: style == .detail ? .leading : .trailing, spacing: 4) {
                Text("TR'de satışta değil")
                    .font(.system(size: style == .detail ? 11 : 9, weight: .semibold))
                    .foregroundStyle(AppTheme.stone600)
                    .padding(.horizontal, style == .detail ? 8 : 6)
                    .padding(.vertical, style == .detail ? 4 : 2)
                    .background(AppTheme.stone100)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Text(CarPriceFormatter.primaryPriceText(priceTL: priceTL, priceForeign: priceForeign, trAvailable: trAvailable))
                    .font(style == .detail ? .system(size: 28, weight: .black) : .system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.stone900)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                if style == .detail, let foreign = priceForeign, !foreign.isEmpty {
                    Text("Yurt dışı liste fiyatı")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone400)
                }
            }
        }
    }
}
