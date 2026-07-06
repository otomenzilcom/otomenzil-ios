import SwiftUI

/// Full-screen auth gate on cold start — compact, fits one screen without scroll.
struct AuthLaunchView: View {
    @Bindable var auth: AuthStore
    var googleClientId: String?
    let onContinueAsGuest: () -> Void

    @State private var tab: AuthTab = .signin
    @State private var email = ""
    @State private var password = ""
    @State private var fullName = ""
    @State private var memberSlug = ""
    @State private var showPassword = false
    @State private var resolvedGoogleClientId: String?

    private enum AuthTab { case signin, signup }

    private var effectiveGoogleClientId: String? {
        if let resolvedGoogleClientId, !resolvedGoogleClientId.isEmpty { return resolvedGoogleClientId }
        if let googleClientId, !googleClientId.isEmpty { return googleClientId }
        return nil
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 760

            ZStack {
                AppTheme.pageBackground.ignoresSafeArea()

                RadialGradient(
                    colors: [AppTheme.emerald500.opacity(0.12), .clear],
                    center: UnitPoint(x: 0.85, y: 0.05),
                    startRadius: 0,
                    endRadius: 280
                )
                .ignoresSafeArea()

                VStack(spacing: compact ? 12 : 16) {
                    heroBlock(compact: compact)
                    authCard(compact: compact)
                    guestButton
                }
                .padding(.horizontal, 16)
                .padding(.vertical, compact ? 12 : 20)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .task {
            guard effectiveGoogleClientId == nil else { return }
            if let settings = try? await APIClient().fetchSettings(),
               let clientId = settings.googleClientId, !clientId.isEmpty {
                resolvedGoogleClientId = clientId
            }
        }
    }

    private func heroBlock(compact: Bool) -> some View {
        VStack(spacing: compact ? 10 : 14) {
            VStack(spacing: 4) {
                Text("Türkiye'nin Elektrikli Araç")
                    .font(.web(size: compact ? 20 : 24, weight: .black))
                    .foregroundStyle(AppTheme.stone900)
                    .multilineTextAlignment(.center)
                Text("Karşılaştırma Platformu")
                    .font(.web(size: compact ? 20 : 24, weight: .black))
                    .foregroundStyle(AppTheme.emerald600)
                    .multilineTextAlignment(.center)
                Text("Garajına aracını ekle, yakın şarj istasyonlarını keşfet.")
                    .font(.web(size: compact ? 11 : 12, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
                    .multilineTextAlignment(.center)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(LaunchFeatureCards.items.enumerated()), id: \.offset) { _, item in
                        compactFeatureCard(icon: item.icon, title: item.title, text: item.text, compact: compact)
                    }
                }
            }
        }
    }

    private func compactFeatureCard(icon: String, title: String, text: String, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(AppTheme.emerald600)
            Text(title)
                .font(.web(size: 12, weight: .black))
                .foregroundStyle(AppTheme.stone900)
            Text(text)
                .font(.web(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .lineLimit(compact ? 3 : 4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(width: compact ? 210 : 230, alignment: .topLeading)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func authCard(compact: Bool) -> some View {
        VStack(spacing: compact ? 10 : 14) {
            VStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(AppTheme.emerald500)
                    .frame(height: 5)
                    .padding(.horizontal, -14)
                    .padding(.top, -14)

                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppTheme.emerald50)
                        .frame(width: compact ? 38 : 44, height: compact ? 38 : 44)
                        .overlay(
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: compact ? 16 : 20, weight: .bold))
                                .foregroundStyle(AppTheme.emerald600)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(tab == .signin ? "Üye Girişi" : "Yeni Üyelik")
                            .font(.web(size: compact ? 14 : 16, weight: .black))
                            .foregroundStyle(AppTheme.stone900)
                            .textCase(.uppercase)
                        Text("otoMenzil — Elektrikli Araç Karşılaştırma")
                            .font(.web(size: 9, weight: .bold))
                            .foregroundStyle(AppTheme.stone450)
                            .textCase(.uppercase)
                    }
                    Spacer()
                }
            }

            HStack(spacing: 0) {
                launchTabButton("GİRİŞ YAP", active: tab == .signin) { tab = .signin }
                launchTabButton("HIZLI ÜYE OL", active: tab == .signup) { tab = .signup }
            }
            .padding(3)
            .background(AppTheme.stone100.opacity(0.9))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.borderLight))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            if let error = auth.lastError {
                Text(error)
                    .font(.web(size: 10, weight: .bold))
                    .foregroundStyle(Color(hex: 0xB91C1C))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color(hex: 0xFEF2F2))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0xFECACA)))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if auth.showSuccess {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(AppTheme.emerald600)
                    Text("Giriş başarılı, yönlendiriliyorsunuz…")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .textCase(.uppercase)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else {
                VStack(spacing: compact ? 8 : 10) {
                    if tab == .signup {
                        launchField(title: "Ad Soyad", text: $fullName, placeholder: "Adınız ve soyadınız", compact: compact)
                        launchField(title: "Kullanıcı adı", text: $memberSlug, placeholder: "ornek-kullanici", compact: compact)
                    }
                    launchField(
                        title: tab == .signin ? "E-posta veya kullanıcı adı" : "E-posta",
                        text: $email,
                        placeholder: tab == .signin ? "@kullanici veya ornek@ornek.com" : "ornek@ornek.com",
                        keyboard: tab == .signin ? .default : .emailAddress,
                        compact: compact
                    )
                    launchSecureField(compact: compact)

                    Button {
                        Task { await submit() }
                    } label: {
                        Text(tab == .signin ? "OTURUM AÇ" : "KAYIT OL")
                            .font(.web(size: 11, weight: .black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, compact ? 11 : 13)
                            .background(AppTheme.emerald600)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .disabled(auth.isSubmitting)

                    if let effectiveGoogleClientId {
                        GoogleSignInRow(
                            clientId: effectiveGoogleClientId,
                            mode: tab == .signup ? "signup" : "signin"
                        ) { credential in
                            Task { await auth.googleLogin(credential: credential) }
                        }
                    }
                }
            }
        }
        .padding(compact ? 14 : 16)
        .background(AppTheme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.1), radius: 16, y: 8)
    }

    private var guestButton: some View {
        Button(action: onContinueAsGuest) {
            Text("Ziyaretçi olarak devam et")
                .font(.web(size: 12, weight: .bold))
                .foregroundStyle(AppTheme.stone600)
                .underline()
        }
        .buttonStyle(.plain)
    }

    private func launchTabButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.web(size: 10, weight: .black))
                .foregroundStyle(active ? Color.white : AppTheme.stone550)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(active ? AppTheme.stone950 : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func launchField(
        title: String,
        text: Binding<String>,
        placeholder: String,
        keyboard: UIKeyboardType = .default,
        compact: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .bold))
                .foregroundStyle(AppTheme.stone500)
            TextField("", text: text, prompt: Text(placeholder).foregroundStyle(AppTheme.stone400))
                .font(.web(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.stone900)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 10)
                .padding(.vertical, compact ? 9 : 10)
                .background(AppTheme.inputBackground)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func launchSecureField(compact: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("ŞİFRE")
                .font(.web(size: 9, weight: .bold))
                .foregroundStyle(AppTheme.stone500)
            HStack {
                Group {
                    if showPassword {
                        TextField("", text: $password, prompt: Text("••••••").foregroundStyle(AppTheme.stone400))
                    } else {
                        SecureField("", text: $password, prompt: Text("••••••").foregroundStyle(AppTheme.stone400))
                    }
                }
                .font(.web(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.stone900)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                Button { showPassword.toggle() } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.stone500)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, compact ? 9 : 10)
            .background(AppTheme.inputBackground)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    @MainActor
    private func submit() async {
        auth.lastError = nil
        if tab == .signin {
            await auth.login(email: email, password: password)
        } else {
            let slug = memberSlug
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
                .replacingOccurrences(of: " ", with: "-")
            guard slug.count >= 3 else {
                auth.lastError = "Kullanıcı adı en az 3 karakter olmalı."
                return
            }
            await auth.register(fullName: fullName, email: email, password: password, memberSlug: slug)
        }
    }
}
