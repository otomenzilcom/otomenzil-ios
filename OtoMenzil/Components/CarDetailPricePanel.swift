import SwiftUI

struct CarDetailPricePanel: View {
    let car: CarDetail
    var brandPriceListURL: URL?
    var isComparing: Bool
    var isInGarage: Bool
    var onCompare: () -> Void
    var onOpenCompare: () -> Void
    var onToggleGarage: () -> Void
    var onDownloadPDF: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            WebCardAccentBar(color: car.soldInTurkey ? AppTheme.emerald500 : AppTheme.stone300)
            VStack(alignment: .leading, spacing: 12) {
                headerRow

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    CarPriceView(
                        priceTL: car.priceTL,
                        priceForeign: car.priceForeign,
                        trAvailable: car.trAvailable,
                        style: .detail
                    )
                    if car.soldInTurkey, (car.priceTL ?? 0) > 0 {
                        Text("KDV & ÖTV Dahil")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.emerald700)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppTheme.emerald50)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.emerald100))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                compareButton
                garageButton
                pdfButton

                Text("* Bu aracı listenize ekleyerek diğer 2 elektrikli araçla teknik, batarya ömrü, kış menzili ve motor verilerini yan yana karşılaştırabilirsiniz (Maks 3 Araç).")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(AppTheme.stone450)
                    .padding(.top, 4)
                    .overlay(alignment: .top) {
                        Divider().offset(y: -6)
                    }
            }
            .padding(16)
        }
        .background(AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                .stroke(car.soldInTurkey ? AppTheme.emerald500.opacity(0.35) : AppTheme.border, lineWidth: 2)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    @ViewBuilder
    private var headerRow: some View {
        HStack(alignment: .top) {
            Text("TAVSİYE EDİLEN ANAHTAR TESLİM FİYATI")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(AppTheme.stone400)
                .tracking(0.5)
            Spacer(minLength: 8)
            if let brandPriceListURL {
                Link(destination: brandPriceListURL) {
                    HStack(spacing: 4) {
                        Text("YETKİLİ SATICI FİYAT LİSTESİ")
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(AppTheme.emerald50)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.emerald100))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    @ViewBuilder
    private var compareButton: some View {
        if isComparing {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(AppTheme.emerald500)
                        .frame(width: 8, height: 8)
                    Text("✓ KARŞILAŞTIRMA LİSTESİNDE")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(AppTheme.inverseButtonForeground)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.inverseButtonBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))

                Button(action: onOpenCompare) {
                    Text("KARŞILAŞTIRMA EKRANINI AÇ →")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.emerald600)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))
                }
                .buttonStyle(.plain)
            }
        } else {
            Button(action: onCompare) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 16, weight: .bold))
                    Text("ARACI KARŞILAŞTIRMAYA EKLE")
                        .font(.system(size: 11, weight: .black))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.emerald600)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))
            }
            .buttonStyle(.plain)
        }
    }

    private var garageButton: some View {
        Button(action: onToggleGarage) {
            HStack(spacing: 8) {
                Image(systemName: isInGarage ? "heart.fill" : "heart")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isInGarage ? Color(hex: 0xF43F5E) : AppTheme.stone400)
                Text(isInGarage ? "GARAJIMDAN ÇIKAR" : "GARAJA EKLE")
                    .font(.system(size: 11, weight: .black))
            }
            .foregroundStyle(isInGarage ? Color(hex: 0xE11D48) : AppTheme.stone700)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isInGarage ? AppTheme.garageTintBackground : AppTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.buttonRadius)
                    .stroke(isInGarage ? AppTheme.garageTintBorder : AppTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))
        }
        .buttonStyle(.plain)
    }

    private var pdfButton: some View {
        Button(action: onDownloadPDF) {
            HStack(spacing: 8) {
                Image(systemName: "printer.fill")
                    .font(.system(size: 14, weight: .bold))
                Text("KATALOGU PDF İNDİR / SAKLA")
                    .font(.system(size: 11, weight: .black))
            }
            .foregroundStyle(AppTheme.emerald700)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.emerald50)
            .overlay(RoundedRectangle(cornerRadius: AppTheme.buttonRadius).stroke(AppTheme.emerald250))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius))
        }
        .buttonStyle(.plain)
    }
}

struct CarDetailMetricsGrid: View {
    let car: CarDetail

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            metricCard("RESMİ MENZİL", value: car.rangeKm.map { "\($0) km" }, icon: "flame.fill", tint: AppTheme.emerald600, bg: AppTheme.emerald50)
            metricCard("NET BATARYA", value: car.batteryKwh.map { formatBattery($0) }, icon: "battery.100.bolt", tint: AppTheme.sky500, bg: AppTheme.sky50)
            metricCard("MOTOR GÜCÜ", value: car.powerHp.map { "\($0) HP" }, icon: "bolt.fill", tint: AppTheme.amber800, bg: AppTheme.amber50)
            metricCard("HIZLI ŞARJ HIZI", value: car.chargingMin.map { "\($0) dk" }, icon: "slider.horizontal.3", tint: Color(hex: 0xA855F7), bg: Color(hex: 0xFAF5FF))
        }
    }

    private func metricCard(_ title: String, value: String?, icon: String, tint: Color, bg: Color) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 10)
                .fill(bg)
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(tint)
                )
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.2)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(AppTheme.stone400)
                Text(value ?? "—")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func formatBattery(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(value)) kWh" : String(format: "%.1f kWh", value)
    }
}
