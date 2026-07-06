import SwiftUI

struct OtvExemptionView: View {
    @Bindable var store: AppNavigationStore
    @State private var usageMode = 0

    private var processedCars: [(car: CarSummary, rate: Int, eligible: Bool, exemptPrice: Double?)] {
        store.catalogCars
            .filter { $0.trAvailable != false }
            .filter { ($0.priceTL ?? 0) > 0 }
            .filter { usageMode == 0 ? OtvCalculator.meetsLocalProduction(brand: $0.brand, model: $0.model) : true }
            .map { car in
                let analysis = OtvCalculator.estimateMatrahAndRate(
                    retailPrice: car.priceTL ?? 0,
                    powerHp: car.powerHp ?? 0
                )
                let passesLimit = (car.priceTL ?? 0) <= OtvCalculator.disabledExemptionLimit2026
                let eligible = usageMode == 0 ? passesLimit : analysis.otvRate == 25
                let exemptPrice = usageMode == 0
                    ? (car.priceTL ?? 0) / (1 + Double(analysis.otvRate) / 100)
                    : nil
                return (car, analysis.otvRate, eligible, exemptPrice)
            }
            .sorted { lhs, rhs in
                if lhs.eligible != rhs.eligible { return lhs.eligible && !rhs.eligible }
                if usageMode == 1, lhs.rate != rhs.rate { return lhs.rate < rhs.rate }
                return (lhs.car.priceTL ?? 0) < (rhs.car.priceTL ?? 0)
            }
    }

    private var eligibleCount: Int {
        processedCars.filter(\.eligible).count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard
                modePickerCard
                summaryBar
                ForEach(processedCars, id: \.car.id) { item in
                    Button { store.openCarDetail(item.car) } label: {
                        carCard(item)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(AppTheme.pageBackground)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Mart 2026 · Güncel Mevzuat", systemImage: "building.columns.fill")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.emerald700)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.emerald50)
                .overlay(Capsule().stroke(AppTheme.emerald100))
                .clipShape(Capsule())

            Text("Elektrikli Araçlar ÖTV Rehberi")
                .font(.web(size: 28, weight: .black))
                .foregroundStyle(AppTheme.stone900)

            Text("2026 ÖTV düzenlemesi kapsamında engelli muafiyeti ve indirimli dilim senaryolarını Türkiye satıştaki modeller üzerinden inceleyin.")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone600)
                .fixedSize(horizontal: false, vertical: true)

            Text("Engelli muafiyeti limiti (vergiler dahil): \(formatPrice(OtvCalculator.disabledExemptionLimit2026))")
                .font(.web(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.stone500)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(AppTheme.cardBackground)
        .overlay(alignment: .leading) {
            Rectangle().fill(AppTheme.emerald500).frame(width: 3)
        }
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var modePickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GÖRÜNÜM")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            HStack(spacing: 8) {
                modeButton("Engelli Muafiyeti", index: 0)
                modeButton("ÖTV İndirim Dilimi", index: 1)
            }
            if usageMode == 0 {
                conditionList([
                    "Fiyat limiti: \(formatPrice(OtvCalculator.disabledExemptionLimit2026)) ve altı",
                    "Yerli üretim kriteri (%40 yerli katkı)",
                    "10 yıl satış kısıtı ve kullanım şartları geçerlidir",
                ])
            } else {
                Text("Matrah eşiği \(formatPrice(OtvCalculator.matrahThreshold2026)). Motor gücü ve matraha göre %25–%75 arası ÖTV dilimleri uygulanır.")
                    .font(.web(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.stone600)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var summaryBar: some View {
        HStack {
            Text(usageMode == 0
                ? "\(eligibleCount) model muafiyet limitine uygun."
                : "\(eligibleCount) model %25 diliminde.")
                .font(.web(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.stone600)
            Spacer()
            Text("\(processedCars.count) kayıt")
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone450)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func carCard(_ item: (car: CarSummary, rate: Int, eligible: Bool, exemptPrice: Double?)) -> some View {
        HStack(spacing: 0) {
            AsyncImage(url: item.car.heroImageURL) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFill()
                default: AppTheme.stone100
                }
            }
            .frame(width: 120, height: 120)
            .clipped()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("ÖTV %\(item.rate)")
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.stone950)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Spacer()
                    Text(item.eligible ? (usageMode == 0 ? "UYGUN" : "%25 DİLİM") : "ŞARTLI")
                        .font(.web(size: 9, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(item.eligible ? AppTheme.emerald600 : AppTheme.stone500)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Text(item.car.displayTitle)
                    .font(.web(size: 14, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                    .lineLimit(2)

                if let price = item.car.priceTL {
                    Text(formatPrice(price))
                        .font(.web(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.emerald700)
                }

                if let exempt = item.exemptPrice, usageMode == 0 {
                    Text("Tahmini muaf fiyat: \(formatPrice(exempt))")
                        .font(.web(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.stone500)
                }
            }
            .padding(12)
        }
        .background(AppTheme.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(item.eligible ? AppTheme.emerald600.opacity(0.5) : AppTheme.border, lineWidth: item.eligible ? 1.5 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func modeButton(_ title: String, index: Int) -> some View {
        Button { usageMode = index } label: {
            Text(title.uppercased())
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(usageMode == index ? AppTheme.emerald700 : AppTheme.stone500)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(usageMode == index ? AppTheme.emerald50 : AppTheme.stone50)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(usageMode == index ? AppTheme.emerald600 : AppTheme.border, lineWidth: usageMode == index ? 2 : 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func conditionList(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.emerald500)
                    Text(item)
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone600)
                }
            }
        }
    }

    private func formatPrice(_ value: Double) -> String {
        CarPriceFormatter.formatTL(value)
    }
}
