import SwiftUI

struct GarageOnboardingView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore

    @State private var query = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var results: [CarSummary] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let pool: [CarSummary]
        if trimmed.count < 2 {
            pool = Array(store.catalogCars.prefix(6))
        } else {
            pool = store.catalogCars.filter {
                $0.displayTitle.lowercased().contains(trimmed)
            }
        }
        return Array(pool.prefix(8))
    }

    var body: some View {
        ZStack {
            AppTheme.stone950.opacity(0.7)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                LinearGradient(
                    colors: [AppTheme.emerald500, Color(hex: 0x14B8A6), AppTheme.emerald600],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 6)

                VStack(spacing: 20) {
                    header
                    searchField
                    errorBanner
                    resultsList
                    skipButtons
                }
                .padding(24)
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 20)
            .shadow(color: .black.opacity(0.2), radius: 28, y: 12)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.web(size: 11, weight: .bold))
                    Text("Garaj kurulumu")
                        .font(.web(size: 10, weight: .black))
                        .tracking(1.2)
                }
                .foregroundStyle(AppTheme.emerald700)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(AppTheme.emerald50)
                .overlay(Capsule().stroke(AppTheme.emerald100))
                .clipShape(Capsule())

                Text("Elektrikli aracın var mı?")
                    .font(.web(size: 20, weight: .black))
                    .foregroundStyle(AppTheme.stone900)

                Text("Kullandığın aracı seç ve garajına ekle; menzil, şarj ve istasyon önerileri sana özel açılsın.")
                    .font(.web(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Button { auth.dismissGarageOnboarding() } label: {
                Image(systemName: "xmark")
                    .font(.web(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.stone550)
                    .frame(width: 32, height: 32)
                    .background(AppTheme.stone50)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.stone400)
            TextField("Marka veya model ara…", text: $query)
                .font(.web(size: 13, weight: .semibold))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(AppTheme.stone50)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var errorBanner: some View {
        if let errorMessage {
            Text(errorMessage)
                .font(.web(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.red600)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AppTheme.dangerBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.dangerBorder))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var resultsList: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(results) { car in
                    Button {
                        Task { await addCar(car.id) }
                    } label: {
                        HStack(spacing: 12) {
                            AsyncImage(url: car.heroImageURL) { phase in
                                if case .success(let image) = phase {
                                    image.resizable().scaledToFill()
                                } else {
                                    AppTheme.stone100
                                        .overlay(Image(systemName: "car.fill").foregroundStyle(AppTheme.stone400))
                                }
                            }
                            .frame(width: 64, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    BrandLogoView(brand: car.brand, logoURL: store.brandLogos[car.brand], size: 14)
                                    Text(car.displayTitle)
                                        .font(.web(size: 13, weight: .black))
                                        .foregroundStyle(AppTheme.stone900)
                                        .lineLimit(1)
                                }
                                Text("\(car.rangeKm ?? 0) km · \(car.batteryDisplay ?? "—")")
                                    .font(.web(size: 10, weight: .medium))
                                    .foregroundStyle(AppTheme.stone500)
                            }

                            Spacer(minLength: 0)

                            Text("EKLE")
                                .font(.web(size: 9, weight: .black))
                                .foregroundStyle(AppTheme.emerald600)
                        }
                        .padding(12)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving)
                }
            }
        }
        .frame(maxHeight: 220)
    }

    private var skipButtons: some View {
        HStack(spacing: 10) {
            Button {
                auth.dismissGarageOnboarding()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.web(size: 12, weight: .bold))
                    Text("Henüz aracım yok")
                        .font(.web(size: 10, weight: .black))
                }
                .foregroundStyle(AppTheme.stone700)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.stone50)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(isSaving)

            Button {
                auth.dismissGarageOnboarding()
            } label: {
                Text("Almayı düşünüyorum")
                    .font(.web(size: 10, weight: .black))
                    .foregroundStyle(AppTheme.emerald700)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppTheme.emerald50)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.emerald100))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(isSaving)
        }
    }

    @MainActor
    private func addCar(_ carID: String) async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        await auth.toggleGarageCar(carID, store: store)
        if auth.lastError != nil {
            errorMessage = auth.lastError
            return
        }
        auth.dismissGarageOnboarding()
    }
}
