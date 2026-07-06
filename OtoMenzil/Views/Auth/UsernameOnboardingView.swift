import SwiftUI

struct UsernameOnboardingView: View {
    @Bindable var auth: AuthStore

    @State private var memberSlug = ""
    @State private var suggestions: [String] = []
    @State private var slugStatus: SlugStatus = .idle
    @State private var slugMessage = ""
    @State private var errorMessage = ""
    @State private var isSaving = false

    private let api = APIClient()

    private enum SlugStatus {
        case idle, checking, ok, error
    }

    private var fullName: String {
        auth.currentUser?.username ?? ""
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
                    errorBanner
                    slugField
                    suggestionsRow
                    submitButton
                }
                .padding(24)
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 20)
            .shadow(color: .black.opacity(0.2), radius: 28, y: 12)
        }
        .task { await loadSuggestions() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.web(size: 11, weight: .bold))
                Text("Profil kullanıcı adı")
                    .font(.web(size: 10, weight: .black))
                    .tracking(1.2)
            }
            .foregroundStyle(AppTheme.emerald700)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(AppTheme.emerald50)
            .overlay(Capsule().stroke(AppTheme.emerald100))
            .clipShape(Capsule())

            Text("Kullanıcı adını belirle")
                .font(.web(size: 20, weight: .black))
                .foregroundStyle(AppTheme.stone900)

            Text("Google ile giriş yaptınız. Profil adresiniz için bir kullanıcı adı seçin — yalnızca harf, rakam ve tire.")
                .font(.web(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.stone500)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var errorBanner: some View {
        if !errorMessage.isEmpty {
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

    private var slugField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("KULLANICI ADI")
                .font(.web(size: 9, weight: .black))
                .foregroundStyle(AppTheme.stone450)

            HStack(spacing: 10) {
                Image(systemName: "at")
                    .foregroundStyle(AppTheme.stone400)
                TextField("ornek-kullanici", text: $memberSlug)
                    .font(.web(size: 13, weight: .semibold))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: memberSlug) { _, newValue in
                        let normalized = normalizeSlug(newValue)
                        if normalized != newValue { memberSlug = normalized }
                        slugStatus = .idle
                    }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.stone50)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .onSubmit { Task { await checkSlug(memberSlug) } }

            Text(statusLine)
                .font(.web(size: 10, weight: .bold))
                .foregroundStyle(statusColor)

            if !memberSlug.isEmpty {
                Text("/uye/\(memberSlug)/")
                    .font(.web(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.stone500)
            }
        }
    }

    private var statusLine: String {
        switch slugStatus {
        case .checking: return "Kontrol ediliyor…"
        case .ok: return slugMessage.isEmpty ? "Kullanıcı adı uygun." : slugMessage
        case .error: return slugMessage.isEmpty ? "Geçerli bir kullanıcı adı seçin." : slugMessage
        case .idle: return slugMessage.isEmpty ? "Profil adresi: /uye/kullanici-adin/" : slugMessage
        }
    }

    private var statusColor: Color {
        switch slugStatus {
        case .error: return AppTheme.red600
        case .ok: return AppTheme.emerald600
        default: return AppTheme.stone500
        }
    }

    @ViewBuilder
    private var suggestionsRow: some View {
        if !suggestions.isEmpty {
            FlowWrap(spacing: 8) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        memberSlug = suggestion
                        Task { await checkSlug(suggestion) }
                    } label: {
                        Text("@\(suggestion)")
                            .font(.web(size: 10, weight: .bold))
                            .foregroundStyle(AppTheme.emerald700)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.emerald50)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.emerald100))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var submitButton: some View {
        Button {
            Task { await submit() }
        } label: {
            HStack(spacing: 8) {
                if isSaving {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "checkmark")
                        .font(.web(size: 12, weight: .bold))
                }
                Text("Kullanıcı adını kaydet ve devam et")
                    .font(.web(size: 11, weight: .black))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.emerald600)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(isSaving || slugStatus == .checking)
    }

    @MainActor
    private func loadSuggestions() async {
        guard fullName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 else { return }
        guard let nonce = await auth.fetchFreshNonce() else { return }
        if let response = try? await api.suggestMemberSlugs(fullName: fullName, nonce: nonce),
           !response.suggestions.isEmpty {
            suggestions = response.suggestions
            if memberSlug.isEmpty, let first = response.suggestions.first {
                memberSlug = first
                slugStatus = .ok
                slugMessage = "Önerilen kullanıcı adı seçildi."
            }
        }
    }

    @MainActor
    private func checkSlug(_ raw: String) async -> Bool {
        let normalized = normalizeSlug(raw)
        memberSlug = normalized

        guard normalized.count >= 3 else {
            slugStatus = .error
            slugMessage = "Kullanıcı adı en az 3 karakter olmalı. Yalnızca harf, rakam ve tire."
            return false
        }

        guard let nonce = await auth.fetchFreshNonce() else { return false }
        slugStatus = .checking

        do {
            let response = try await api.checkMemberSlug(normalized, nonce: nonce)
            if response.available == false {
                slugStatus = .error
                slugMessage = "Bu kullanıcı adı kullanılamaz."
                return false
            }
            slugStatus = .ok
            slugMessage = "Kullanıcı adı uygun."
            return true
        } catch {
            slugStatus = .error
            slugMessage = error.localizedDescription
            return false
        }
    }

    @MainActor
    private func submit() async {
        errorMessage = ""
        guard await checkSlug(memberSlug) else {
            errorMessage = slugMessage.isEmpty ? "Geçerli bir kullanıcı adı seçin." : slugMessage
            return
        }

        guard let nonce = await auth.fetchFreshNonce() else { return }
        isSaving = true
        defer { isSaving = false }

        do {
            let response = try await api.setupUsername(memberSlug: normalizeSlug(memberSlug), nonce: nonce)
            auth.completeUsernameSetup(user: response.user)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func normalizeSlug(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9-]+", with: "-", options: .regularExpression)
            .replacingOccurrences(of: "-{2,}", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}

private struct FlowWrap<Content: View>: View {
    var spacing: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: spacing)], spacing: spacing) {
            content()
        }
    }
}
