import SwiftUI

struct CompareCarModelPicker: View {
    let cars: [CarSummary]
    var excludeIds: [String] = []
    var onSelect: (CarSummary) -> Void

    @State private var brand = ""
    @State private var bodyType = ""

    private var pool: [CarSummary] {
        cars.filter { !excludeIds.contains($0.id) }
    }

    private var brands: [String] {
        Array(Set(pool.map(\.brand))).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var bodyTypes: [String] {
        guard !brand.isEmpty else { return [] }
        return Array(Set(pool.filter { $0.brand == brand }.compactMap(\.bodyType)))
            .sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var models: [CarSummary] {
        guard !brand.isEmpty, !bodyType.isEmpty else { return [] }
        return pool
            .filter { $0.brand == brand && $0.bodyType == bodyType }
            .sorted { $0.model.localizedCompare($1.model) == .orderedAscending }
    }

    var body: some View {
        VStack(spacing: 12) {
            pickerStep(number: 1, title: "Marka Seçin", selection: $brand, options: brands.map { ($0, $0) }, placeholder: "Marka seçin...")
                .onChange(of: brand) { _, _ in bodyType = "" }

            pickerStep(
                number: 2,
                title: "Kasa Tipi Seçin",
                selection: $bodyType,
                options: bodyTypes.map { ($0, $0) },
                placeholder: "Kasa tipi seçin...",
                disabled: brand.isEmpty
            )

            modelStep
        }
    }

    private var modelStep: some View {
        VStack(alignment: .leading, spacing: 8) {
            stepLabel(number: 3, title: "Model Seçin")
            Menu {
                if models.isEmpty {
                    Text("Model seçin...")
                } else {
                    ForEach(models) { car in
                        Button("\(car.model) (\(car.year.map(String.init) ?? "—"))") {
                            onSelect(car)
                            brand = ""
                            bodyType = ""
                        }
                    }
                }
            } label: {
                HStack {
                    Text("Model seçin...")
                        .font(.web(size: 14, weight: .bold))
                        .foregroundStyle(brand.isEmpty || bodyType.isEmpty ? AppTheme.stone400 : AppTheme.stone900)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.web(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.stone400)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .disabled(brand.isEmpty || bodyType.isEmpty || models.isEmpty)
            .opacity(brand.isEmpty || bodyType.isEmpty ? 0.55 : 1)
        }
    }

    private func pickerStep(
        number: Int,
        title: String,
        selection: Binding<String>,
        options: [(String, String)],
        placeholder: String,
        disabled: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            stepLabel(number: number, title: title)
            Menu {
                Button(placeholder) { selection.wrappedValue = "" }
                ForEach(options, id: \.0) { option in
                    Button(option.1) { selection.wrappedValue = option.0 }
                }
            } label: {
                HStack {
                    Text(selection.wrappedValue.isEmpty ? placeholder : selection.wrappedValue)
                        .font(.web(size: 14, weight: .bold))
                        .foregroundStyle(selection.wrappedValue.isEmpty ? AppTheme.stone400 : AppTheme.stone900)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.web(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.stone400)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .disabled(disabled)
            .opacity(disabled ? 0.55 : 1)
        }
    }

    private func stepLabel(number: Int, title: String) -> some View {
        HStack(spacing: 8) {
            Text("\(number)")
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(AppTheme.emerald600)
                .clipShape(Circle())
            Text(title.uppercased())
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(AppTheme.stone500)
        }
    }
}
