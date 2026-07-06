import SwiftUI

struct AuthModalView: View {
    @Bindable var auth: AuthStore
    var googleClientId: String?
    @State private var tab: AuthTab = .signin
    @State private var email = ""
    @State private var password = ""
    @State private var fullName = ""
    @State private var memberSlug = ""
    @State private var slugSuggestions: [String] = []
    @State private var slugStatus: SlugStatus = .idle
    @State private var slugMessage = ""
    @State private var showPassword = false
    @State private var resetSuccessMessage: String?
    @State private var resolvedGoogleClientId: String?

    private var effectiveGoogleClientId: String? {
        if let resolvedGoogleClientId, !resolvedGoogleClientId.isEmpty { return resolvedGoogleClientId }
        if let googleClientId, !googleClientId.isEmpty { return googleClientId }
        return nil
    }

    enum AuthTab {
        case signin, signup, forgot
    }

    private enum SlugStatus {
        case idle, checking, ok, error
    }

    var body: some View {
        ZStack {
            AppTheme.stone950.opacity(0.6)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture { auth.closeAuth() }

            VStack(spacing: 0) {
                AppTheme.emerald500
                    .frame(height: 6)

                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 0) {
                        brandHeader
                        contentArea
                    }

                    Button { auth.closeAuth() } label: {
                        Image(systemName: "xmark")
                            .font(.web(size: 14, weight: .bold))
                            .foregroundStyle(AppTheme.stone550)
                            .frame(width: 32, height: 32)
                            .background(AppTheme.stone50)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.top, 20)
                    .padding(.trailing, 20)
                }
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius))
            .padding(.horizontal, 20)
            .shadow(color: .black.opacity(0.15), radius: 24, y: 8)
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 16)
                .fill(AppTheme.emerald50)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: "checkmark.shield.fill")
                        .font(.web(size: 20, weight: .bold))
                        .foregroundStyle(AppTheme.emerald600)
                )
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.emerald100))

            Text(headerTitle)
                .font(.web(size: 17, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .textCase(.uppercase)

            if let message = auth.authMessage {
                Text("🔐 \(message)")
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.emerald700)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.emerald50.opacity(0.7))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald250))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Text("otoMenzil — Elektrikli Araç Karşılaştırma")
                    .font(.web(size: 10.5, weight: .bold))
                    .foregroundStyle(AppTheme.stone450)
                    .textCase(.uppercase)
                    .tracking(0.8)
            }
        }
        .padding(.top, 28)
        .padding(.bottom, 20)
        .padding(.horizontal, 24)
    }

    private var headerTitle: String {
        switch tab {
        case .signin: return "Üye Girişi"
        case .signup: return "Yeni Üyelik"
        case .forgot: return "Şifre Sıfırlama"
        }
    }

    @ViewBuilder
    private var contentArea: some View {
        if auth.showSuccess {
            successView
        } else {
            VStack(spacing: 16) {
                tabSwitcher
                errorBanner
                resetSuccessBanner
                formContent
                footerNote
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private var successView: some View {
        VStack(spacing: 14) {
            Circle()
                .fill(AppTheme.emerald50)
                .frame(width: 56, height: 56)
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.web(size: 24, weight: .bold))
                        .foregroundStyle(AppTheme.emerald600)
                )
                .overlay(Circle().stroke(AppTheme.emerald100))
            Text("GİRİŞ BAŞARILI! YÖNLENDİRİLİYORSUNUZ...")
                .font(.web(size: 11, weight: .black))
                .foregroundStyle(AppTheme.stone900)
                .tracking(1)
            Text("Üye yetkileriniz aktif edildi.")
                .font(.web(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.stone400)
        }
        .padding(.vertical, 32)
    }

    @ViewBuilder
    private var tabSwitcher: some View {
        if tab == .forgot {
            Button {
                tab = .signin
                auth.lastError = nil
                resetSuccessMessage = nil
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.left")
                        .font(.web(size: 12, weight: .bold))
                    Text("GİRİŞ EKRANINA DÖN")
                        .font(.web(size: 10.5, weight: .black))
                }
                .foregroundStyle(AppTheme.stone600)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 0) {
                tabButton("GİRİŞ YAP", active: tab == .signin) {
                    tab = .signin
                    auth.lastError = nil
                    resetSlugState()
                }
                tabButton("HIZLI ÜYE OL", active: tab == .signup) {
                    tab = .signup
                    auth.lastError = nil
                    resetSlugState()
                }
            }
            .padding(4)
            .background(AppTheme.stone100.opacity(0.9))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func tabButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.web(size: 11, weight: .black))
                .tracking(0.6)
                .foregroundStyle(active ? .white : AppTheme.stone550)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(active ? AppTheme.stone950 : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var errorBanner: some View {
        if let error = auth.lastError {
            Text(error)
                .font(.web(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.red600)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AppTheme.dangerBackground)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.dangerBorder))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private var resetSuccessBanner: some View {
        if let resetSuccessMessage {
            VStack(spacing: 8) {
                Text(resetSuccessMessage)
                    .font(.web(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.emerald700)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    tab = .signin
                    self.resetSuccessMessage = nil
                } label: {
                    Text("ŞİMDİ GİRİŞ YAP")
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(AppTheme.stone950)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(AppTheme.emerald50)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.emerald100))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private var formContent: some View {
        VStack(spacing: 14) {
            if tab == .forgot {
                authField(title: "Kayıtlı E-posta Adresi", text: $email, icon: "envelope.fill", keyboard: .emailAddress, placeholder: "ornek@ornek.com")
                submitButton("ŞİFREMİ SIFIRLA") {
                    Task {
                        resetSuccessMessage = await auth.forgotPassword(email: email)
                    }
                }
            } else {
                if tab == .signup {
                    authField(title: "Ad Soyad", text: $fullName, icon: "person.fill", placeholder: "Adınız ve soyadınız...")
                        .onChange(of: fullName) { _, value in
                            scheduleSlugSuggestions(for: value)
                        }
                    memberSlugField
                }
                authField(title: tab == .signin ? "E-posta veya kullanıcı adı" : "E-posta Adresi", text: $email, icon: "envelope.fill", keyboard: tab == .signin ? .default : .emailAddress, placeholder: tab == .signin ? "@kullanici veya ornek@ornek.com" : "ornek@ornek.com")
                authSecureField

                submitButton(tab == .signin ? "OTURUMU AÇ" : "KAYIT YAP VE BAŞLA") {
                    Task {
                        if tab == .signin {
                            await auth.login(email: email, password: password)
                        } else {
                            let normalized = normalizeSlugInput(memberSlug)
                            guard normalized.count >= 3 else {
                                slugStatus = .error
                                slugMessage = "Kullanıcı adı en az 3 karakter olmalı. Yalnızca harf, rakam ve tire kullanın."
                                return
                            }
                            guard await checkMemberSlug(normalized) else { return }
                            await auth.register(
                                fullName: fullName,
                                email: email,
                                password: password,
                                memberSlug: normalized
                            )
                        }
                    }
                }

                orDivider

                if let effectiveGoogleClientId {
                    GoogleSignInRow(
                        clientId: effectiveGoogleClientId,
                        mode: tab == .signup ? "signup" : "signin"
                    ) { credential in
                        Task { await auth.googleLogin(credential: credential) }
                    }
                } else {
                    Text("Google ile giriş yapılandırması yükleniyor…")
                        .font(.web(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.stone450)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
            }
        }
        .task {
            guard effectiveGoogleClientId == nil else { return }
            if let settings = try? await APIClient().fetchSettings(),
               let id = settings.googleClientId,
               !id.isEmpty {
                resolvedGoogleClientId = id
            }
        }
    }

    private var orDivider: some View {
        HStack {
            Rectangle().fill(AppTheme.border).frame(height: 1)
            Text("VEYA")
                .font(.web(size: 10, weight: .bold))
                .foregroundStyle(AppTheme.stone400)
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
        .padding(.vertical, 4)
    }

    private var footerNote: some View {
        HStack {
            Text("Güvenli Oturum Açma")
            Spacer()
            Text("TLS 1.3 Korumalı")
        }
        .font(.web(size: 9.5, weight: .bold))
        .foregroundStyle(AppTheme.stone450)
        .padding(.top, 8)
        .overlay(alignment: .top) {
            Rectangle().fill(AppTheme.border).frame(height: 1).offset(y: -4)
        }
    }

    private func submitButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if auth.isSubmitting {
                    ProgressView().tint(.white)
                } else {
                    Text(title)
                        .font(.web(size: 12, weight: .black))
                        .tracking(1.2)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.emerald600)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: AppTheme.emerald600.opacity(0.25), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(auth.isSubmitting)
    }

    private func authField(
        title: String,
        text: Binding<String>,
        icon: String,
        keyboard: UIKeyboardType = .default,
        placeholder: String = ""
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone450)
                .tracking(0.6)
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.web(size: 14))
                    .foregroundStyle(AppTheme.stone400)
                TextField(placeholder.isEmpty ? title : placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .keyboardType(keyboard)
                    .autocorrectionDisabled()
                    .font(.web(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.stone800)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.inputBackground)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var authSecureField: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("ŞİFRE")
                    .font(.web(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.stone450)
                    .tracking(0.6)
                Spacer()
                if tab == .signin {
                    Button {
                        tab = .forgot
                        auth.lastError = nil
                    } label: {
                        Text("Şifremi Unuttum?")
                            .font(.web(size: 9, weight: .black))
                            .foregroundStyle(AppTheme.emerald600)
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 10) {
                Image(systemName: "lock.fill")
                    .font(.web(size: 14))
                    .foregroundStyle(AppTheme.stone400)
                Group {
                    if showPassword {
                        TextField("••••••", text: $password)
                    } else {
                        SecureField("••••••", text: $password)
                    }
                }
                .font(.web(size: 12, weight: .semibold))
                Button { showPassword.toggle() } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundStyle(AppTheme.stone400)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.inputBackground)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var memberSlugField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PROFİL KULLANICI ADI")
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone450)
                .tracking(0.6)

            HStack(spacing: 10) {
                Image(systemName: "at")
                    .font(.web(size: 14))
                    .foregroundStyle(AppTheme.stone400)
                TextField("kullanici-adi", text: $memberSlug)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.web(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.stone800)
                    .focused($memberSlugFocused)
                    .onChange(of: memberSlug) { _, value in
                        let normalized = normalizeSlugInput(value)
                        if normalized != value { memberSlug = normalized }
                    }
                    .onSubmit {
                        Task { _ = await checkMemberSlug(memberSlug) }
                    }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.inputBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(slugBorderColor, lineWidth: slugStatus == .ok ? 1.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .onChange(of: memberSlug) { _, _ in
                if slugStatus != .checking { slugStatus = .idle }
            }
            .onChange(of: memberSlugFocused) { _, focused in
                if !focused {
                    Task { _ = await checkMemberSlug(memberSlug) }
                }
            }

            if !slugSuggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(slugSuggestions, id: \.self) { suggestion in
                            Button {
                                memberSlug = suggestion
                                slugStatus = .ok
                                slugMessage = "Önerilen kullanıcı adı seçildi."
                            } label: {
                                Text(suggestion)
                                    .font(.web(size: 10, weight: .bold))
                                    .foregroundStyle(AppTheme.emerald700)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(AppTheme.emerald50)
                                    .overlay(Capsule().stroke(AppTheme.emerald100))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if !memberSlug.isEmpty {
                Text("Profil adresi: /uye/\(memberSlug)/")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }

            if !slugMessage.isEmpty {
                HStack(spacing: 6) {
                    if slugStatus == .checking {
                        ProgressView().scaleEffect(0.7)
                    }
                    Text(slugMessage)
                        .font(.web(size: 10, weight: .semibold))
                        .foregroundStyle(slugStatus == .error ? AppTheme.red600 : AppTheme.emerald700)
                }
            }
        }
    }

    private var slugBorderColor: Color {
        switch slugStatus {
        case .ok: return AppTheme.emerald500
        case .error: return AppTheme.dangerBorder
        default: return AppTheme.border
        }
    }

    private func normalizeSlugInput(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9-]+", with: "-", options: .regularExpression)
            .replacingOccurrences(of: "-{2,}", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    private func resetSlugState() {
        memberSlug = ""
        slugSuggestions = []
        slugStatus = .idle
        slugMessage = ""
    }

    @State private var slugSuggestionTask: Task<Void, Never>?
    @FocusState private var memberSlugFocused: Bool

    private func scheduleSlugSuggestions(for fullName: String) {
        slugSuggestionTask?.cancel()
        slugSuggestionTask = Task {
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            await loadSlugSuggestions(fullName: fullName)
        }
    }

    @MainActor
    private func loadSlugSuggestions(fullName: String) async {
        guard fullName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 else { return }
        guard let nonce = await auth.fetchFreshNonce() else { return }
        if let response = try? await APIClient().suggestMemberSlugs(fullName: fullName, nonce: nonce),
           !response.suggestions.isEmpty {
            slugSuggestions = response.suggestions
            if memberSlug.isEmpty, let first = response.suggestions.first {
                memberSlug = first
                slugStatus = .ok
                slugMessage = "Önerilen kullanıcı adı seçildi."
            }
        }
    }

    @MainActor
    private func checkMemberSlug(_ slug: String) async -> Bool {
        let normalized = normalizeSlugInput(slug)
        memberSlug = normalized

        if normalized.count < 3 {
            slugStatus = .error
            slugMessage = "Kullanıcı adı en az 3 karakter olmalı. Yalnızca harf, rakam ve tire kullanın."
            return false
        }

        slugStatus = .checking
        slugMessage = "Kontrol ediliyor…"

        guard let nonce = await auth.fetchFreshNonce() else {
            slugStatus = .ok
            slugMessage = "Kullanıcı adı uygun."
            return true
        }

        do {
            _ = try await APIClient().checkMemberSlug(normalized, nonce: nonce)
            slugStatus = .ok
            slugMessage = "Kullanıcı adı uygun."
            return true
        } catch {
            slugStatus = .error
            slugMessage = error.localizedDescription
            return false
        }
    }
}
