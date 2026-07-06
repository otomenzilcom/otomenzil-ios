import SwiftUI

struct EngineeringLabSection: View {
    let car: CarDetail

    @State private var temperature: EngineeringLabSimulator.Temperature = .mild
    @State private var route: EngineeringLabSimulator.Route = .combined

    private var values: (rangeKm: Int, consumptionWhPerKm: Int) {
        EngineeringLabSimulator.values(for: car, temperature: temperature, route: route)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("MENZİL TAHMİNİ")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color(hex: 0xEF4444))
                HStack(spacing: 8) {
                    Image(systemName: "signpost.right.fill")
                        .foregroundStyle(AppTheme.emerald500)
                    Text("Gerçek Sürüş Menzili")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                }
                Text("WLTP menzil ve tüketim verilerine dayalı tahmindir; sıcaklık ve güzergah seçimine göre sonuç değişir. Resmi test değeri değildir.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
            .padding(.bottom, 4)
            .overlay(alignment: .bottom) { Divider() }

            VStack(spacing: 16) {
                controlsPanel
                resultsPanel
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var controlsPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("YILLIK SEZONEL SICAKLIK DEĞERİ")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone400)
                HStack(spacing: 10) {
                    tempButton(.cold, title: "SOĞUK HAVA (0°C)", icon: "snowflake", activeColor: Color(hex: 0x3B82F6))
                    tempButton(.mild, title: "ILIMAN HAVA (23°C)", icon: "sun.max.fill", activeColor: Color(hex: 0xF59E0B))
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("YOL GÜZERGAH PROFİLİ")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone400)
                routeButton(.city, title: "Şehir İçi Sıkışık Trafik (Rejenerasyon Yüksek)", subtitle: "Düşük hızlar sayesinde hava direnci en aza iner, motor frenlerinden geri kazanım maksimumdadır.")
                routeButton(.hwy, title: "Kesintisiz Otoyol Sürüşü (Hızlı Parkur)", subtitle: "Yüksek otoban süratlerinde aerodinamik sürtünme katlanır, rejeneratif kazanç düşer.")
                routeButton(.combined, title: "Karma Dinamik Sürüş Değeri (%50 Otoban, %50 Şehir)", subtitle: "Standart WLTP laboratuvar çevrimlerine en yakın karma dinamik simülasyon profili.")
            }
        }
        .padding(14)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.innerRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerRadius))
    }

    private var resultsPanel: some View {
        HStack(spacing: 12) {
            resultCard(
                title: "REAL MENZİL TAHMİNİ",
                value: "\(values.rangeKm)",
                unit: "km",
                progress: min(100, Double(values.rangeKm) / 700 * 100),
                progressColor: AppTheme.emerald500,
                icon: "location.north.circle.fill",
                iconColor: AppTheme.emerald600,
                footnote: temperature == .cold
                    ? "* Soğuk havalarda bataryanın iç direnci artar, kabin ısıtma fazladan enerji çeker."
                    : "* Ilıman bahar havasında kimya akışkanlığı en yüksek kondüsyona varır, menzil zirve yapar."
            )
            resultCard(
                title: "ORTALAMA GÜÇ TÜKETİMİ",
                value: "\(values.consumptionWhPerKm)",
                unit: "Wh/km",
                progress: min(100, Double(values.consumptionWhPerKm) / 300 * 100),
                progressColor: Color(hex: 0xF97316),
                icon: "chart.line.uptrend.xyaxis",
                iconColor: Color(hex: 0xEA580C),
                footnote: "Sürüş tarzı ve klima yükü Wh/km tüketim oranını doğrudan etkiler."
            )
        }
    }

    private func tempButton(_ value: EngineeringLabSimulator.Temperature, title: String, icon: String, activeColor: Color) -> some View {
        Button { temperature = value } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .font(.system(size: 10, weight: .black))
            .foregroundStyle(temperature == value ? activeColor : AppTheme.stone600)
            .frame(maxWidth: .infinity)
            .padding(10)
            .background(temperature == value ? activeColor.opacity(0.12) : AppTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(temperature == value ? activeColor : AppTheme.border, lineWidth: temperature == value ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func routeButton(_ value: EngineeringLabSimulator.Route, title: String, subtitle: String) -> some View {
        Button { route = value } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(route == value ? AppTheme.emerald700 : AppTheme.stone600)
                Text(subtitle)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(AppTheme.stone450)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(route == value ? AppTheme.emerald50 : AppTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(route == value ? AppTheme.emerald500 : AppTheme.border, lineWidth: route == value ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func resultCard(
        title: String,
        value: String,
        unit: String,
        progress: Double,
        progressColor: Color,
        icon: String,
        iconColor: Color,
        footnote: String
    ) -> some View {
        VStack(spacing: 10) {
            Circle()
                .fill(iconColor.opacity(0.12))
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: icon).foregroundStyle(iconColor))

            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.stone800)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(AppTheme.stone100)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.system(size: 28, weight: .black))
                    Text(unit)
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(AppTheme.stone900)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.stone300)
                        Capsule()
                            .fill(progressColor)
                            .frame(width: geo.size.width * progress / 100)
                    }
                }
                .frame(height: 4)
                .padding(.horizontal, 8)
            }

            Text(footnote)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(AppTheme.stone450)
                .multilineTextAlignment(.center)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 180)
        .background(AppTheme.stone50.opacity(0.5))
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }
}
