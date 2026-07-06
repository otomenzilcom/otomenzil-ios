import SwiftUI

struct MtvCalculationView: View {
    @Bindable var store: AppNavigationStore

    @State private var inputMode: InputMode = .catalog
    @State private var selectedCarID = ""
    @State private var motorPowerKw = 160.0
    @State private var taxBase = 1_500_000.0
    @State private var registrationYear = MtvCalculator.referenceYear
    @State private var modelYear = MtvCalculator.referenceYear
    @State private var calculated = false

    enum InputMode: String, CaseIterable {
        case catalog = "Listeden Seç"
        case manual = "Manuel Gir"
    }

    private var catalogCars: [CarSummary] {
        store.catalogCars
            .filter { $0.trAvailable != false && ($0.priceTL ?? 0) > 0 }
            .sorted { $0.brand.localizedCompare($1.brand) == .orderedAscending }
    }

    private var selectedCar: CarSummary? {
        catalogCars.first { $0.id == selectedCarID }
    }

    private var result: MtvCalculationResult? {
        guard calculated else { return nil }
        return MtvCalculator.calculate(
            motorPowerKw: motorPowerKw,
            modelYear: modelYear,
            taxBaseTry: taxBase,
            registrationYear: registrationYear
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard
                formCard
                resultCard
                guideSection
                footerLinks
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
        .onAppear {
            if selectedCarID.isEmpty, let first = catalogCars.first {
                applyCar(first)
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Rectangle()
                    .fill(AppTheme.emerald600)
                    .frame(width: 6)
                    .clipShape(RoundedRectangle(cornerRadius: 3))

                VStack(alignment: .leading, spacing: 8) {
                    Label("\(MtvCalculator.referenceYear) Resmi Tarife", systemImage: "building.columns.fill")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.emerald700)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppTheme.emerald50)
                        .overlay(Capsule().stroke(AppTheme.emerald100))
                        .clipShape(Capsule())

                    Text("Elektrikli Araç MTV Hesaplama")
                        .font(.web(size: 24, weight: .black))
                        .foregroundStyle(AppTheme.stone900)

                    Text("Motor gücü (kW), model yılı ve matrah bilgisiyle yıllık Motorlu Taşıtlar Vergisi tutarını hesaplayın. Elektrikli otomobiller benzer segment benzinli araca göre yaklaşık %25 oranında vergilendirilir.")
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 12) {
                Image(systemName: "turkishlirasign.circle.fill")
                    .font(.web(size: 28, weight: .bold))
                    .foregroundStyle(AppTheme.emerald600)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ÖDEME")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.stone400)
                    Text("Ocak + Temmuz (2 taksit)")
                        .font(.web(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.stone900)
                }
                Spacer()
            }
            .padding(14)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(18)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Hesaplama Formu", systemImage: "function")
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .padding(.bottom, 4)

            HStack(spacing: 8) {
                ForEach(InputMode.allCases, id: \.self) { mode in
                    Button {
                        inputMode = mode
                        calculated = false
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: mode == .catalog ? "list.bullet.rectangle" : "pencil.line")
                            Text(mode.rawValue.uppercased())
                        }
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(inputMode == mode ? .white : AppTheme.stone650)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(inputMode == mode ? AppTheme.stone950 : AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(inputMode == mode ? AppTheme.stone950 : AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            if inputMode == .catalog {
                WebFilterField(
                    title: "Araç modeli",
                    selection: $selectedCarID,
                    options: catalogCars.map { ($0.id, "\($0.brand) \($0.model) (\($0.year.map(String.init) ?? "—"))") }
                )
                .onChange(of: selectedCarID) { _, newValue in
                    if let car = catalogCars.first(where: { $0.id == newValue }) {
                        applyCar(car)
                    }
                }
                if let selectedCar {
                    Text("\(formatKw(selectedCar)) kW · Tahmini matrah \(formatTRY(MtvCalculator.estimateTaxBase(fromRetailPrice: selectedCar.priceTL ?? 0)))")
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
            } else {
                HStack(spacing: 10) {
                    numberField(title: "Model yılı", value: Binding(get: { Double(modelYear) }, set: { modelYear = Int($0) }), range: 2008 ... Double(MtvCalculator.referenceYear + 1))
                    numberField(title: "Tescil yılı", value: Binding(get: { Double(registrationYear) }, set: { registrationYear = Int($0) }), range: 2008 ... Double(MtvCalculator.referenceYear + 1))
                }
                decimalField(title: "Motor gücü (kW)", value: $motorPowerKw)
                decimalField(title: "Vergisiz satış bedeli / matrah (TL)", value: $taxBase, step: 1000)
                Text("2018 sonrası tescilde matrah dilimi uygulanır.")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone400)
            }

            Button { handleCalculate() } label: {
                Text("MTV HESAPLA")
                    .font(.web(size: 12, weight: .black))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(AppTheme.emerald600)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    @ViewBuilder
    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("SONUÇ")
                    .font(.web(size: 12, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Spacer()
                if result != nil {
                    Text("\(MtvCalculator.referenceYear) tarifesi")
                        .font(.web(size: 10, weight: .bold))
                        .foregroundStyle(AppTheme.emerald700)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.emerald50)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(16)
            .overlay(alignment: .bottom) { Divider() }

            if let result {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("YILLIK MTV")
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.emerald700)
                        Text(formatTRY(result.annualMtvTry))
                            .font(.web(size: 34, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                        Text("Taksit (Ocak / Temmuz): \(formatTRY(result.installmentMtvTry))")
                            .font(.web(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.stone600)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.emerald50.opacity(0.45))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.emerald100, lineWidth: 2))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        resultTile("Güç dilimi", result.powerTier.label)
                        resultTile("Matrah", result.matrahBracketLabel)
                        resultTile("Araç yaşı", "\(result.vehicleAge) yıl · \(result.ageGroup.label)")
                        resultTile("Baz tutar (1–3 yaş)", formatTRY(result.baseAmountTry))
                        resultTile("Yaş katsayısı", "%\(Int(result.ageMultiplier * 100))")
                        resultTile("Benzinli eşdeğer (tah.)", formatTRY(result.estimatedIceMtvTry))
                    }

                    Label("Bilgilendirme amaçlıdır. Kesin tutar için GİB / e-Devlet MTV sorgulamasını kullanın.", systemImage: "info.circle")
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone500)
                }
                .padding(16)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "function")
                        .font(.web(size: 32, weight: .bold))
                        .foregroundStyle(AppTheme.stone300)
                    Text("Formu doldurup hesaplayın")
                        .font(.web(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.stone600)
                    Text("Yıllık MTV ve taksit tutarı burada görünecek.")
                        .font(.web(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.stone400)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
            }
        }
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var guideSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Elektrikli araçta MTV nasıl hesaplanır?")
                .font(.web(size: 16, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("cc yerine kW esas alınır; 2018 sonrası tescilde matrah da devreye girer.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)

            mtvGuideTable

            Text("Tutarlar 2026 tarifesine göre 1–3 yaşlı araçlar için baz yıllık MTV'dir; araç yaşı arttıkça indirim katsayısı uygulanır.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone400)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var mtvGuideTable: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(spacing: 0) {
                HStack {
                    Text("Motor gücü").frame(width: 120, alignment: .leading)
                    Text("Matrah dilimi").frame(width: 140, alignment: .leading)
                    Text("Yıllık MTV (1–3 yaş)").frame(width: 120, alignment: .trailing)
                }
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(LinearGradient(colors: [AppTheme.emerald700, AppTheme.emerald600], startPoint: .leading, endPoint: .trailing))

                ForEach(mtvGuideRows, id: \.id) { row in
                    HStack(alignment: .top) {
                        Text(row.tierLabel)
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(row.showTierLabel ? AppTheme.emerald700 : .clear)
                            .frame(width: 120, alignment: .leading)
                        Text(row.matrahLabel)
                            .font(.web(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.stone600)
                            .frame(width: 140, alignment: .leading)
                        Text(row.amountLabel)
                            .font(.web(size: 12, weight: .black))
                            .foregroundStyle(AppTheme.emerald700)
                            .frame(width: 120, alignment: .trailing)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(row.shaded ? AppTheme.stone50.opacity(0.8) : AppTheme.cardBackground)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var mtvGuideRows: [MtvGuideRow] {
        var rows: [MtvGuideRow] = []
        for (tierIndex, tier) in MtvCalculator.powerTiers.enumerated() {
            for (bracketIndex, bracket) in tier.brackets.enumerated() {
                let matrah = bracket.maxMatrah.map { "\(Int($0).formatted(.number.grouping(.automatic))) TL'ye kadar" } ?? "Üst dilim"
                let amount = "\(Int(bracket.amountTry).formatted(.number.grouping(.automatic))) TL"
                rows.append(
                    MtvGuideRow(
                        id: "\(tier.id)-\(bracketIndex)",
                        tierLabel: tier.label,
                        showTierLabel: bracketIndex == 0,
                        matrahLabel: matrah,
                        amountLabel: amount,
                        shaded: tierIndex.isMultiple(of: 2)
                    )
                )
            }
        }
        return rows
    }

    private struct MtvGuideRow: Identifiable {
        let id: String
        let tierLabel: String
        let showTierLabel: Bool
        let matrahLabel: String
        let amountLabel: String
        let shaded: Bool
    }

    private var footerLinks: some View {
        HStack(spacing: 8) {
            Button { store.navigate(.otv) } label: {
                HStack(spacing: 4) {
                    Text("ÖTV Muafiyeti")
                    Image(systemName: "arrow.right")
                }
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.emerald700)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            Button { store.navigate(.search) } label: {
                HStack(spacing: 4) {
                    Image(systemName: "car.fill")
                    Text("Araç Kataloğu")
                }
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone700)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
    }

    private func resultTile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone400)
            Text(value)
                .font(.web(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.stone900)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func numberField(title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            TextField("", value: value, format: .number)
                .keyboardType(.numberPad)
                .font(.web(size: 14, weight: .bold))
                .padding(12)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onChange(of: value.wrappedValue) { _, _ in calculated = false }
        }
        .frame(maxWidth: .infinity)
    }

    private func decimalField(title: String, value: Binding<Double>, step: Double = 0.1) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            TextField("", value: value, format: .number)
                .keyboardType(.decimalPad)
                .font(.web(size: 14, weight: .bold))
                .padding(12)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onChange(of: value.wrappedValue) { _, _ in calculated = false }
        }
    }

    private func handleCalculate() {
        if inputMode == .catalog, let car = selectedCar {
            applyCar(car)
        }
        calculated = true
    }

    private func applyCar(_ car: CarSummary) {
        selectedCarID = car.id
        modelYear = car.year ?? MtvCalculator.referenceYear
        registrationYear = car.year ?? MtvCalculator.referenceYear
        motorPowerKw = formatKw(car)
        taxBase = MtvCalculator.estimateTaxBase(fromRetailPrice: car.priceTL ?? 0)
        calculated = false
    }

    private func formatKw(_ car: CarSummary) -> Double {
        MtvCalculator.hpToKw(car.powerHp ?? 0)
    }

    private func formatTRY(_ value: Double) -> String {
        CarPriceFormatter.formatTL(value)
    }
}
