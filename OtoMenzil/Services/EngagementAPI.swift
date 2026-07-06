import Foundation

private struct AjaxRawEnvelope<T: Decodable>: Decodable {
    let success: Bool
    let data: T?
}

private struct AjaxErrorEnvelope: Decodable {
    struct ErrorData: Decodable { let message: String? }
    let success: Bool
    let data: ErrorData?
}

extension APIClient {
    func saveFavorites(_ favorites: [String], nonce: String) async throws -> [String] {
        struct FavoritesBody: Encodable { let favorites: [String] }
        let body = FavoritesBody(favorites: favorites)
        if let payload: FavoritesPayload = try? await putEncodable("user/favorites", body: body) {
            return payload.favorites
        }
        if let payload: FavoritesPayload = try? await postEncodable("user/favorites", body: body) {
            return payload.favorites
        }
        let json = (try? JSONSerialization.data(withJSONObject: favorites))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        let payload: FavoritesPayload = try await performAjax(
            action: "otomenzil_save_favorites",
            fields: ["nonce": nonce, "favorites": json]
        )
        return payload.favorites
    }

    func fetchCarRatingStatus(carId: String, nonce: String) async throws -> CarRatingStatusResponse {
        if let status: CarRatingStatusResponse = try? await get("cars/\(carId)/rating") {
            return status
        }
        return try await performAjax(
            action: "otomenzil_car_rating_status",
            fields: ["nonce": nonce, "carId": carId]
        )
    }

    func voteCarRating(carId: String, rating: Int, nonce: String) async throws -> CarRatingVoteResponse {
        struct VoteBody: Encodable { let rating: Int }
        if let response: CarRatingVoteResponse = try? await postEncodable("cars/\(carId)/rating/vote", body: VoteBody(rating: rating)) {
            return response
        }
        return try await performAjax(
            action: "otomenzil_car_rating_vote",
            fields: ["nonce": nonce, "carId": carId, "rating": "\(rating)"]
        )
    }

    func trackCarView(carId: String, nonce: String) async {
        _ = try? await performAjax(action: "otomenzil_car_view", fields: ["nonce": nonce, "carId": carId]) as EmptyAjaxData
    }

    func trackBlogView(blogId: String, nonce: String) async {
        _ = try? await performAjax(action: "otomenzil_blog_view", fields: ["nonce": nonce, "blogId": blogId]) as EmptyAjaxData
    }

    func addCarReview(carId: String, comment: String, nonce: String, parentId: String? = nil) async throws -> CarReview {
        struct ReviewBody: Encodable {
            let comment: String
            let parentId: String?
        }
        if let payload: CarReviewResponse = try? await postEncodable(
            "cars/\(carId)/reviews",
            body: ReviewBody(comment: comment, parentId: parentId)
        ) {
            return payload.review
        }
        var fields = ["nonce": nonce, "carId": carId, "comment": comment]
        if let parentId, !parentId.isEmpty {
            fields["parentId"] = parentId
        }
        let payload: CarReviewResponse = try await performAjax(
            action: "otomenzil_add_car_review",
            fields: fields
        )
        return payload.review
    }

    func submitContact(
        name: String,
        email: String,
        subject: String,
        message: String,
        nonce: String
    ) async throws -> String {
        let payload: MessagePayload = try await performAjax(
            action: "otomenzil_contact",
            fields: [
                "nonce": nonce,
                "name": name,
                "email": email,
                "subject": subject,
                "message": message,
            ]
        )
        return payload.message ?? "Mesajınız iletildi."
    }

    func submitErrorReport(
        message: String,
        carId: String,
        carTitle: String,
        nonce: String,
        name: String = "",
        email: String = ""
    ) async throws -> String {
        let payload: MessagePayload = try await performAjax(
            action: "otomenzil_submit_error_report",
            fields: [
                "nonce": nonce,
                "message": message,
                "car_id": carId,
                "car_title": carTitle,
                "page_view": "detail",
                "page_url": "\(AppConfig.siteBaseURL)/arac/\(carId)/",
                "name": name,
                "email": email,
            ]
        )
        return payload.message ?? "Bildiriniz alındı."
    }

