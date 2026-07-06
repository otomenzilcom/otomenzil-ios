import Foundation
import Observation

@Observable
final class AuthStore {
    var currentUser: UserProfile?
    var favorites: [String] = []
    var garageCarIds: [String] = []
    var primaryGarageCarId: String = ""
    var garageCarSummaries: [String: CarSummary] = [:]
    var busyGarageCarIds: Set<String> = []
    var busyGarageCarActions: [String: String] = [:]
    var showModal = false
    var authMessage: String?
    var isSubmitting = false
    var lastError: String?
    var showSuccess = false
    var pendingGarageOnboarding = false
    var pendingUsernameSetup = false
    var logoutToastMessage: String?
    var favoriteToastMessage: String?

    private var nonce: String?
    private var nonceFetchedAt: Date?
    private let nonceTTL: TimeInterval = 900
    private var sessionToken: String?
    private let api = APIClient()

    var isLoggedIn: Bool { currentUser != nil }

    init() {
        if let restored = LocalAuthSession.restore() {
            currentUser = restored.user
            favorites = restored.favorites
            garageCarIds = restored.garageCarIds
            primaryGarageCarId = restored.primaryGarageCarId
            sessionToken = restored.token
        }
    }

    func openAuth(message: String? = nil) {
        authMessage = message
        showModal = true
        lastError = nil
    }

    func closeAuth() {
        showModal = false
        authMessage = nil
        lastError = nil
    }

    @MainActor
    func bootstrap(nonceFromSettings: String?) async {
        if let restored = LocalAuthSession.restore() {
            if currentUser == nil { currentUser = restored.user }
            if favorites.isEmpty { favorites = restored.favorites }
            if garageCarIds.isEmpty { garageCarIds = restored.garageCarIds }
            if primaryGarageCarId.isEmpty { primaryGarageCarId = restored.primaryGarageCarId }
            if sessionToken?.isEmpty != false, !restored.token.isEmpty { sessionToken = restored.token }
        }

        if let nonceFromSettings, !nonceFromSettings.isEmpty {
            nonce = nonceFromSettings
        }

        if APIClient.authToken == nil, let token = sessionToken, !token.isEmpty {
            APIClient.authToken = token
        }

        guard currentUser != nil || sessionToken?.isEmpty == false else {
            if let nonceFromSettings, !nonceFromSettings.isEmpty {
                nonce = nonceFromSettings
            }
            return
        }

        if nonce == nil {
            _ = await fetchFreshNonce()
        }

        if let session = try? await api.fetchCurrentUser(), let user = session.user {
            applySession(
                user: user,
                favorites: session.favorites ?? favorites,
                garageCarIds: session.garageCarIds ?? garageCarIds,
                primaryGarageCarId: session.primaryGarageCarId ?? primaryGarageCarId,
                token: sessionToken?.isEmpty == false ? sessionToken : APIClient.authToken
            )
            if let cars = session.garageCars {
                mergeGarageSummaries(cars)
            }
        }
    }

    @MainActor
    func login(email: String, password: String) async {
        isSubmitting = true
        lastError = nil
        defer { isSubmitting = false }

        do {
            guard let freshNonce = await fetchFreshNonce(), !freshNonce.isEmpty else {
                lastError = "Güvenlik anahtarı alınamadı."
                return
            }
            let result = try await api.login(email: email, password: password, nonce: freshNonce)
            applySession(user: result.user, favorites: result.favorites ?? [], token: result.sessionToken)
            applyGaragePayload(from: result)
            showSuccess = true
            try? await Task.sleep(for: .milliseconds(350))
            showSuccess = false
            closeAuth()
        } catch {
            lastError = error.localizedDescription
        }
    }

    @MainActor
    func register(fullName: String, email: String, password: String, memberSlug: String) async {
        isSubmitting = true
        lastError = nil
        defer { isSubmitting = false }

        do {
            guard let freshNonce = await fetchFreshNonce(), !freshNonce.isEmpty else {
                lastError = "Güvenlik anahtarı alınamadı."
                return
            }
            let result = try await api.register(
                fullName: fullName,
                email: email,
                password: password,
                memberSlug: memberSlug,
                nonce: freshNonce
            )
            applySession(user: result.user, favorites: result.favorites ?? [], token: result.sessionToken)
            applyGaragePayload(from: result)
            showSuccess = true
            try? await Task.sleep(for: .milliseconds(350))
            showSuccess = false
            closeAuth()
            pendingGarageOnboarding = true
        } catch {
            lastError = error.localizedDescription
        }
    }

    @MainActor
    func dismissGarageOnboarding() {
        pendingGarageOnboarding = false
    }

    @MainActor
    func dismissUsernameSetup() {
        pendingUsernameSetup = false
    }

    @MainActor
    func completeUsernameSetup(user: UserProfile) {
        applySession(
            user: user,
            favorites: favorites,
            garageCarIds: garageCarIds,
            primaryGarageCarId: primaryGarageCarId,
            token: sessionToken
        )
        pendingUsernameSetup = false
        pendingGarageOnboarding = true
    }

