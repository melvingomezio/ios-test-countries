import Foundation

struct AppConfiguration: Sendable {
    let baseURL: String
    let apiKey: String?

    static func load(from bundle: Bundle = .main) -> AppConfiguration {
        let baseURL = (bundle.object(forInfoDictionaryKey: "RESTCOUNTRIES_BASE_URL") as? String)
            .flatMap { $0.isEmpty ? nil : $0 }
            ?? "https://api.restcountries.com"

        let rawKey = (bundle.object(forInfoDictionaryKey: "RESTCOUNTRIES_API_KEY") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let apiKey: String? = {
            guard let rawKey,
                  !rawKey.isEmpty,
                  !rawKey.hasPrefix("$("),
                  rawKey != "your_api_key_here" else {
                return nil
            }
            return rawKey
        }()

        return AppConfiguration(baseURL: baseURL, apiKey: apiKey)
    }
}
