import SwiftUI

/// Web `Navbar.tsx` mobil drawer birebir.
struct MobileDrawerView: View {
    @Bindable var store: AppNavigationStore
    @Bindable var auth: AuthStore
    @Bindable var preferences: AppPreferencesStore

    @State private var mobileCompareOpen = false

    var body: some View {
        ZStack(alignment: .trailing) {
            if store.drawerOpen {
                Color.black.opacity(0.4)
                    .background(.ultraThinMaterial)
                    .ignoresSafeArea()
                    .onTapGesture { store.closeDrawer() }

                VStack(spacing: 0) {
                    drawerHeader

                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                store.openSearchModal()
                                store.closeDrawer()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 16, weight: .bold))
                                    Text("GELİŞMİŞ ARAMA")
                                        .font(.web(size: 12, weight: .black))
                                        .tracking(0.5)
                                }
                                .foregroundStyle(AppTheme.emerald700)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(AppTheme.emerald50)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .padding(.bottom, 4)

                            drawerSectionTitle("Ana Gezinti")
                            ForEach(store.navigation.primary, id: \.self) { item in
                                if let view = AppViewID(rawValue: item.id) {
                                    drawerPrimaryButton(item: item, isActive: store.currentView == view) {
                                        store.navigate(view)
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                drawerSectionTitle("Robotlar & Rehberler")
                                    .padding(.top, 8)
                                ForEach(store.navigation.secondary, id: \.self) { item in
                                    if let view = AppViewID(rawValue: item.id) {
                                        drawerSecondaryButton(item: item, isActive: store.currentView == view) {
                                            store.navigate(view)
                                        }
                                    }
                                }
                            }
                            .padding(.top, 8)
                            .overlay(alignment: .top) {
                                Rectangle().fill(AppTheme.borderLight).frame(height: 1).offset(y: -4)
                            }
                        }
                        .padding(16)
                    }

                    drawerFooter
                }
                .frame(width: 290)
                .background(AppTheme.cardBackground)
                .overlay(alignment: .leading) {
                    Rectangle().fill(AppTheme.border).frame(width: 1)
                }
                .transition(.move(edge: .trailing))
            }
        }
        .animation(.easeOut(duration: 0.25), value: store.drawerOpen)
    }

    private var drawerHeader: some View {
        HStack {
            SiteLogoView(
                logoURL: store.logoURL(isDarkMode: preferences.useDarkMode),
                siteName: store.settings?.generalSiteName
            ) {
                store.navigate(.home)
                store.closeDrawer()
            }
            .frame(maxWidth: 180, alignment: .leading)

            Spacer()
            Button { store.closeDrawer() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.stone450)
                    .frame(width: 32, height: 32)
                    .background(AppTheme.stone50.opacity(0.01))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(AppTheme.drawerMutedHeader)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.borderLight).frame(height: 1)
        }
    }

    private var drawerFooter: some View {
        VStack(spacing: 8) {
            if !auth.isLoggedIn {
                Button {
                    store.closeDrawer()
                    auth.openAuth(message: "Üye girişi yaparak favorilerinizi ve yorumlarınızı senkronize edin.")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                        Text("ÜYE GİRİŞİ YAP")
                            .font(.web(size: 10.5, weight: .black))
                            .tracking(1)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.emerald600)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                WebColorModeToggle(preferences: preferences, fullWidth: true)
                    .padding(.horizontal, 4)
            }

            VStack(spacing: 0) {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        mobileCompareOpen.toggle()
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.left.arrow.right")
                        Text("KARŞILAŞTIR (\(store.compareCount))")
                            .font(.web(size: 11, weight: .black))
                        Spacer()
                        Image(systemName: mobileCompareOpen ? "chevron.up" : "chevron.down")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(AppTheme.stone850)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.plain)

                if mobileCompareOpen {
                    CompareMenuPanelView(store: store) {
                        store.closeDrawer()
                        store.navigate(.compare)
                    }
                }
            }
            .background(AppTheme.cardBackground)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Button {
                store.navigate(.search)
                store.closeDrawer()
            } label: {
                HStack {
                    Text("HEMEN ARAÇ BUL")
                        .font(.web(size: 11, weight: .black))
                        .tracking(0.5)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(AppTheme.inverseButtonForeground)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.inverseButtonBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(drawerLegalLinks, id: \.view) { link in
                    Button {
                        store.navigate(link.view)
                        store.closeDrawer()
                    } label: {
                        Text(link.label.uppercased())
                            .font(.web(size: 9, weight: .black))
                            .foregroundStyle(AppTheme.stone600)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 6)
                            .background(AppTheme.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("© Oto Menzil • Mobil menü")
                .font(.web(size: 9, weight: .bold))
                .foregroundStyle(AppTheme.stone400)
                .textCase(.uppercase)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
        .padding(16)
        .background(AppTheme.drawerMutedHeader)
        .overlay(alignment: .top) {
            Rectangle().fill(AppTheme.borderLight).frame(height: 1)
        }
    }

    private var drawerLegalLinks: [(label: String, view: AppViewID)] {
        [
            ("Hakkımızda", .about),
            ("İletişim", .contact),
            ("Çerez Politikası", .cookies),
            ("Gizlilik Politikası", .privacy),
        ]
    }

    private func drawerSectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.web(size: 9.5, weight: .black))
            .foregroundStyle(AppTheme.stone400)
            .tracking(1.2)
            .padding(.horizontal, 8)
            .padding(.bottom, 2)
    }

    private func drawerPrimaryButton(item: NavItem, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            store.closeDrawer()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: NavIconHelper.systemName(for: item.icon))
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 16)
                    .foregroundStyle(isActive ? .white : AppTheme.stone500)
                Text(item.label.uppercased())
                    .font(.web(size: 12, weight: .black))
                    .tracking(0.5)
                Spacer()
                if item.id == "compare", store.compareCount > 0 {
                    Text("\(store.compareCount)")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.red600)
                        .clipShape(Capsule())
                }
            }
            .foregroundStyle(isActive ? AppTheme.inverseButtonForeground : AppTheme.stone650)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(isActive ? AppTheme.inverseButtonBackground : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func drawerSecondaryButton(item: NavItem, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            store.closeDrawer()
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: NavIconHelper.systemName(for: item.icon))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.stone500)
                    .frame(width: 16)
                    .padding(.top, 2)
                Text(item.label)
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(isActive ? AppTheme.stone900 : AppTheme.stone750)
                    .multilineTextAlignment(.leading)
                Spacer()
                if let badge = item.badge {
                    Text(badge.uppercased())
                        .font(.web(size: 8, weight: .bold))
                        .foregroundStyle(AppTheme.stone550)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(AppTheme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(AppTheme.border))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isActive ? AppTheme.stone100 : AppTheme.stone50.opacity(0.5))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isActive ? AppTheme.stone300 : AppTheme.borderLight))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
