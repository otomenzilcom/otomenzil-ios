import SwiftUI

struct VehicleLoanView: View {
    @Bindable var store: AppNavigationStore

    @State private var category: LoanVehicleCategory = .domesticEV
    @State private var vehiclePrice = 2_500_000.0
    @State private var downPayment = 750_000.0
    @State private var annualRate = 3.35
    @State private var termMonths = 48.0

    private var result: VehicleLoanResult {
        VehicleLoanCalculator.calculate(
            principal: vehiclePrice,
            downPayment: downPayment,
            annualRatePercent: annualRate,
            termMonths: Int(termMonths),
            category: category
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                heroHeader
                calculatorSection
                VehicleLoanGuideView()
                Button { store.navigate(.search) } label: {
                    HStack(spacing: 6) {
                        Text("Elektrikli Araçları İncele")
                        Image(systemName: "arrow.right")
                    }
                    .font(.web(size: 13, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.emerald100))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Color(hex: 0xEEF1F4))
    }

    private var heroHeader: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(colors: [AppTheme.emerald700, Color(hex: 0x0F766E), AppTheme.stone950], startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(alignment: .leading, spacing: 10) {
                Label("BDDK 2026 · Yerli EV", systemImage: "building.columns.fill")
                    .font(.web(size: 11, weight: .black))
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.15))
                    .overlay(Capsule().stroke(.white.opacity(0.2)))
                    .clipShape(Capsule())

                Text("Elektrikli Araç Taşıt Kredisi")
                    .font(.web(size: 22, weight: .black))
                    .foregroundStyle(.white)

                Text("Yerli üretim tam elektrikli araçlar için %70'e varan kredilendirme ve 48 aya kadar vade. Nihai fatura değerine göre aylık taksit ve toplam maliyeti anında hesaplayın.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    ForEach(["%70 kredilendirme", "48 ay vade", "Anlık taksit"], id: \.self) { chip in
                        Text(chip)
                            .font(.web(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.white.opacity(0.12))
                            .overlay(Capsule().stroke(.white.opacity(0.2)))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(20)
        }
    }

    private var calculatorSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Taşıt Kredisi Hesaplama Aracı")
                    .font(.web(size: 18, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                Text("Araç tipini seçin, fiyat ve peşinat bilgilerini girin; BDDK dilimine göre maksimum kredi ve taksiti görün.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone600)
            }
            .padding(.bottom, 4)

            HStack(spacing: 10) {
                categoryButton(.domesticEV, title: "Yerli Üretim EV", subtitle: "BDDK geniş limit (2026)")
                categoryButton(.standard, title: "Standart / İthal", subtitle: "Klasik taşıt kredisi baremleri")
            }

            Text("KREDİ PARAMETRELERİ")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone800)

            LoanMoneyField(
                label: "Nihai fatura / araç fiyatı",
                description: "ÖTV ve KDV dahil anahtar teslim tutar",
                value: $vehiclePrice,
                icon: "wallet.pass.fill"
            )
            LoanMoneyField(
                label: "Peşinat",
                description: "Minimum peşinat BDDK dilimine göre değişir",
                value: $downPayment,
                hint: "Min. peşinat: \(CarPriceFormatter.formatTL(result.limits.minDownPayment))",
                icon: "wallet.pass.fill"
            )

            HStack(spacing: 10) {
                LoanRateField(value: $annualRate)
                LoanTermField(value: $termMonths, maxMonths: result.limits.maxTermMonths)
            }

            bddkInfoCard

            resultSummaryCard

            if !result.warnings.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(result.warnings, id: \.self) { warning in
                        Label(warning, systemImage: "exclamationmark.triangle.fill")
                            .font(.web(size: 12, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x92400E))
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: 0xFFFBEB))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0xFDE68A)))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func categoryButton(_ value: LoanVehicleCategory, title: String, subtitle: String) -> some View {
        Button { category = value } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.web(size: 13, weight: .black))
                Text(subtitle)
                    .font(.web(size: 11, weight: .medium))
                    .opacity(0.9)
            }
            .foregroundStyle(category == value ? .white : AppTheme.stone800)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(category == value ? AppTheme.emerald600 : AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(category == value ? AppTheme.emerald600 : AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var bddkInfoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("BDDK kredi dilimi", systemImage: "info.circle.fill")
                .font(.web(size: 14, weight: .black))
                .foregroundStyle(Color(hex: 0x0C4A6E))
            Text(result.limits.tierLabel)
                .font(.web(size: 12, weight: .medium))
            if let note = result.limits.note {
                Text(note)
                    .font(.web(size: 12, weight: .medium))
            }
            Text("Maks. kredi: \(CarPriceFormatter.formatTL(result.limits.maxLoanAmount)) · Oran: %\(result.limits.maxLtvPercent)")
                .font(.web(size: 12, weight: .bold))
        }
        .foregroundStyle(Color(hex: 0x0C4A6E))
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [Color(hex: 0xF0F9FF), AppTheme.cardBackground], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: 0xBAE6FD)))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var resultSummaryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Sonuç özeti", systemImage: "function")
                .font(.web(size: 14, weight: .black))
                .foregroundStyle(.white)
                .padding(.bottom, 8)

            VStack(alignment: .leading, spacing: 4) {
                Text("AYLIK TAKSİT")
                    .font(.web(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                Text(CarPriceFormatter.formatTL(result.monthlyPayment))
                    .font(.web(size: 32, weight: .black))
                    .foregroundStyle(.white)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                resultMini("Kredi tutarı", CarPriceFormatter.formatTL(result.loanAmount))
                resultMini("Toplam faiz", CarPriceFormatter.formatTL(result.totalInterest))
            }
            resultMini("Toplam geri ödeme", CarPriceFormatter.formatTL(result.totalPayment), wide: true)

            Text("Peşinat + kredi geri ödemesi toplamı: \(CarPriceFormatter.formatTL(downPayment + result.totalPayment))")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.top, 4)
        }
        .padding(18)
        .background(LinearGradient(colors: [AppTheme.emerald600, Color(hex: 0x0F766E)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private func resultMini(_ title: String, _ value: String, wide: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.8))
            Text(value)
                .font(.web(size: wide ? 20 : 16, weight: .black))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct LoanMoneyField: View {
    let label: String
    var description: String?
    @Binding var value: Double
    var hint: String?
    let icon: String

    @State private var display = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.web(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.emerald700)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.emerald50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.web(size: 13, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    if let description {
                        Text(description)
                            .font(.web(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.stone500)
                    }
                }
            }
            TextField("0", text: $display)
                .keyboardType(.numberPad)
                .font(.web(size: 14, weight: .black))
                .padding(12)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onChange(of: display) { _, newValue in
                    let digits = newValue.filter(\.isNumber)
                    if let number = Double(digits) {
                        value = number
                    } else if digits.isEmpty {
                        value = 0
                    }
                }
            if let hint {
                Text(hint)
                    .font(.web(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.emerald700)
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear { display = formatMoney(value) }
        .onChange(of: value) { _, newValue in
            if formatMoney(newValue) != display.filter(\.isNumber) {
                display = formatMoney(newValue)
            }
        }
    }

    private func formatMoney(_ amount: Double) -> String {
        guard amount > 0 else { return "" }
        return Int(amount).formatted(.number.grouping(.automatic))
    }
}

private struct LoanRateField: View {
    @Binding var value: Double
    @State private var display = ""

    var body: some View {
        fieldShell(icon: "percent", title: "Yıllık faiz (%)") {
            TextField("0", text: $display)
                .keyboardType(.decimalPad)
                .font(.web(size: 14, weight: .black))
                .onChange(of: display) { _, newValue in
                    value = Double(newValue.replacingOccurrences(of: ",", with: ".")) ?? value
                }
        }
        .onAppear { display = String(format: "%.2f", value) }
    }
}

private struct LoanTermField: View {
    @Binding var value: Double
    let maxMonths: Int

    var body: some View {
        fieldShell(icon: "calendar", title: "Vade (ay)") {
            TextField("48", value: $value, format: .number)
                .keyboardType(.numberPad)
                .font(.web(size: 14, weight: .black))
            Text("Maks. vade: \(maxMonths) ay")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
        }
    }
}

private func fieldShell<Content: View>(icon: String, title: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.web(size: 14, weight: .bold))
                .foregroundStyle(AppTheme.emerald700)
                .frame(width: 36, height: 36)
                .background(AppTheme.emerald50)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title)
                .font(.web(size: 13, weight: .black))
        }
        content()
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(AppTheme.cardBackground)
    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
    .clipShape(RoundedRectangle(cornerRadius: 16))
}
