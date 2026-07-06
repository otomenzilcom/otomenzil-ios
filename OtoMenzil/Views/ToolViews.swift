import SwiftUI

struct ConsumptionCalculationView: View {
    @Bindable var store: AppNavigationStore
    @State private var calcMode: CalcMode = .catalog
    @State private var selectedCarID = ""
    @State private var carSearch = ""
    @State private var manualBrand = "Özel Elektrikli Model"
    @State private var manualBattery = 75.0
    @State private var manualRange = 450.0
    @State private var distanceKm = 100.0
    @State private var tariff: Tariff = .homeLow

    enum CalcMode: String, CaseIterable {
        case catalog = "Katalogdan Seç"
        case manual = "Manuel Giriş"
    }

    enum Tariff: String, CaseIterable {
        case homeLow, homeHigh, publicAC, publicDC

        var label: String {
            switch self {
            case .homeLow: return "Ev Tipi (Düşük Kademe)"
            case .homeHigh: return "Ev Tipi (Yüksek Kademe)"
            case .publicAC: return "Halka Açık AC Şarj"
            case .publicDC: return "Hızlı DC Şarj"
            }
        }

        var price: Double {
            switch self {
            case .homeLow: return 2.30
            case .homeHigh: return 3.40
            case .publicAC: return 7.50
            case .publicDC: return 9.80
            }
        }
    }

    private var filteredCars: [CarSummary] {
        let query = carSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if query.isEmpty { return store.catalogCars }
        return store.catalogCars.filter {
            $0.displayTitle.lowercased().contains(query) || ($0.segment?.lowercased().contains(query) ?? false)
        }
    }

    private var selectedCar: CarSummary? {
        store.catalogCars.first(where: { $0.id == selectedCarID }) ?? store.catalogCars.first
    }

    private var consumptionPer100: Double {
        switch calcMode {
        case .catalog:
            guard let car = selectedCar, let range = car.rangeKm, range > 0, let battery = car.batteryKwh else { return 0 }
            return battery / Double(range) * 100
        case .manual:
            guard manualRange > 0 else { return 0 }
            return manualBattery / manualRange * 100
        }
    }

    private var consumedKwh: Double { consumptionPer100 * distanceKm / 100 }
    private var totalCost: Double { consumedKwh * tariff.price }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                toolHeader(
                    badge: "MENZİL HESAPLAMA",
                    title: "Elektrikli Araç Tüketim ve Şarj Maliyeti",
                    subtitle: "Gerçek yol senaryolarında kWh tüketimi ve TL maliyetini hesaplayın."
                )

