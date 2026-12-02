import Foundation

enum DataSourceOrigin: Equatable, Sendable {
    case remoteV5
    case localFallback
}

struct CountryQueryResult: Equatable, Sendable {
    let countries: [Country]
    let origin: DataSourceOrigin
}

protocol CountryRepositoryProtocol: Sendable {
    func fetchAllCountries(forceRefresh: Bool) async throws -> CountryQueryResult
    func searchCountries(query: String) async throws -> CountryQueryResult
}