    func likeBlog(blogId: String, nonce: String) async throws -> BlogLikeResponse {
        struct EmptyBody: Encodable {}
        if let response: BlogLikeResponse = try? await postEncodable("blogs/\(blogId)/like", body: EmptyBody()) {
            return response
        }
        return try await performAjax(
            action: "otomenzil_blog_like",
            fields: ["nonce": nonce, "blogId": blogId]
        )
    }

    func addBlogComment(blogId: String, text: String, nonce: String, parentId: String? = nil) async throws -> BlogComment {
        struct CommentBody: Encodable {
            let text: String
            let parentId: String?
        }
        if let payload: BlogCommentResponse = try? await postEncodable(
            "blogs/\(blogId)/comments",
            body: CommentBody(text: text, parentId: parentId)
        ) {
            return payload.comment
        }
        var fields = ["nonce": nonce, "blogId": blogId, "text": text]
        if let parentId { fields["parentId"] = parentId }
        let payload: BlogCommentResponse = try await performAjax(
            action: "otomenzil_add_blog_comment",
            fields: fields
        )
        return payload.comment
    }

    func fetchCarReviews(slug: String) async throws -> [CarReview] {
        let response: ReviewsListResponse = try await get("cars/\(slug)/reviews")
        return response.reviews
    }

    func fetchBlogComments(slug: String) async throws -> [BlogComment] {
        let response: BlogCommentsListResponse = try await get("blogs/\(slug)/comments")
        return response.comments
    }

    func fetchCompareComments(carIds: [String], nonce: String) async throws -> CompareCommentsPayload {
        let ids = carIds.joined(separator: ",")
        if let payload: CompareCommentsPayload = try? await get("compare/comments?carIds=\(ids.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ids)") {
            return payload
        }
        let json = (try? JSONSerialization.data(withJSONObject: carIds))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return try await performAjax(
            action: "otomenzil_get_compare_comments",
            fields: ["nonce": nonce, "carIds": json]
        )
    }

    func addCompareComment(
        carIds: [String],
        text: String,
        nonce: String,
        parentId: String? = nil,
        preferredCarId: String? = nil
    ) async throws -> CompareComment {
        struct CommentBody: Encodable {
            let carIds: [String]
            let text: String
            let parentId: String?
            let preferredCarId: String?
        }
        let body = CommentBody(
            carIds: carIds,
            text: text,
            parentId: parentId,
            preferredCarId: preferredCarId
        )

        do {
            let payload: CompareCommentResponse = try await postEncodable("compare/comments", body: body)
            return payload.comment
        } catch let error as APIError {
            if case .badStatus(404) = error {
                // REST henüz sunucuda yok — ajax yedek
            } else {
                throw error
            }
        }

        let json = (try? JSONSerialization.data(withJSONObject: carIds))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        var fields = ["nonce": nonce, "carIds": json, "text": text]
        if let parentId, !parentId.isEmpty { fields["parentId"] = parentId }
        if let preferredCarId, !preferredCarId.isEmpty { fields["preferredCarId"] = preferredCarId }
        let payload: CompareCommentResponse = try await performAjax(
            action: "otomenzil_add_compare_comment",
            fields: fields
        )
        return payload.comment
    }

    func performAjax<T: Decodable>(action: String, fields: [String: String]) async throws -> T {
        try await APIClient().performEngagementAjax(action: action, fields: fields)
    }
}

private struct EmptyAjaxData: Decodable {}
private struct ReviewsListResponse: Decodable { let reviews: [CarReview] }
private struct BlogCommentsListResponse: Decodable { let comments: [BlogComment] }
