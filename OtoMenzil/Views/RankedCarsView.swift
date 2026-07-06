import SwiftUI

struct RankedCarsView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    let mode: AppViewID

    @State private var visibleCount = 10
    @State private var trFilter = "all"
    @State private var priceFilter = "all"

    private struct PageConfig {
        let badge: String
        let title: String
        let description: String
        let gradient: [Color]
        let metricLabel: String
        let secondaryLabel: String
        let icon: String
    }

    private var config: PageConfig {
        switch mode {
        case .bestCars:
            return .init(
                badge: "Editör & Kullanıcı Puanı",
                title: "En İyi Elektrikli Araçlar",
                description: "Kullanıcı puanı, editör değerlendirmesi ve platform popülerliğine göre sıralanan en iyi elektrikli modeller.",
                gradient: [Color(hex: 0xD97706), Color(hex: 0xEA580C), AppTheme.stone950],
                metricLabel: "Genel Puan",
                secondaryLabel: "Menzil",
                icon: "trophy.fill"
            )
        case .longestRange:
            return .init(
                badge: "WLTP Menzil Sıralaması",
                title: "En Uzun Menzilli Elektrikli Araçlar",
                description: "WLTP menzil değerine göre en uzun yol kat edebilen elektrikli araçlar.",
                gradient: [AppTheme.emerald600, Color(hex: 0x0D9488), AppTheme.stone950],
                metricLabel: "WLTP Menzil",
                secondaryLabel: "Batarya",
                icon: "battery.100.bolt"
            )
        case .lowestConsumption:
            return .init(
                badge: "Enerji Verimliliği",
                title: "En Az Yakan Elektrikli Araçlar",
                description: "Batarya kapasitesi ve menzile göre hesaplanan ortalama tüketim (kWh/100 km) en düşük modeller.",
                gradient: [Color(hex: 0x0284C7), Color(hex: 0x2563EB), AppTheme.stone950],
                metricLabel: "Ort. Tüketim",
                secondaryLabel: "Menzil",
                icon: "gauge.with.dots.needle.67percent"
            )
        case .trunk:
            return .init(
                badge: "Bagaj Hacmi Sıralaması",
                title: "Bagaj Hacmi En Geniş Elektrikli Araçlar",
                description: "Katalog verilerine göre bagaj hacmi (litre) en yüksek elektrikli modeller. Aile kullanımı, yük taşıma ve frunk avantajı için güncel sıralama.",
                gradient: [Color(hex: 0x7C3AED), Color(hex: 0x9333EA), AppTheme.stone950],
                metricLabel: "Bagaj Hacmi",
                secondaryLabel: "Gövde",
                icon: "square.stack.3d.up.fill"
            )
        default:
            return .init(badge: "Sıralama", title: "Sıralama", description: "", gradient: [AppTheme.emerald600, AppTheme.stone950], metricLabel: "", secondaryLabel: "", icon: "star.fill")
        }
    }

    private var sortedCars: [CarSummary] {
        store.catalogCars
            .filter { matchesFilters($0) }
            .filter { mode != .lowestConsumption || consumption($0) < 999 }
            .filter { mode != .trunk || (($0.trunkLiters ?? 0) > 0) }
            .sorted { a, b in
                if mode == .lowestConsumption {
                    return metricValue(a) < metricValue(b)
                }
                return metricValue(a) > metricValue(b)
            }
    }

    private var leaders: [CarSummary] { Array(sortedCars.prefix(3)) }
    private var visibleCars: [CarSummary] { Array(sortedCars.prefix(visibleCount)) }
    private var maxMetric: Double {
        guard let first = sortedCars.first else { return 0 }
        return metricValue(first)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero
                filterBar
                if sortedCars.count >= 3 { podiumSection }
                rankingSection
                if visibleCount < sortedCars.count {
                    Button {
                        visibleCount = min(visibleCount + 10, sortedCars.count)
                    } label: {
                        Text("DAHA FAZLA GÖSTER (\(sortedCars.count - visibleCount))")
                            .font(.web(size: 11, weight: .black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.stone950)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
    }

    private var hero: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: AppTheme.cardRadius)
                .fill(LinearGradient(colors: config.gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(alignment: .leading, spacing: 8) {
                Label(config.badge.uppercased(), systemImage: config.icon)
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(.white.opacity(0.9))
                Text(config.title)
                    .font(.web(size: 24, weight: .black))
                    .foregroundStyle(.white)
                Text(config.description)
                    .font(.web(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                Text("\(sortedCars.count) model · Güncel katalog verisi")
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(20)
        }
    }

    private var filterBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            filterRow(title: "Satış", selection: $trFilter, options: [
                ("all", "Hepsi"), ("tr", "TR'de Satışta"), ("foreign", "TR'de Satışta Değil"),
            ])
            filterRow(title: "Fiyat", selection: $priceFilter, options: [
                ("all", "Hepsi"), ("known", "Fiyatlı"), ("unknown", "Fiyatsız"),
            ])
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func filterRow(title: String, selection: Binding<String>, options: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone450)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(options, id: \.0) { value, label in
                        Button { selection.wrappedValue = value } label: {
                            Text(label.uppercased())
                                .font(.web(size: 10, weight: .black))
                                .foregroundStyle(selection.wrappedValue == value ? .white : AppTheme.stone650)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(selection.wrappedValue == value ? AppTheme.stone950 : AppTheme.cardBackground)
                                .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var podiumSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("İLK 3", systemImage: "star.fill")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(Color(hex: 0xF59E0B))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(leaders.enumerated()), id: \.element.id) { index, car in
                        podiumCard(car: car, rank: index + 1)
                    }
                }
            }
        }
    }

    private func podiumCard(car: CarSummary, rank: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topLeading) {
                AsyncImage(url: car.heroImageURL) { phase in
                    if case .success(let image) = phase { image.resizable().scaledToFill() }
                    else { AppTheme.stone100 }
                }
                .frame(width: 220, height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                Text("#\(rank)")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(rank == 1 ? Color(hex: 0x92400E) : AppTheme.stone800)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(rank == 1 ? Color(hex: 0xFBBF24) : AppTheme.stone300)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(8)
            }
            Text(car.displayTitle)
                .font(.web(size: 13, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .lineLimit(2)
            HStack(spacing: 8) {
                metricBox(config.metricLabel, value: primaryMetric(car))
                metricBox(config.secondaryLabel, value: secondaryMetric(car), emerald: false)
            }
            HStack(spacing: 8) {
                Button { store.openCarDetail(car) } label: {
                    Text("DETAY")
                        .font(.web(size: 10, weight: .black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(AppTheme.stone100)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                Button { store.toggleCompare(car) } label: {
                    Text("KARŞILAŞTIR")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(AppTheme.stone950)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .frame(width: 244)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var rankingSection: some View {
        VStack(spacing: 0) {
            HStack {
                Label("TAM SIRALAMA", systemImage: "sparkles")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Spacer()
                Text("\(sortedCars.count) model")
                    .font(.web(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.stone500)
            }
            .padding(14)
            .background(AppTheme.stone50.opacity(0.8))
            .overlay(alignment: .bottom) { Rectangle().fill(AppTheme.border).frame(height: 1) }

            ForEach(Array(visibleCars.enumerated()), id: \.element.id) { index, car in
                rankedRow(index: index + 1, car: car)
                if car.id != visibleCars.last?.id {
                    Rectangle().fill(AppTheme.borderLight).frame(height: 1)
                }
            }
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func rankedRow(index: Int, car: CarSummary) -> some View {
        Button { store.openCarDetail(car) } label: {
            HStack(spacing: 12) {
                Text("#\(index)")
                    .font(.web(size: 13, weight: .black))
                    .foregroundStyle(AppTheme.emerald600)
                    .frame(width: 32)
                AsyncImage(url: car.heroImageURL) { phase in
                    if case .success(let image) = phase { image.resizable().scaledToFill() }
                    else { AppTheme.stone100 }
                }
                .frame(width: 72, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 6) {
                    Text(car.displayTitle)
                        .font(.web(size: 13, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .lineLimit(1)
                    HStack {
                        Text(primaryMetric(car))
                            .font(.web(size: 11, weight: .black))
                            .foregroundStyle(AppTheme.emerald700)
                        Text(secondaryMetric(car))
                            .font(.web(size: 10, weight: .bold))
                            .foregroundStyle(AppTheme.stone500)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(AppTheme.stone100).frame(height: 6)
                            Capsule()
                                .fill(AppTheme.emerald500)
                                .frame(width: max(8, geo.size.width * barPercent(car)), height: 6)
                        }
                    }
                    .frame(height: 6)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
        }
        .buttonStyle(.plain)
    }

    private func metricBox(_ label: String, value: String, emerald: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.web(size: 8, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Text(value)
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(emerald ? AppTheme.emerald700 : AppTheme.stone800)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(emerald ? AppTheme.emerald50 : AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(emerald ? AppTheme.emerald100 : AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func matchesFilters(_ car: CarSummary) -> Bool {
        switch trFilter {
        case "tr": if car.trAvailable == false { return false }
        case "foreign": if car.trAvailable != false { return false }
        default: break
        }
        switch priceFilter {
        case "known": if (car.priceTL ?? 0) <= 0 { return false }
        case "unknown": if (car.priceTL ?? 0) > 0 { return false }
        default: break
        }
        return true
    }

    private func metricValue(_ car: CarSummary) -> Double {
        switch mode {
        case .bestCars: return (car.rating ?? 0) * 2 + Double(car.popularity ?? 0)
        case .longestRange: return Double(car.rangeKm ?? 0)
        case .lowestConsumption: return consumption(car)
        case .trunk: return Double(car.trunkLiters ?? 0)
        default: return 0
        }
    }

    private func primaryMetric(_ car: CarSummary) -> String {
        switch mode {
        case .bestCars: return String(format: "%.1f ★", car.rating ?? 0)
        case .longestRange: return "\(car.rangeKm ?? 0) km"
        case .lowestConsumption: return String(format: "%.1f kWh/100km", consumption(car))
        case .trunk: return "\(car.trunkLiters ?? 0) L"
        default: return ""
        }
    }

    private func secondaryMetric(_ car: CarSummary) -> String {
        switch mode {
        case .bestCars: return "\(car.rangeKm ?? 0) km"
        case .longestRange:
            if let battery = car.batteryKwh {
                return battery.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(battery)) kWh" : String(format: "%.1f kWh", battery)
            }
            return "—"
        case .lowestConsumption: return "\(car.rangeKm ?? 0) km"
        case .trunk: return car.bodyType ?? "—"
        default: return ""
        }
    }

    private func barPercent(_ car: CarSummary) -> CGFloat {
        guard maxMetric > 0 else { return 0 }
        if mode == .lowestConsumption {
            let value = consumption(car)
            return CGFloat(max(0.08, maxMetric / max(value, 0.1)))
        }
        return CGFloat(metricValue(car) / maxMetric)
    }

    private func consumption(_ car: CarSummary) -> Double {
        guard let range = car.rangeKm, range > 0, let battery = car.batteryKwh else { return 999 }
        return (battery / Double(range)) * 100
    }
}
