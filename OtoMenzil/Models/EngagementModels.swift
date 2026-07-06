import Foundation

struct FavoritesPayload: Decodable {
    let favorites: [String]
}

struct CarRatingStats: Decodable {
    let average: Double
    let count: Int
    let hasVoted: Bool?

    var voted: Bool { hasVoted ?? false }
}

struct CarRatingStatusResponse: Decodable {
    let average: Double
    let count: Int
    let hasVoted: Bool?

    var voted: Bool { hasVoted ?? false }
}

struct CarRatingVoteResponse: Decodable {
    let recorded: Bool?
    let message: String?
    let stats: CarRatingStats?
}

struct CarReview: Decodable, Identifiable, Hashable {
    let id: String
    let userName: String
    let memberSlug: String?
    let rating: Int?
    let comment: String
    let date: String
    let carId: String?
    let parentId: String?
    let likes: Int?
}

struct CarReviewResponse: Decodable {
    let review: CarReview
}

struct BlogComment: Decodable, Identifiable, Hashable {
    let id: String
    let userName: String
    let memberSlug: String?
    let text: String
    let date: String
    let parentId: String?
    let likes: Int?
}

struct BlogCommentResponse: Decodable {
    let comment: BlogComment
}

struct BlogLikeResponse: Decodable {
    let likes: Int
    let userLiked: Bool
}

struct MessagePayload: Decodable {
    let message: String?
}

struct CarDetailResponse: Decodable {
    let car: CarDetail
    let reviews: [CarReview]?
}

struct BlogDetailResponse: Decodable {
    let blog: BlogPost
    let comments: [BlogComment]?
}

struct CompareComment: Decodable, Identifiable, Hashable {
    let id: String
    let userName: String
    let memberSlug: String?
    let text: String
    let date: String
    let parentId: String?
    let likes: Int?
    let preferredCarId: String?
}

struct CompareCommentsPayload: Decodable {
    let comments: [CompareComment]
    let likedCommentIds: [String]?
    let compareKey: String?
}

struct CompareCommentResponse: Decodable {
    let comment: CompareComment
}
