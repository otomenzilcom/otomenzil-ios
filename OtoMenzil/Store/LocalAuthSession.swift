import Foundation

struct StoredAuthSession: Codable {
    let user: StoredUserProfile
    let favorites: [String]
    let garageCarIds: [String]
    let primaryGarageCarId: String
    let sessionToken: String
    let savedAt: Date
}

struct StoredUserProfile: Codable, Hashable {
    let username: String
    let email: String
    let memberSlug: String?
    let canChangeUsername: Bool?
    let isAdmin: Bool?
    let avatarColor: String?
    let memberSince: String?

    init(user: UserProfile) {
        username = user.username
        email = user.email
        memberSlug = user.memberSlug
        canChangeUsername = user.canChangeUsername
        isAdmin = user.isAdmin
        avatarColor = user.avatarColor
        memberSince = user.memberSince
    }

    var profile: UserProfile {
        UserProfile(
            username: username,
            email: email,
            memberSlug: memberSlug,
            canChangeUsername: canChangeUsername,
            isAdmin: isAdmin,
            avatarColor: avatarColor,
            memberSince: memberSince
        )
    }
}

enum LocalAuthSession {
    private static let storageKey = "otomenzil.auth.session"

    static func save(
        user: UserProfile,
        favorites: [String],
        garageCarIds: [String],
        primaryGarageCarId: String,
        sessionToken: String?
    ) {
        let token = sessionToken?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let payload = StoredAuthSession(
            user: StoredUserProfile(user: user),
            favorites: favorites,
            garageCarIds: garageCarIds,
            primaryGarageCarId: primaryGarageCarId,
            sessionToken: token,
            savedAt: Date()
        )
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        if !token.isEmpty {
            APIClient.authToken = token
        }
    }

    static func restore() -> (user: UserProfile, favorites: [String], garageCarIds: [String], primaryGarageCarId: String, token: String)? {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let payload = try? JSONDecoder().decode(StoredAuthSession.self, from: data) else {
            if let legacy = restoreLegacy() {
                return legacy
            }
            return nil
        }
        if !payload.sessionToken.isEmpty {
            APIClient.authToken = payload.sessionToken
        }
        return (
            payload.user.profile,
            payload.favorites,
            payload.garageCarIds,
            payload.primaryGarageCarId,
            payload.sessionToken
        )
    }

    private static func restoreLegacy() -> (user: UserProfile, favorites: [String], garageCarIds: [String], primaryGarageCarId: String, token: String)? {
        struct LegacyStoredAuthSession: Codable {
            let user: StoredUserProfile
            let favorites: [String]
            let sessionToken: String
        }
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let payload = try? JSONDecoder().decode(LegacyStoredAuthSession.self, from: data) else {
            return nil
        }
        if !payload.sessionToken.isEmpty {
            APIClient.authToken = payload.sessionToken
        }
        return (payload.user.profile, payload.favorites, [], "", payload.sessionToken)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: storageKey)
        APIClient.authToken = nil
    }
}
