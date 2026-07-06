import SwiftUI

struct BrandsView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var selectedBrand = ""
    @State private var activeLetter: String?

    private var brands: [String] {
        Array(Set(store.catalogCars.map(\.brand))).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var brandLetters: [String] {
        Array(Set(brands.map { brandInitial($0) })).sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    private var filteredBrands: [String] {
        guard let activeLetter else { return brands }
        return brands.filter { brandInitial($0) == activeLetter }
    }

    private var activeBrand: String {
        if !selectedBrand.isEmpty, filteredBrands.contains(selectedBrand) { return selectedBrand }
        return filteredBrands.first ?? brands.first ?? ""
    }

    private var brandCars: [CarSummary] {
        store.catalogCars.filter { $0.brand == activeBrand }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                letterFilter
                brandList
                if !activeBrand.isEmpty {
                    brandDetailHeader
                    LazyVStack(spacing: 14) {
                        ForEach(brandCars) { car in
                            CarCatalogCardView(
                                car: car,
                                layout: .list,
                                brandLogos: store.brandLogos,
                                isComparing: store.isComparing(car.id),
                                isFavorite: auth.isFavorite(car.id),
                                isInGarage: auth.isInGarage(car.id),
                                isLoggedIn: auth.isLoggedIn,
                                garageBusy: auth.busyGarageCarIds.contains(car.id),
                                garageBusyAction: auth.busyGarageCarActions[car.id],
                                onDetail: { store.openCarDetail(car) },
                                onCompare: { store.toggleCompare(car) },
                                onToggleFavorite: { Task { await auth.toggleFavorite(car.id) } },
                                onToggleGarage: { Task { await auth.toggleGarageCar(car.id, store: store) } }
                            )
                        }
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.pageBackground)
        .onAppear {
            if let preset = store.selectedBrandName, brands.contains(preset) {
                selectedBrand = preset
                store.selectedBrandName = nil
            } else if selectedBrand.isEmpty {
                selectedBrand = brands.first ?? ""
            }
        }
        .onChange(of: filteredBrands) { _, newValue in
            if !newValue.contains(selectedBrand) {
                selectedBrand = newValue.first ?? ""
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                WebEmeraldBadge(text: "Elektrikli Araç Markaları")
                Text("\(brands.count) MARKA")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.stone950)
                    .clipShape(Capsule())
            }
            Text("Elektrikli Araç Markaları")
                .font(.web(size: 28, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text("Türkiye pazarındaki markaları seçerek modelleri, menzil ortalamalarını ve teknik profilleri karşılaştırın.")
                .font(.web(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.stone500)
        }
        .padding(.bottom, 4)
    }

    private var letterFilter: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("MARKALAR (\(filteredBrands.count))")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.stone450)
                Spacer()
                if let activeLetter {
                    Text("Seçili harf: \(activeLetter)")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.stone500)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    letterChip("Tümü", letter: nil)
                    ForEach(brandLetters, id: \.self) { letter in
                        letterChip(letter, letter: letter)
                    }
                }
            }
        }
    }

    private func letterChip(_ label: String, letter: String?) -> some View {
        Button {
            activeLetter = letter
        } label: {
            Text(label.uppercased())
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(activeLetter == letter ? .white : AppTheme.stone650)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(activeLetter == letter ? (letter == nil ? AppTheme.stone950 : AppTheme.emerald600) : AppTheme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private var brandList: some View {
        VStack(spacing: 8) {
            ForEach(filteredBrands, id: \.self) { brand in
                Button {
                    selectedBrand = brand
                } label: {
                    HStack(spacing: 12) {
                        BrandLogoView(brand: brand, logoURL: store.brandLogos[brand], size: 36)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(brand)
                                .font(.web(size: 14, weight: .black))
                                .foregroundStyle(activeBrand == brand ? .white : AppTheme.stone900)
                            Text("\(store.catalogCars.filter { $0.brand == brand }.count) model")
                                .font(.web(size: 10, weight: .bold))
                                .foregroundStyle(activeBrand == brand ? .white.opacity(0.75) : AppTheme.stone500)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.web(size: 11, weight: .bold))
                            .foregroundStyle(activeBrand == brand ? .white.opacity(0.7) : AppTheme.stone400)
                    }
                    .padding(14)
                    .background(activeBrand == brand ? AppTheme.stone950 : AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(activeBrand == brand ? AppTheme.stone950 : AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var brandDetailHeader: some View {
        HStack(spacing: 12) {
            BrandLogoView(brand: activeBrand, logoURL: store.brandLogos[activeBrand], size: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(activeBrand)
                    .font(.web(size: 20, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                HStack(spacing: 8) {
                    summaryChip("\(brandCars.count) Model")
                    if let avg = averageRange {
                        summaryChip("Ort. \(avg) km")
                    }
                }
            }
            Spacer()
        }
        .padding(16)
        .background(AppTheme.emerald50.opacity(0.5))
        .overlay(RoundedRectangle(cornerRadius: AppTheme.cardRadius).stroke(AppTheme.emerald100))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
    }

    private var averageRange: Int? {
        let values = brandCars.compactMap(\.rangeKm)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / values.count
    }

    private func summaryChip(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.web(size: 9, weight: .black))
            .foregroundStyle(AppTheme.emerald700)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(AppTheme.emerald50)
            .clipShape(Capsule())
    }

    private func brandInitial(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "#" }
        return String(first).uppercased(with: Locale(identifier: "tr_TR"))
    }
}