                Picker("Mod", selection: $calcMode) {
                    ForEach(CalcMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if calcMode == .catalog {
                    TextField("Araç ara…", text: $carSearch)
                        .padding(12)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Picker("Araç", selection: $selectedCarID) {
                        ForEach(filteredCars) { car in
                            Text(car.displayTitle).tag(car.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .onAppear {
                        if selectedCarID.isEmpty { selectedCarID = store.catalogCars.first?.id ?? "" }
                    }
                } else {
                    inputField("Marka / Model", text: $manualBrand)
                    sliderField("Batarya (kWh)", value: $manualBattery, range: 30 ... 120)
                    sliderField("Menzil (km)", value: $manualRange, range: 200 ... 800)
                }

                sliderField("Mesafe (km)", value: $distanceKm, range: 10 ... 500)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tarife Seçimi")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(AppTheme.stone500)
                    ForEach(Tariff.allCases, id: \.self) { item in
                        Button { tariff = item } label: {
                            HStack {
                                Text(item.label)
                                    .font(.system(size: 12, weight: .bold))
                                Spacer()
                                Text(String(format: "%.2f TL/kWh", item.price))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(AppTheme.stone500)
                                if tariff == item {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.emerald)
                                }
                            }
                            .foregroundStyle(AppTheme.stone850)
                            .padding(12)
                            .background(tariff == item ? AppTheme.emerald50 : AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(tariff == item ? AppTheme.emerald.opacity(0.3) : AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }

                resultCard
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SONUÇ")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            Text(String(format: "%.1f kWh tüketim", consumedKwh))
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(AppTheme.emerald700)
            Text(CarPriceFormatter.formatTL(totalCost))
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text(String(format: "%.2f TL/km · %.1f kWh/100km", distanceKm > 0 ? totalCost / distanceKm : 0, consumptionPer100))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.emerald.opacity(0.25), lineWidth: 2))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func inputField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .heavy))
                .foregroundStyle(AppTheme.stone400)
            TextField(title, text: text)
                .padding(12)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func sliderField(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(AppTheme.stone400)
                Spacer()
                Text(String(format: "%.0f", value.wrappedValue))
                    .font(.system(size: 12, weight: .black))
            }
            Slider(value: value, in: range, step: range.lowerBound >= 100 ? 10 : 1)
                .tint(AppTheme.emerald)
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct TrunkVolumeView: View {
    @Bindable var store: AppNavigationStore
    @State private var bodyFilter = "all"

    private var sortedCars: [CarSummary] {
        store.catalogCars
            .filter { bodyFilter == "all" || ($0.bodyType?.lowercased() == bodyFilter) }
            .sorted { ($0.trunkLiters ?? 0) > ($1.trunkLiters ?? 0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                toolHeader(
                    badge: "BAGAJ HACMİ LİSTESİ",
                    title: "Bagaj Hacmi En Geniş Elektrikli Araçlar",
                    subtitle: "Aile ve yük ihtiyaçlarına göre en geniş bagaj hacmine sahip modelleri karşılaştırın."
                )

                HStack(spacing: 8) {
                    filterChip("Tümü", id: "all", count: store.catalogCars.count)
                    filterChip("SUV", id: "suv", count: store.catalogCars.filter { $0.bodyType?.lowercased() == "suv" }.count)
                    filterChip("Sedan", id: "sedan", count: store.catalogCars.filter { $0.bodyType?.lowercased() == "sedan" }.count)
                }

                if sortedCars.count >= 2 {
                    Button {
                        sortedCars.prefix(3).forEach { store.addToCompare($0) }
                        store.navigate(.compare)
                    } label: {
                        Label("Liderleri Karşılaştır", systemImage: "arrow.left.arrow.right")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.emerald)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }

                let maxTrunk = sortedCars.map { Double($0.trunkLiters ?? 0) }.max() ?? 1
                ForEach(Array(sortedCars.enumerated()), id: \.element.id) { index, car in
                    Button { store.openCarDetail(car) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("#\(index + 1)")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(index < 3 ? AppTheme.emerald : AppTheme.stone450)
                                Text(car.displayTitle)
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(AppTheme.stone900)
                                Spacer()
                                Text("\(car.trunkLiters ?? 0) L")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(AppTheme.emerald700)
                            }
                            GeometryReader { geo in
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(AppTheme.emerald.opacity(0.15))
                                    .frame(width: geo.size.width * CGFloat(Double(car.trunkLiters ?? 0) / maxTrunk))
                            }
                            .frame(height: 8)
                        }
                        .padding(14)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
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

    private func filterChip(_ label: String, id: String, count: Int) -> some View {
        Button { bodyFilter = id } label: {
            Text("\(label) (\(count))")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(bodyFilter == id ? .white : AppTheme.stone650)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(bodyFilter == id ? AppTheme.stone900 : AppTheme.stone50)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

func toolHeader(badge: String, title: String, subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        Text(badge)
            .font(.system(size: 10, weight: .black))
            .foregroundStyle(AppTheme.emerald)
            .tracking(0.8)
        Text(title)
            .font(.system(size: 24, weight: .black))
            .foregroundStyle(AppTheme.stone900)
        Text(subtitle)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(AppTheme.stone500)
    }
    .padding(.bottom, 4)
}
