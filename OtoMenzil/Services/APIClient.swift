import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case decodingFailed(String)
    case authFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Site adresi hatalı."
        case .badStatus(let code):
            return "Sunucu hatası (\(code))."
        case .decodingFailed(let detail):
            return "Veri okunamadı. (\(detail))"
        case .authFailed(let message):
            return message
        }
    }
}

struct SiteThemeExtras {
    let logoURL: String?
    let tagline: String?
}

struct APIClient {
    static var authToken: String?

    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true
        return URLSession(configuration: config)
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        return decoder
    }()

    func fetchHome() async throws -> HomeResponse {
        try await get("home")
    }

    func fetchCars(fresh: Bool = false) async throws -> [CarSummary] {
        let path = fresh ? "cars?fresh=1" : "cars"
        let response: CarCatalogResponse = try await get(path)
        return response.cars
    }

    func fetchCar(slug: String) async throws -> CarDetail {
        try await get("cars/\(slug)")
    }

    func fetchBlogs() async throws -> [BlogPost] {
        let response: BlogListResponse = try await get("blogs")
        return response.blogs
    }

    func fetchBlog(slug: String) async throws -> BlogPost {
        do {
            return try await get("blogs/\(slug)")
        } catch APIError.badStatus(404) {
            let blogs = try await fetchBlogs()
            if let match = blogs.first(where: { $0.id == slug }) {
                return match
            }
            throw APIError.badStatus(404)
        }
    }

    func fetchSettings() async throws -> MobileAppSettings {
        try await get("settings")
    }

    func fetchBrandLogos() async throws -> [String: String] {
        let response: BrandsResponse = try await get("brands")
        return response.brandLogos
    }

    func fetchAuthNonce() async throws -> String {
        try await warmupWordPressSession()

        if let rest: NonceResponse = try? await get("auth/nonce", fresh: true) {
            return rest.nonce
        }
        let ajax: AjaxEnvelope<NonceResponse> = try await ajaxPost(action: "otomenzil_refresh_nonce")
        guard ajax.success, let nonce = ajax.data?.nonce else {
            throw APIError.authFailed("Güvenlik anahtarı alınamadı.")
        }
        return nonce
    }

    private func warmupWordPressSession() async throws {
        guard let url = URL(string: AppConfig.siteBaseURL + "/") else {
            return
        }

        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        Self.applySiteHeaders(to: &request)
        _ = try await Self.session.data(for: request)
    }

    func fetchCurrentUser() async throws -> AuthMeResponse {
        try await get("auth/me")
    }

    func login(email: String, password: String, nonce: String) async throws -> AuthSuccessResponse {
        do {
            return try await postJSON(
                "auth/login",
                body: ["email": email, "password": password, "nonce": nonce]
            )
        } catch let error as APIError {
            if case .authFailed = error {
                return try await ajaxLogin(email: email, password: password, nonce: nonce)
            }
            throw error
        }
    }

    func register(
        fullName: String,
        email: String,
        password: String,
        memberSlug: String,
        nonce: String
    ) async throws -> AuthSuccessResponse {
        do {
            return try await postJSON(
                "auth/register",
                body: [
                    "fullName": fullName,
                    "email": email,
                    "password": password,
                    "memberSlug": memberSlug,
                    "nonce": nonce,
                ]
            )
        } catch let error as APIError {
            if case .authFailed = error {
                return try await ajaxRegister(
                    fullName: fullName,
                    email: email,
                    password: password,
                    memberSlug: memberSlug,
                    nonce: nonce
                )
            }
            throw error
        }
    }

    func checkMemberSlug(_ memberSlug: String, nonce: String) async throws -> MemberSlugCheckResponse {
        try await postJSON(
            "auth/check-member-slug",
            body: ["memberSlug": memberSlug, "nonce": nonce]
        )
    }

    func suggestMemberSlugs(fullName: String, nonce: String) async throws -> MemberSlugSuggestResponse {
        try await postJSON(
            "auth/suggest-member-slug",
            body: ["fullName": fullName, "nonce": nonce]
        )
    }

    func googleAuth(credential: String, nonce: String) async throws -> AuthSuccessResponse {
        do {
            return try await postJSON(
                "auth/google",
                body: ["credential": credential, "nonce": nonce]
            )
        } catch let error as APIError {
            if case .authFailed = error { throw error }
            return try await ajaxGoogleAuth(credential: credential, nonce: nonce)
        }
    }

    func setupUsername(memberSlug: String, nonce: String) async throws -> ProfileUpdateResponse {
        let ajax: AjaxEnvelope<ProfileUpdateResponse> = try await ajaxPost(
            action: "otomenzil_setup_username",
            fields: ["memberSlug": memberSlug, "nonce": nonce]
        )
        guard ajax.success, let data = ajax.data else {
            throw APIError.authFailed("Kullanıcı adı kaydedilemedi.")
        }
        return data
    }

    func forgotPassword(email: String, nonce: String) async throws -> String {
        do {
            let response: AuthMessageResponse = try await postJSON(
                "auth/forgot-password",
                body: ["email": email, "nonce": nonce]
            )
            return response.message ?? "Şifre sıfırlama bağlantısı e-posta adresinize gönderildi."
        } catch let error as APIError {
            if case .authFailed = error { throw error }
            let ajax: AjaxEnvelope<AuthMessageResponse> = try await ajaxPost(
                action: "otomenzil_forgot_password",
                fields: ["email": email, "nonce": nonce]
            )
            guard ajax.success else {
                throw APIError.authFailed(ajax.data?.message ?? "Şifre sıfırlama başarısız.")
            }
            return ajax.data?.message ?? "Şifre sıfırlama bağlantısı e-posta adresinize gönderildi."
        }
    }

    func logout(nonce: String) async throws {
        _ = try? await postJSON("auth/logout", body: ["nonce": nonce]) as AuthMessageResponse
        _ = try? await ajaxPost(action: "otomenzil_logout", fields: ["nonce": nonce]) as AjaxEnvelope<AuthMessageResponse>
    }

    func updateProfile(
        username: String,
        email: String,
        currentPassword: String,
        newPassword: String,
        avatarColor: String,
        nonce: String
    ) async throws -> ProfileUpdateResponse {
        struct ProfileBody: Encodable {
            let username: String
            let email: String
            let currentPassword: String
            let newPassword: String
            let avatarColor: String
            let nonce: String
        }
        if let response: ProfileUpdateResponse = try? await postEncodable(
            "user/profile",
            body: ProfileBody(
                username: username,
                email: email,
                currentPassword: currentPassword,
                newPassword: newPassword,
                avatarColor: avatarColor,
                nonce: nonce
            )
        ) {
            return response
        }
        let ajax: AjaxEnvelope<ProfileUpdateResponse> = try await ajaxPost(
            action: "otomenzil_update_profile",
            fields: [
                "nonce": nonce,
                "username": username,
                "email": email,
                "currentPassword": currentPassword,
                "newPassword": newPassword,
                "avatarColor": avatarColor,
            ]
        )
        guard ajax.success, let data = ajax.data else {
            throw APIError.authFailed("Profil güncellenemedi.")
        }
        return data
    }

    func fetchGarage() async throws -> GarageClientPayload {
        try await get("user/garage")
    }

    func mutateGarage(carId: String, action: String) async throws -> GarageClientPayload {
        try await editJSON("user/garage", body: ["carId": carId, "action": action])
    }

    /// Engagement ajax — wp-admin yerine REST tercih edilen akışlar dışında kullanılır.
    func performEngagementAjax<T: Decodable>(action: String, fields: [String: String]) async throws -> T {
        guard let url = URL(string: AppConfig.siteBaseURL + "/wp-admin/admin-ajax.php") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        Self.applySiteHeaders(to: &request)

        var items = ["action=\(action)"]
        for (key, value) in fields {
            let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
            items.append("\(key)=\(encoded)")
        }
        request.httpBody = items.joined(separator: "&").data(using: .utf8)

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 499).contains(http.statusCode) else {
            throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }

        if http.statusCode == 401 || http.statusCode == 403,
           let message = Self.parseHtmlError(from: data) {
            throw APIError.authFailed(message)
        }

        if let envelope = try? Self.decoder.decode(EngagementAjaxEnvelope<T>.self, from: data), envelope.success, let payload = envelope.data {
            return payload
        }
        if let message = Self.parseHtmlError(from: data) ?? Self.parseErrorMessage(from: data) {
            throw APIError.authFailed(message)
        }
        throw APIError.authFailed("İşlem başarısız.")
    }

    private static func applySiteHeaders(to request: inout URLRequest) {
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 OtoMenzil/1.0",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue(AppConfig.siteBaseURL + "/", forHTTPHeaderField: "Referer")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("tr-TR,tr;q=0.9", forHTTPHeaderField: "Accept-Language")
        if let token = authToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }

    func postEncodable<T: Encodable, R: Decodable>(_ path: String, body: T) async throws -> R {
        try await sendEncodable(path, method: "POST", body: body)
    }

    func putEncodable<T: Encodable, R: Decodable>(_ path: String, body: T) async throws -> R {
        try await sendEncodable(path, method: "PUT", body: body)
    }

    private func sendEncodable<T: Encodable, R: Decodable>(_ path: String, method: String, body: T) async throws -> R {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: trimmed, relativeTo: AppConfig.apiBaseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        Self.applySiteHeaders(to: &request)

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.badStatus(-1)
        }

        if !(200 ... 299).contains(http.statusCode) {
            if let message = Self.parseHtmlError(from: data) ?? Self.parseErrorMessage(from: data) {
                throw APIError.authFailed(message)
            }
            throw APIError.badStatus(http.statusCode)
        }

        return try decode(data)
    }

    func fetchSiteThemeExtras() async throws -> SiteThemeExtras {
        guard let url = URL(string: AppConfig.siteBaseURL + "/") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        Self.applySiteHeaders(to: &request)

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }

        let html = String(data: data, encoding: .utf8) ?? ""
        return SiteThemeExtras(
            logoURL: SiteDataEnricher.parseLogoURL(from: html),
            tagline: SiteDataEnricher.parseTagline(from: html)
        )
    }

    func get<T: Decodable>(_ path: String, fresh: Bool = false) async throws -> T {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: trimmed, relativeTo: AppConfig.apiBaseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.cachePolicy = fresh ? .reloadIgnoringLocalCacheData : .returnCacheDataElseLoad
        Self.applySiteHeaders(to: &request)

        let (data, response) = try await Self.session.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw APIError.badStatus(-1)
        }

        guard (200 ... 299).contains(http.statusCode) else {
            if let message = Self.parseErrorMessage(from: data) {
                throw APIError.authFailed(message)
            }
            throw APIError.badStatus(http.statusCode)
        }

        return try decode(data)
    }

    private func postJSON<T: Decodable>(_ path: String, body: [String: String]) async throws -> T {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: trimmed, relativeTo: AppConfig.apiBaseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        Self.applySiteHeaders(to: &request)

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.badStatus(-1)
        }

        if !(200 ... 299).contains(http.statusCode) {
            if let message = Self.parseHtmlError(from: data) ?? Self.parseErrorMessage(from: data) {
                throw APIError.authFailed(message)
            }
            throw APIError.badStatus(http.statusCode)
        }

        return try decode(data)
    }

    private func editJSON<T: Decodable>(_ path: String, body: [String: String]) async throws -> T {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: trimmed, relativeTo: AppConfig.apiBaseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        Self.applySiteHeaders(to: &request)

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.badStatus(-1)
        }

        if !(200 ... 299).contains(http.statusCode) {
            if let message = Self.parseHtmlError(from: data) ?? Self.parseErrorMessage(from: data) {
                throw APIError.authFailed(message)
            }
            throw APIError.badStatus(http.statusCode)
        }

        return try decode(data)
    }

    func ajaxPost<T: Decodable>(action: String, fields: [String: String] = [:]) async throws -> T {
        guard let url = URL(string: AppConfig.siteBaseURL + "/wp-admin/admin-ajax.php") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        Self.applySiteHeaders(to: &request)

        var items = ["action=\(action)"]
        for (key, value) in fields {
            let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
            items.append("\(key)=\(encoded)")
        }
        request.httpBody = items.joined(separator: "&").data(using: .utf8)

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 499).contains(http.statusCode) else {
            throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }

        if http.statusCode == 401 || http.statusCode == 403,
           let message = Self.parseHtmlError(from: data) {
            throw APIError.authFailed(message)
        }

        if let raw = String(data: data, encoding: .utf8), raw.trimmingCharacters(in: .whitespacesAndNewlines) == "0" {
            throw APIError.authFailed("Oturum doğrulaması başarısız. Lütfen tekrar deneyin.")
        }

        if let envelope = try? Self.decoder.decode(AjaxEnvelope<AuthMessageResponse>.self, from: data), !envelope.success {
            throw APIError.authFailed(envelope.data?.message ?? Self.parseErrorMessage(from: data) ?? "İşlem başarısız.")
        }

        if let envelope = try? Self.decoder.decode(AjaxEnvelope<AuthSuccessResponse>.self, from: data), !envelope.success {
            throw APIError.authFailed(Self.parseErrorMessage(from: data) ?? "Giriş veya kayıt başarısız.")
        }

        return try decode(data)
    }

    private func ajaxGoogleAuth(credential: String, nonce: String) async throws -> AuthSuccessResponse {
        let ajax: AjaxEnvelope<AuthSuccessResponse> = try await ajaxPost(
            action: "otomenzil_google_auth",
            fields: ["credential": credential, "nonce": nonce]
        )
        guard ajax.success, let data = ajax.data else {
            throw APIError.authFailed("Google ile giriş tamamlanamadı.")
        }
        return data
    }

    private func ajaxLogin(email: String, password: String, nonce: String) async throws -> AuthSuccessResponse {
        let ajax: AjaxEnvelope<AuthSuccessResponse> = try await ajaxPost(
            action: "otomenzil_login",
            fields: ["email": email, "password": password, "nonce": nonce]
        )
        guard ajax.success, let data = ajax.data else {
            throw APIError.authFailed("Giriş başarısız. Lütfen bilgilerinizi kontrol edin.")
        }
        return data
    }

    private func ajaxRegister(
        fullName: String,
        email: String,
        password: String,
        memberSlug: String,
        nonce: String
    ) async throws -> AuthSuccessResponse {
        let ajax: AjaxEnvelope<AuthSuccessResponse> = try await ajaxPost(
            action: "otomenzil_register",
            fields: [
                "fullName": fullName,
                "email": email,
                "password": password,
                "memberSlug": memberSlug,
                "nonce": nonce,
            ]
        )
        guard ajax.success, let data = ajax.data else {
            throw APIError.authFailed("Kayıt başarısız. Lütfen bilgilerinizi kontrol edin.")
        }
        return data
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try Self.decoder.decode(T.self, from: data)
        } catch {
            if let message = Self.parseHtmlError(from: data) ?? Self.parseErrorMessage(from: data) {
                throw APIError.authFailed(message)
            }
            let preview = String(data: data.prefix(180), encoding: .utf8) ?? "binary"
            throw APIError.decodingFailed(preview)
        }
    }

    private static func parseHtmlError(from data: Data) -> String? {
        guard let text = String(data: data.prefix(800), encoding: .utf8),
              text.lowercased().contains("<html") else {
            return nil
        }
        if text.contains("401 Unauthorized") {
            return "Sunucu giriş isteğini reddetti (401). wp-admin erişimi engellenmiş olabilir."
        }
        if let start = text.range(of: "<title>"),
           let end = text.range(of: "</title>", range: start.upperBound..<text.endIndex) {
            let title = String(text[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty { return title }
        }
        return "Sunucu beklenmeyen bir HTML yanıtı döndürdü."
    }

    private static func parseErrorMessage(from data: Data) -> String? {
        if let wpError = try? decoder.decode(WPErrorResponse.self, from: data) {
            return wpError.message
        }
        if let envelope = try? decoder.decode(AjaxEnvelope<AuthMessageResponse>.self, from: data), !envelope.success {
            return envelope.data?.message
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return parseHtmlError(from: data)
        }
        if let message = json["message"] as? String, !message.isEmpty {
            return message
        }
        if let success = json["success"] as? Bool, !success {
            if let dataObj = json["data"] as? [String: Any], let message = dataObj["message"] as? String {
                return message
            }
            if let dataString = json["data"] as? String, !dataString.isEmpty {
                return dataString
            }
        }
        return nil
    }
}

private struct WPErrorResponse: Decodable {
    let message: String
    let code: String?
}

private struct EngagementAjaxEnvelope<T: Decodable>: Decodable {
    let success: Bool
    let data: T?
}
