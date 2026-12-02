import Foundation
import UIKit

actor ImageCacheService {
    static let shared = ImageCacheService()

    private let cache: NSCache<NSURL, UIImage>
    private let session: URLSession

    init(session: URLSession = .shared) {
        let cache = NSCache<NSURL, UIImage>()
        cache.countLimit = 250
        self.cache = cache
        self.session = session
    }

    func image(for url: URL) async -> UIImage? {
        let key = url as NSURL
        if let cached = cache.object(forKey: key) {
            return cached
        }

        do {
            let (data, response) = try await session.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode),
                  let image = UIImage(data: data) else {
                return nil
            }
            cache.setObject(image, forKey: key)
            return image
        } catch {
            return nil
        }
    }
}
