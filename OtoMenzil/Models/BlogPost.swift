import Foundation

struct BlogListResponse: Decodable {
    let blogs: [BlogPost]
    let count: Int
}

struct BlogPost: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let excerpt: String?
    let category: String?
    let author: String?
    let authorSlug: String?
    let image: String?
    let readTimeMin: Int?
    let date: String?
    let content: String?
    let tags: [String]?
    let likes: Int?
    let views: Int?
    let userLiked: Bool?
    let reportReliability: String?
    let reportSource: String?
    let reportUpdated: String?
    let reportModel: String?
    let relatedCarIds: [String]?
    let commentCount: Int?

    var heroImageURL: URL? {
        guard let image, !image.isEmpty else { return nil }
        return URL(string: image)
    }
}