    @MainActor
    func logout(store: AppNavigationStore? = nil) async {
        do {
            try await refreshNonceIfNeeded()
            try await api.logout(nonce: nonce ?? "")
        } catch {}
        currentUser = nil
        favorites = []
        garageCarIds = []
        primaryGarageCarId = ""
        garageCarSummaries = [:]
        busyGarageCarIds = []
        busyGarageCarActions = [:]
        pendingUsernameSetup = false
        pendingGarageOnboarding = false
        sessionToken = nil
        LocalAuthSession.clear()
        store?.navigate(.home)
        store?.closeOverlay()
        store?.drawerOpen = false
        logoutToastMessage = "Çıkış yapıldı"
    }

    func isFavorite(_ carID: String) -> Bool {
        favorites.contains(carID)
    }

    func isInGarage(_ carID: String) -> Bool {
        garageCarIds.contains(carID)
    }

    func primaryGarageCar(from store: AppNavigationStore) -> CarSummary? {
        let id = primaryGarageCarId.isEmpty ? garageCarIds.first : primaryGarageCarId
        guard let id else { return nil }
        if let cached = garageCarSummaries[id] { return cached }
        if let summary = store.carSummary(for: id) {
            garageCarSummaries[id] = summary
            return summary
        }
        return nil
    }

    func garageCars(from store: AppNavigationStore) -> [CarSummary] {
        garageCarIds.compactMap { id in
            if let cached = garageCarSummaries[id] { return cached }
            if let summary = store.carSummary(for: id) {
                garageCarSummaries[id] = summary
                return summary
            }
            return nil
        }
    }

    @MainActor
    func toggleFavorite(_ carID: String) async {
        guard isLoggedIn else {
            openAuth(message: "Favorilere eklemek için giriş yapın.")
            return
        }

        var updated = favorites
        let wasFavorite = updated.contains(carID)
        if wasFavorite {
            updated.removeAll { $0 == carID }
        } else {
            updated.append(carID)
        }
        favorites = updated

        do {
            try await refreshNonceIfNeeded()
            let saved = try await api.saveFavorites(updated, nonce: nonce ?? "")
            favorites = saved.isEmpty && !updated.isEmpty ? updated : saved
            persistSession()
            favoriteToastMessage = wasFavorite ? "Favorilerden çıkarıldı." : "Favorilerinize eklendi."
        } catch {
            lastError = error.localizedDescription
            persistSession()
        }
    }

    @MainActor
    func toggleGarageCar(_ carID: String, store: AppNavigationStore? = nil) async {
        guard isLoggedIn else {
            openAuth(message: "Aracını garajına eklemek için giriş yapın.")
            return
        }
        guard !busyGarageCarIds.contains(carID) else { return }

        let wasInGarage = isInGarage(carID)
        let action = wasInGarage ? "remove" : "add"
        let previousIds = garageCarIds
        let previousPrimary = primaryGarageCarId
        let previousSummaries = garageCarSummaries

        if wasInGarage {
            garageCarIds.removeAll { $0 == carID }
            if primaryGarageCarId == carID {
                primaryGarageCarId = garageCarIds.first ?? ""
            }
            garageCarSummaries.removeValue(forKey: carID)
        } else {
            garageCarIds.append(carID)
            if garageCarIds.count == 1 || primaryGarageCarId.isEmpty {
                primaryGarageCarId = carID
            }
            if let store, let summary = store.carSummary(for: carID) {
                garageCarSummaries[carID] = summary
            }
        }
        persistSession()

        do {
            let payload = try await api.mutateGarage(carId: carID, action: action)
            applyGaragePayload(payload)
        } catch {
            do {
                try await refreshNonceIfNeeded()
                let payload = try await api.mutateGarage(carId: carID, action: action)
                applyGaragePayload(payload)
            } catch {
                garageCarIds = previousIds
                primaryGarageCarId = previousPrimary
                garageCarSummaries = previousSummaries
                lastError = error.localizedDescription
                persistSession()
            }
        }
    }

    @MainActor
    func setPrimaryGarageCar(_ carID: String) async {
        guard isInGarage(carID), !busyGarageCarIds.contains(carID) else { return }
        await mutateGarage(carID: carID, action: "setPrimary")
    }

    @MainActor
    private func mutateGarage(carID: String, action: String) async {
        let previousPrimary = primaryGarageCarId
        busyGarageCarIds.insert(carID)
        defer { busyGarageCarIds.remove(carID) }

        if action == "setPrimary" {
            primaryGarageCarId = carID
            persistSession()
        }

        do {
            try await refreshNonceIfNeeded()
            let payload = try await api.mutateGarage(carId: carID, action: action)
            applyGaragePayload(payload)
        } catch {
            if action == "setPrimary" {
                primaryGarageCarId = previousPrimary
                persistSession()
            }
            lastError = error.localizedDescription
            await refreshGarageFromServer()
        }
    }

    @MainActor
    private func refreshGarageFromServer() async {
        guard isLoggedIn else { return }
        if let payload = try? await api.fetchGarage() {
            applyGaragePayload(payload)
        }
    }

