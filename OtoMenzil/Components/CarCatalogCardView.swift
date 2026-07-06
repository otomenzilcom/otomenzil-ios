import SwiftUI

struct CarCatalogCardView: View {
    let car: CarSummary
    var layout: Layout = .grid
    var identityCompact = false
    var showsFavoriteButton = true
    var brandLogos: [String: String] = [:]
    var isComparing = false
    var isFavorite = false
    var isInGarage = false
    var isLoggedIn = true
    var garageBusy = false
    var garageBusyAction: String?
    var onDetail: (() -> Void)?
    var onCompare: (() -> Void)?
    var onToggleFavorite: (() -> Void)?
    var onToggleGarage: (() -> Void)?
    var onBrandTap: (() -> Void)?

    @State private var favoriteGuestHint = false
    @State private var garageGuestHint = false

    enum Layout {
        case grid
        case list
    }

    var body: some View {
        Group {
            if layout == .list {
                listBody
            } else {
                gridBody
            }
        }
        .background(AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
        .shadow(color: .black.opacity(0.03), radius: 4, y: 1)
        .onChange(of: favoriteGuestHint) { _, active in
            guard active else { return }
            Task {
                try? await Task.sleep(for: .seconds(2.6))
                await MainActor.run { favoriteGuestHint = false }
            }
        }
        .onChange(of: garageGuestHint) { _, active in
            guard active else { return }
            Task {
                try? await Task.sleep(for: .seconds(2.6))
                await MainActor.run { garageGuestHint = false }
            }
        }
    }

    private var gridBody: some View {
        VStack(spacing: 0) {
            imageBlock
                .aspectRatio(4 / 3, contentMode: .fit)
            contentBlock(padding: 16)
        }
    }

    private var listBody: some View {
        HStack(alignment: .top, spacing: 0) {
            imageBlock
                .frame(width: 132)
                .frame(minHeight: 156)
            contentBlock(padding: 12)
        }
    }

    private func contentBlock(padding: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if identityCompact {
                VStack(alignment: .leading, spacing: 6) {
                    CarCardIdentityView(
                        car: car,
                        brandLogos: brandLogos,
                        compact: true,
                        onBrandTap: onBrandTap,
                        onModelTap: { onDetail?() }
                    )
                    if let year = car.year {
                        Text(verbatim: "\(year) Model")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(AppTheme.stone400)
                    }
                }
            } else {
                HStack(alignment: .top) {
                    CarCardIdentityView(
                        car: car,
                        brandLogos: brandLogos,
                        onBrandTap: onBrandTap,
                        onModelTap: { onDetail?() }
                    )
                    Spacer(minLength: 6)
                    if let year = car.year {
                        Text(verbatim: "\(year) Model")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(AppTheme.stone400)
                    }
                }
            }

            CarSpecDeckView(
                rangeKm: car.rangeKm,
                batteryKwh: car.batteryKwh,
                powerHp: car.powerHp,
                accelerationSec: car.accelerationSec
            )

            actionStrip
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actionStrip: some View {
        VStack(spacing: 8) {
            HStack {
                Text("FİYAT")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.stone400)
                    .textCase(.uppercase)
                Spacer()
                CarPriceView(
                    priceTL: car.priceTL,
                    priceForeign: car.priceForeign,
                    trAvailable: car.trAvailable,
                    style: .compact
                )
            }

            HStack(spacing: 8) {
                Button(action: { onDetail?() }) {
                    Text("DETAYLAR")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.stone800)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(AppTheme.stone100)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))
                }
                .buttonStyle(.plain)

                Button(action: { onCompare?() }) {
                    Text(isComparing ? "ÇIKAR" : "KARŞILAŞTIR")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(AppTheme.emerald600)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.buttonRadius)
                                .stroke(isComparing ? AppTheme.emerald250 : Color.clear, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))
                }
                .buttonStyle(.plain)
            }

            WebGarageButton(
                isFavorite: isInGarage,
                variant: .compact,
                guestHint: garageGuestHint,
                busy: garageBusy,
                busyAction: garageBusyAction,
                action: handleGarageTap
            )
        }
        .padding(.top, 4)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppTheme.borderLight)
                .frame(height: 1)
                .offset(y: -8)
        }
    }

    private func handleFavoriteTap() {
        if !isLoggedIn {
            favoriteGuestHint = true
        }
        onToggleFavorite?()
    }

    private func handleGarageTap() {
        if !isLoggedIn {
            garageGuestHint = true
        }
        onToggleGarage?()
    }

    private var imageBlock: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Button(action: { onDetail?() }) {
                    CachedAsyncImage(url: car.heroImageURL) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        AppTheme.stone50
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                }
                .buttonStyle(.plain)

                if (car.rating ?? 0) > 0 {
                    Text("★ \(String(format: "%.1f", car.rating ?? 0)) Puan")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.isDark ? AppTheme.emerald700.opacity(0.92) : AppTheme.stone900)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(AppTheme.emerald500.opacity(0.2), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(10)
                        .allowsHitTesting(false)
                }

                if let bodyType = car.bodyType {
                    VStack {
                        Spacer()
                        HStack {
                            Text(bodyType)
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(AppTheme.isDark ? AppTheme.stone800.opacity(0.92) : AppTheme.stone900.opacity(0.8))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            Spacer()
                        }
                        .padding(10)
                    }
                    .allowsHitTesting(false)
                }

                VStack {
                    HStack {
                        Spacer()
                        if showsFavoriteButton {
                            WebFavoriteOverlayButton(
                                isFavorite: isFavorite,
                                guestHint: favoriteGuestHint,
                                busy: garageBusy && !isInGarage,
                                action: handleFavoriteTap
                            )
                        }
                    }
                    .padding(10)
                    Spacer()
                }
                .zIndex(2)
            }
            .background(AppTheme.stone50)
        }
    }
}
