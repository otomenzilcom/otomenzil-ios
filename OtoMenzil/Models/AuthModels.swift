import Foundation

struct UserProfile: Decodable, Hashable {
    let username: String
    let email: String
    let memberSlug: String?
    let canChangeUsername: Bool?
    let isAdmin: Bool?
    let avatarColor: String?
    let memberSince: String?

    init(
        username: String,
        email: String,
        memberSlug: String? = nil,
        canChangeUsername: Bool? = nil,
        isAdmin: Bool? = nil,
        avatarColor: String? = nil,
        memberSince: String? = nil
    ) {
        self.username = username
        self.email = email
        self.memberSlug = memberSlug
        self.canChangeUsername = canChangeUsername
        self.isAdmin = isAdmin
        self.avatarColor = avatarColor
        self.memberSince = memberSince
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        username = try container.decodeIfPresent(String.self, forKey: .username) ?? "Üye"
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        memberSlug = try container.decodeIfPresent(String.self, forKey: .memberSlug)
        canChangeUsername = Self.decodeFlexibleBool(container, key: .canChangeUsername)
        isAdmin = Self.decodeFlexibleBool(container, key: .isAdmin)
        avatarColor = try container.decodeIfPresent(String.self, forKey: .avatarColor)
        memberSince = try container.decodeIfPresent(String.self, forKey: .memberSince)
    }

    private enum CodingKeys: String, CodingKey {
        case username, email, memberSlug, canChangeUsername, isAdmin, avatarColor, memberSince
    }

    private static func decodeFlexibleBool(_ container: KeyedDecodingContainer<CodingKeys>, key: CodingKeys) -> Bool? {
        if let value = try? container.decode(Bool.self, forKey: key) { return value }
        if let value = try? container.decode(Int.self, forKey: key) { return value != 0 }
        if let value = try? container.decode(String.self, forKey: key) { return value == "1" || value.lowercased() == "true" }
        return nil
    }
}

struct AuthSuccessResponse: Decodable {
    let user: UserProfile
    let favorites: [String]?
    let sessionToken: String?
    let needsUsernameSetup: Bool?
    let isNewUser: Bool?
    let garageCarIds: [String]?
    let primaryGarageCarId: String?
    let garageCars: [CarSummary]?
}

struct AuthMeResponse: Decodable {
    let user: UserProfile?
    let favorites: [String]?
    let garageCarIds: [String]?
    let primaryGarageCarId: String?
    let garageCars: [CarSummary]?
}

struct GarageClientPayload: Decodable {
    let garageCarIds: [String]
    let primaryGarageCarId: String?
    let garageCars: [CarSummary]?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        garageCarIds = try container.decodeIfPresent([String].self, forKey: .garageCarIds) ?? []
        primaryGarageCarId = try container.decodeIfPresent(String.self, forKey: .primaryGarageCarId)
        garageCars = try container.decodeIfPresent([CarSummary].self, forKey: .garageCars)
    }

    private enum CodingKeys: String, CodingKey {
        case garageCarIds, primaryGarageCarId, garageCars
    }
}

struct AuthMessageResponse: Decodable {
    let message: String?
}

struct ProfileUpdateResponse: Decodable {
    let user: UserProfile
    let message: String?
}

struct NonceResponse: Decodable {
    let nonce: String
}

struct MemberSlugCheckResponse: Decodable {
    let memberSlug: String?
    let available: Bool?
}

struct MemberSlugSuggestResponse: Decodable {
    let suggestions: [String]
}

struct AjaxEnvelope<T: Decodable>: Decodable {
    let success: Bool
    let data: T?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = try container.decode(Bool.self, forKey: .success)
        data = try? container.decode(T.self, forKey: .data)
    }

    private enum CodingKeys: String, CodingKey {
        case success, data
    }
}

struct AjaxErrorPayload: Decodable {
    let message: String?
}