    @MainActor
    func googleLogin(credential: String) async {
        isSubmitting = true
        lastError = nil
        defer { isSubmitting = false }

        do {
            guard let freshNonce = await fetchFreshNonce(), !freshNonce.isEmpty else {
                lastError = "Güvenlik anahtarı alınamadı."
                return
            }
            let result = try await api.googleAuth(credential: credential, nonce: freshNonce)
            applySession(user: result.user, favorites: result.favorites ?? [], token: result.sessionToken)
            applyGaragePayload(from: result)
            showSuccess = true
            try? await Task.sleep(for: .milliseconds(350))
            showSuccess = false
            closeAuth()

            if result.needsUsernameSetup == true {
                pendingUsernameSetup = true
            } else if result.isNewUser == true {
                pendingGarageOnboarding = true
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    @MainActor
    func forgotPassword(email: String) async -> String? {
        isSubmitting = true
        lastError = nil
        defer { isSubmitting = false }

        do {
            try await refreshNonceIfNeeded()
            return try await api.forgotPassword(email: email, nonce: nonce ?? "")
        } catch {
            lastError = error.localizedDescription
            return nil
        }
    }

    func currentNonce() async -> String? {
        if let nonce, let nonceFetchedAt, Date().timeIntervalSince(nonceFetchedAt) < nonceTTL {
            return nonce
        }
        return await fetchFreshNonce()
    }

    @MainActor
    func fetchFreshNonce() async -> String? {
        do {
            nonce = try await api.fetchAuthNonce()
            nonceFetchedAt = Date()
            return nonce
        } catch {
            return nonce
        }
    }

    @MainActor
    private func refreshNonceIfNeeded() async throws {
        if let nonce, let nonceFetchedAt, Date().timeIntervalSince(nonceFetchedAt) < nonceTTL {
            return
        }
        nonce = try await api.fetchAuthNonce()
        nonceFetchedAt = Date()
    }

    @MainActor
    private func applySession(user: UserProfile, favorites: [String], token: String?) {
        applySession(user: user, favorites: favorites, garageCarIds: garageCarIds, primaryGarageCarId: primaryGarageCarId, token: token)
    }

    @MainActor
    private func applySession(
        user: UserProfile,
        favorites: [String],
        garageCarIds: [String],
        primaryGarageCarId: String,
        token: String?
    ) {
        currentUser = user
        let mergedFavorites = favorites.isEmpty && !self.favorites.isEmpty ? self.favorites : favorites
        self.favorites = mergedFavorites
        if !garageCarIds.isEmpty || self.garageCarIds.isEmpty {
            self.garageCarIds = garageCarIds
        }
        if !primaryGarageCarId.isEmpty || self.primaryGarageCarId.isEmpty {
            self.primaryGarageCarId = primaryGarageCarId
        }
        let resolvedToken: String? = {
            if let token, !token.isEmpty { return token }
            if let sessionToken, !sessionToken.isEmpty { return sessionToken }
            if let apiToken = APIClient.authToken, !apiToken.isEmpty { return apiToken }
            return nil
        }()
        sessionToken = resolvedToken
        if let resolvedToken, !resolvedToken.isEmpty {
            APIClient.authToken = resolvedToken
        }
        persistSession()
    }

    @MainActor
    private func applyGaragePayload(_ payload: GarageClientPayload) {
        garageCarIds = payload.garageCarIds
        primaryGarageCarId = payload.primaryGarageCarId ?? ""
        if let cars = payload.garageCars {
            mergeGarageSummaries(cars)
        }
        persistSession()
    }

    @MainActor
    private func applyGaragePayload(from response: AuthSuccessResponse) {
        if let ids = response.garageCarIds {
            garageCarIds = ids
        }
        if let primary = response.primaryGarageCarId {
            primaryGarageCarId = primary
        }
        if let cars = response.garageCars {
            mergeGarageSummaries(cars)
        }
        persistSession()
    }

    @MainActor
    private func mergeGarageSummaries(_ cars: [CarSummary]) {
        for car in cars {
            garageCarSummaries[car.id] = car
        }
    }

    @MainActor
    private func persistSession() {
        guard let user = currentUser else { return }
        LocalAuthSession.save(
            user: user,
            favorites: favorites,
            garageCarIds: garageCarIds,
            primaryGarageCarId: primaryGarageCarId,
            sessionToken: sessionToken ?? APIClient.authToken ?? ""
        )
    }

    @MainActor
    func updateProfile(
        username: String,
        email: String,
        currentPassword: String,
        newPassword: String,
        avatarColor: String
    ) async -> String? {
        isSubmitting = true
        lastError = nil
        defer { isSubmitting = false }

        do {
            try await refreshNonceIfNeeded()
            let updated = try await api.updateProfile(
                username: username,
                email: email,
                currentPassword: currentPassword,
                newPassword: newPassword,
                avatarColor: avatarColor,
                nonce: nonce ?? ""
            )
            applySession(
                user: updated.user,
                favorites: favorites,
                garageCarIds: garageCarIds,
                primaryGarageCarId: primaryGarageCarId,
                token: sessionToken
            )
            return updated.message ?? "Hesap bilgileriniz kaydedildi."
        } catch {
            lastError = error.localizedDescription
            return nil
        }
    }
}
