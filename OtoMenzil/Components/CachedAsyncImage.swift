import SwiftUI

enum ImageCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 200
        cache.totalCostLimit = 80 * 1024 * 1024
        return cache
    }()

    static func image(for url: URL) -> UIImage? {
        cache.object(forKey: url.absoluteString as NSString)
    }

    static func store(_ image: UIImage, for url: URL) {
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale)
        cache.setObject(image, forKey: url.absoluteString as NSString, cost: cost)
    }
}

struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let content: (Image) -> Content
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var loadedImage: UIImage?
    @State private var loadToken = UUID()

    var body: some View {
        Group {
            if let loadedImage {
                content(Image(uiImage: loadedImage))
            } else {
                placeholder()
            }
        }
        .task(id: url?.absoluteString) {
            guard let url else {
                loadedImage = nil
                return
            }

            if let cached = ImageCache.image(for: url) {
                loadedImage = cached
                return
            }

            let token = UUID()
            loadToken = token

            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                guard loadToken == token, let image = UIImage(data: data) else { return }
                ImageCache.store(image, for: url)
                loadedImage = image
            } catch {
                guard loadToken == token else { return }
                loadedImage = nil
            }
        }
    }
}
