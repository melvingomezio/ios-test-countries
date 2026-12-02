import Foundation

struct Endpoint: Sendable {
    let baseURL: String
    let path: String
    let queryItems: [URLQueryItem]
    let headers: [String: String]

    static let defaultResponseFields = [
        "names",
        "codes",
        "capitals",
        "flag",
        "region",
        "subregion",
        "population",
        "area",
        "currencies",
        "languages",
        "timezones",
        "calling_codes",
        "coordinates",
        "descriptions"
    ].joined(separator: ",")

    static let defaultPageLimit = 100

    static func allCountriesV5(
        baseURL: String,
        apiKey: String,
        limit: Int = defaultPageLimit,
        offset: Int = 0
    ) -> Endpoint {
        Endpoint(
            baseURL: baseURL,
            path: "/countries/v5",
            queryItems: [
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "offset", value: String(offset)),
                URLQueryItem(name: "response_fields", value: defaultResponseFields)
            ],
            headers: [
                "Authorization": "Bearer \(apiKey)",
                "Accept": "application/json"
            ]
        )
    }

    static func searchCountriesV5(
        baseURL: String,
        apiKey: String,
        query: String,
        limit: Int = defaultPageLimit
    ) -> Endpoint {
        Endpoint(
            baseURL: baseURL,
            path: "/countries/v5",
            queryItems: [
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "response_fields", value: defaultResponseFields)
            ],
            headers: [
                "Authorization": "Bearer \(apiKey)",
                "Accept": "application/json"
            ]
        )
    }

    func makeURLRequest(timeoutInterval: TimeInterval = 15) throws -> URLRequest {
        guard var components = URLComponents(string: baseURL) else {
            throw CountryError.invalidURL
        }
        components.path = path
        components.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components.url else {
            throw CountryError.invalidURL
        }

        var request = URLRequest(url: url, timeoutInterval: timeoutInterval)
        request.httpMethod = "GET"
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        return request
    }
}
