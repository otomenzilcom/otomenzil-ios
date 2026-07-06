import SwiftUI

/// Web `GarageHomeDashboard.tsx` birebir.
struct GarageHomeSection: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    var onOpenGarage: () -> Void
    var onLogin: () -> Void

    private var primaryCar: CarSummary? {
        auth.primaryGarageCar(from: store)
    }

    private var garageCount: Int {
        auth.garageCarIds.count
    }

    var body: some View {
        Group {
            if !auth.isLoggedIn {
                guestSection
            } else if auth.garageCarIds.isEmpty {
                loggedInEmptySection
            } else if let car = primaryCar {
                primaryWidgetSection(car)
            } else {
                garageSummariesLoadingSection
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
    }

    // MARK: - Guest

    private var guestSection: some View {
        garageGradientShell(minHeight: 320) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    garajBadge("Oto Menzil Garaj")
                    Text("Elektrikli aracınız için menzil, şarj ve garaj merkezi")
                        .font(.web(size: 24, weight: .black))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Ücretsiz üyelikle aracınızı garajınıza ekleyin; WLTP menzili, yakın şarj istasyonları ve port bazlı dolum süresini tek panelden takip edin. Katalog, karşılaştırma ve haberler herkese açık.")
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone300)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(action: onLogin) {
                        HStack(spacing: 8) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Giriş Yap · Aracını Garajına Ekle")
                                .font(.web(size: 11, weight: .black))
                                .tracking(0.8)
                        }
                        .foregroundStyle(AppTheme.stone950)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(AppTheme.emerald500)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(GuestFeature.all, id: \.title) { feature in
                        featureCard(feature.title, feature.text, icon: feature.icon)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 32)
        }
    }

    // MARK: - Logged in empty

    private var loggedInEmptySection: some View {
        garageGradientShell(minHeight: nil) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    garajBadge("Garajın boş")
                    Text("Aracını garajına ekle, kişisel menzil merkezini aç")
                        .font(.web(size: 24, weight: .black))
                        .foregroundStyle(.white)
                    Text("Katalogdan kullandığın EV modelini seç; WLTP menzili, yakın istasyonlar ve port bazlı şarj süresi hesapları profiline özel çalışsın.")
                        .font(.web(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.stone300)
                    Button(action: onOpenGarage) {
                        HStack(spacing: 8) {
                            Image(systemName: "car.fill")
                            Text("Aracını Garajına Ekle")
                                .font(.web(size: 11, weight: .black))
                            Image(systemName: "chevron.right")
                        }
                        .foregroundStyle(AppTheme.stone950)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(AppTheme.emerald500)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(EmptyFeature.all, id: \.title) { feature in
                        featureCardVertical(feature.title, feature.text, icon: feature.icon)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 32)
        }
    }

    private var garageSummariesLoadingSection: some View {
        garageGradientShell(minHeight: 200) {
            VStack(spacing: 12) {
                ProgressView().tint(AppTheme.emerald400)
                Text("\(garageCount) araç garajınızda yükleniyor…")
                    .font(.web(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.stone300)
            }
            .frame(maxWidth: .infinity)
            .padding(32)
        }
    }

    // MARK: - Primary car

    private func primaryWidgetSection(_ car: CarSummary) -> some View {
        return VStack(spacing: 0) {
            LinearGradient(
                colors: [AppTheme.stone950, AppTheme.stone900, AppTheme.emerald950],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 4)

            Button(action: onOpenGarage) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top, spacing: 12) {
                        AsyncImage(url: car.heroImageURL) { phase in
                            if case .success(let image) = phase {
                                image.resizable().scaledToFill()
                            } else {
                                AppTheme.stone900
                                    .overlay(Image(systemName: "car.fill").foregroundStyle(AppTheme.stone500))
                            }
                        }
                        .frame(width: 112, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1)))

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text("GARAJIM")
                                    .font(.web(size: 9, weight: .black))
                                    .foregroundStyle(AppTheme.emerald400)
                                if garageCount > 1 {
                                    Text("\(garageCount) araç")
                                        .font(.web(size: 9, weight: .black))
                                        .foregroundStyle(AppTheme.stone400)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.white.opacity(0.05))
                                        .clipShape(Capsule())
                                }
                                HStack(spacing: 3) {
                                    Image(systemName: "crown.fill").font(.system(size: 8))
                                    Text("Ana araç")
                                        .font(.web(size: 9, weight: .black))
                                }
                                .foregroundStyle(Color(hex: 0xA7F3D0))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppTheme.emerald500.opacity(0.1))
                                .overlay(Capsule().stroke(AppTheme.emerald400.opacity(0.2)))
                                .clipShape(Capsule())
                            }

                            HStack(spacing: 6) {
                                BrandLogoView(brand: car.brand, logoURL: store.brandLogos[car.brand], size: 18)
                                Text(car.displayTitle)
                                    .font(.web(size: 16, weight: .black))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }

                            if let year = car.year, let body = car.bodyType, let drive = car.driveType {
                                Text("\(year) · \(body) · \(drive)")
                                    .font(.web(size: 10, weight: .medium))
                                    .foregroundStyle(AppTheme.stone400)
                            }

                            Text(consumptionLine(for: car))
                                .font(.web(size: 9, weight: .medium))
                                .foregroundStyle(AppTheme.stone500)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                        statPill(icon: "gauge.with.dots.needle.67percent", label: "WLTP Menzil", value: "\(car.rangeKm ?? 0) km")
                        statPill(icon: "battery.100.bolt", label: "Batarya", value: car.batteryDisplay ?? "—")
                        statPill(icon: "bolt.fill", label: "10-80 DC", value: car.chargingDisplay ?? "—")
                        statPill(icon: "sparkles", label: "0-100", value: car.accelerationDisplay ?? "—")
                        statPill(icon: "shippingbox.fill", label: "Bagaj", value: car.trunkLiters.map { "\($0) L" } ?? "—")
                        statPill(icon: "crown.fill", label: "Güç", value: car.powerDisplay ?? "—")
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Garaj sayfası")
                                .font(.web(size: 9, weight: .black))
                                .foregroundStyle(Color(hex: 0xA7F3D0))
                            Text("Port bazlı menzil, yakın istasyonlar ve araç yönetimi")
                                .font(.web(size: 10, weight: .medium))
                                .foregroundStyle(AppTheme.stone300)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Text("Aç")
                                .font(.web(size: 10, weight: .black))
                            Image(systemName: "chevron.right")
                        }
                        .foregroundStyle(AppTheme.emerald400)
                    }
                    .padding(12)
                    .background(AppTheme.emerald500.opacity(0.1))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald400.opacity(0.2)))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(AppTheme.stone950)
        }
    }

    // MARK: - Shared UI

    @ViewBuilder
    private func garageGradientShell<Content: View>(minHeight: CGFloat?, @ViewBuilder content: () -> Content) -> some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [AppTheme.stone950, AppTheme.stone900, AppTheme.emerald950],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [AppTheme.emerald500.opacity(0.35), .clear],
                center: UnitPoint(x: 1, y: 0),
                startRadius: 0,
                endRadius: 220
            )
            .opacity(0.3)
            content()
        }
        .frame(minHeight: minHeight)
    }

    private func garajBadge(_ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "sparkles")
                .font(.web(size: 12, weight: .bold))
            Text(text.uppercased())
                .font(.web(size: 10, weight: .black))
                .tracking(1.2)
        }
        .foregroundStyle(Color(hex: 0xA7F3D0))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(AppTheme.emerald500.opacity(0.1))
        .overlay(Capsule().stroke(AppTheme.emerald400.opacity(0.2)))
        .clipShape(Capsule())
    }

    private func featureCard(_ title: String, _ text: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.web(size: 14, weight: .bold))
                .foregroundStyle(AppTheme.emerald400)
                .frame(width: 40, height: 40)
                .background(AppTheme.emerald500.opacity(0.1))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald400.opacity(0.2)))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.web(size: 12, weight: .black))
                    .foregroundStyle(.white)
                Text(text)
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone400)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .background(.ultraThinMaterial.opacity(0.12))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1)))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func featureCardVertical(_ title: String, _ text: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.web(size: 14, weight: .bold))
                .foregroundStyle(AppTheme.emerald400)
                .frame(width: 40, height: 40)
                .background(AppTheme.emerald500.opacity(0.1))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald400.opacity(0.2)))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(title)
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(.white)
            Text(text)
                .font(.web(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.stone400)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .background(.ultraThinMaterial.opacity(0.12))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1)))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func statPill(icon: String, label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.emerald400)
            Text(label.uppercased())
                .font(.web(size: 7, weight: .black))
                .foregroundStyle(AppTheme.stone500)
            Text(value)
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(AppTheme.stone950.opacity(0.6))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1)))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func consumptionLine(for car: CarSummary) -> String {
        var parts: [String] = []
        if let range = car.rangeKm, range > 0, let battery = car.batteryKwh {
            let wh = Int((battery / Double(range) * 1000).rounded())
            parts.append("\(wh) Wh/km")
            let eff = String(format: "%.1f", Double(range) / battery)
            parts.append("\(eff) km/kWh verim")
        }
        let dcMax = GarageChargeCalculator.estimateDcMaxKw(for: car)
        parts.append("DC üst sınır \(dcMax) kW")
        return parts.joined(separator: " · ")
    }

    private struct EmptyFeature {
        let title: String
        let text: String
        let icon: String
        static let all: [EmptyFeature] = [
            .init(title: "Araç seç", text: "Katalogdan sahip olduğun modeli bul ve garajına ekle.", icon: "car.fill"),
            .init(title: "Ana aracı belirle", text: "Birden fazla aracın varsa birini ana araç yap.", icon: "crown.fill"),
            .init(title: "İstasyonları gör", text: "Konumuna göre yakın şarj noktalarını aç.", icon: "mappin.and.ellipse"),
        ]
    }

    private struct GuestFeature {
        let title: String
        let text: String
        let icon: String
        static let all: [GuestFeature] = [
            .init(title: "Garajına aracını ekle", text: "Kullandığınız EV modelini kaydedin; menzil, batarya ve şarj verileri size özel hesaplansın.", icon: "car.fill"),
            .init(title: "Ana aracını belirle", text: "Birden fazla aracınız varsa birini ana araç seçin — ana sayfa ve hesaplamalar buna göre açılır.", icon: "crown.fill"),
            .init(title: "Yakın istasyonları gör", text: "Konumunuza göre EPDK lisanslı şarj noktaları ve Google · Apple · Yandex yol tarifi.", icon: "mappin.and.ellipse"),
            .init(title: "Katalog ve karşılaştırma", text: "Üye olmadan da araçları inceleyebilirsiniz; garaj ise sahip olduğunuz aracı takip etmek içindir.", icon: "arrow.left.arrow.right"),
        ]
    }
}
