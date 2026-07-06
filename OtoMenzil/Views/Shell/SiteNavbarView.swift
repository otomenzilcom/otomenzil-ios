import SwiftUI

/// Web mobil `Navbar.tsx` üst bar + robotlar şeridi birebir.
struct SiteNavbarView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore
    @Binding var profileMenuOpen: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                SiteLogoView(
                    logoURL: store.logoURL(isDarkMode: preferences.useDarkMode),
                    siteName: store.settings?.generalSiteName
                ) {
                    store.navigate(.home)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    if !auth.isLoggedIn {
                        WebColorModeToggle(preferences: preferences, compact: true)
                    }

                    WebNavLucideButton {
                        LucideSearchIcon(color: AppTheme.stone600, size: 20)
                    } action: {
                        store.openSearchModal()
                    }
                    .accessibilityLabel("Gelişmiş arama")

                    profileButton

                    WebNavLucideButton {
                        LucideMenuIcon(color: AppTheme.stone600, size: 22)
                    } action: {
                        store.openDrawer()
                    }
                    .accessibilityLabel("Menü")
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 64)
            .background(AppTheme.navBackground)

            ToolsSubnavView(store: store, preferences: preferences)
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
        .shadow(color: .black.opacity(0.03), radius: 1, y: 1)
    }

    @ViewBuilder
    private var profileButton: some View {
        if auth.isLoggedIn {
            Button {
                profileMenuOpen.toggle()
            } label: {
                HStack(spacing: 4) {
                    Text(auth.currentUser?.username.prefix(1).uppercased() ?? "U")
                        .font(.web(size: 14, weight: .black))
                        .foregroundStyle(AppTheme.emerald700)
                        .frame(width: 36, height: 36)
                        .background(AppTheme.emerald50)
                        .overlay(Circle().stroke(AppTheme.emerald100, lineWidth: 1))
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.04), radius: 1, y: 1)

                    Image(systemName: "chevron.down")
                        .font(.web(size: 10, weight: .bold))
                        .foregroundStyle(profileMenuOpen ? AppTheme.emerald600 : AppTheme.stone500)
                        .rotationEffect(.degrees(profileMenuOpen ? 180 : 0))
                }
                .padding(2)
                .background(profileMenuOpen ? AppTheme.emerald50.opacity(0.8) : Color.clear)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        } else {
            WebNavLoginButton {
                auth.openAuth()
            }
        }
    }
}

struct CompareMenuPanelView: View {
    @Bindable var store: AppNavigationStore
    var onGoToCompare: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.web(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.emerald500)
                VStack(alignment: .leading, spacing: 2) {
                    Text("KARŞILAŞTIRMA LİSTESİ")
                        .font(.web(size: 11, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                    Text(store.compareCount > 0 ? "\(store.compareCount)/3 araç seçildi" : "En fazla 3 model")
                        .font(.web(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.stone500)
                }
                Spacer()
                Button {
                    store.closeComparePanel()
                } label: {
                    Image(systemName: "xmark")
                        .font(.web(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone500)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.stone50)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.borderLight).frame(height: 1)
            }

            ScrollView {
                VStack(spacing: 6) {
                    if store.compareList.isEmpty {
                        VStack(spacing: 4) {
                            Text("Henüz araç eklemediniz.")
                                .font(.web(size: 12, weight: .bold))
                                .foregroundStyle(AppTheme.stone500)
                            Text("Araç kartlarındaki karşılaştır butonuyla listeye ekleyin.")
                                .font(.web(size: 10, weight: .medium))
                                .foregroundStyle(AppTheme.stone400)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 20)
                        .padding(.horizontal, 12)
                    } else {
                        ForEach(store.compareList) { car in
                            CompareMenuRowView(car: car, store: store)
                        }
                    }
                }
                .padding(8)
            }
            .frame(maxHeight: compareListMaxHeight)

            VStack(spacing: 0) {
                Button(action: onGoToCompare) {
                    HStack(spacing: 6) {
                        Text(store.compareCount >= 2 ? "KARŞILAŞTIRMAYA GİT" : "KARŞILAŞTIRMA SAYFASINA GİT")
                            .font(.web(size: 11, weight: .black))
                        Image(systemName: "arrow.right")
                            .font(.web(size: 12, weight: .bold))
                    }
                    .foregroundStyle(AppTheme.inverseButtonForeground)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.inverseButtonBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.top, 12)

                if !store.compareList.isEmpty {
                    Button {
                        store.clearCompare()
                    } label: {
                        Text("LİSTEYİ BOŞALT")
                            .font(.web(size: 10, weight: .black))
                            .foregroundStyle(AppTheme.red600)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(AppTheme.dangerBackground)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.dangerBorder))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                } else {
                    Spacer().frame(height: 12)
                }
            }
            .background(AppTheme.cardBackground)
            .overlay(alignment: .top) {
                Rectangle().fill(AppTheme.borderLight).frame(height: 1)
            }
        }
    }

    private var compareListMaxHeight: CGFloat {
        let count = store.compareList.count
        guard count > 0 else { return 120 }
        return min(CGFloat(count) * 56 + 16, 176)
    }
}

private struct CompareMenuRowView: View {
    let car: CarSummary
    @Bindable var store: AppNavigationStore

    var body: some View {
        HStack(spacing: 10) {
            Button { store.openCarDetail(car) } label: {
                HStack(spacing: 10) {
                    CompareCarThumb(url: car.heroImageURL)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(car.brand.uppercased())
                            .font(.web(size: 8, weight: .black))
                            .foregroundStyle(AppTheme.emerald600)
                            .lineLimit(1)
                        Text(car.model)
                            .font(.web(size: 11, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)

            Button { store.removeFromCompare(car.id) } label: {
                Image(systemName: "trash")
                    .font(.web(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.stone400)
                    .frame(width: 28, height: 28)
                    .background(AppTheme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.borderLight))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(height: 52)
        .background(AppTheme.stone50.opacity(0.7))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.borderLight))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct CompareCarThumb: View {
    let url: URL?

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        AppTheme.imagePlaceholder
                    }
                }
            } else {
                AppTheme.imagePlaceholder
            }
        }
        .frame(width: 44, height: 32)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
