import Foundation

protocol FetchCountriesUseCaseProtocol: Sendable {
    func execute(forceRefresh: Bool) async throws -> CountryQueryResult
}

struct FetchCountriesUseCase: FetchCountriesUseCaseProtocol {
    private let repository: CountryRepositoryProtocol

    init(repository: CountryRepositoryProtocol) {
        self.repository = repository
    }

    func execute(forceRefresh: Bool = false) async throws -> CountryQueryResult {
        let result = try await repository.fetchAllCountries(forceRefresh: forceRefresh)
        let sorted = result.countries.sorted {
            $0.commonName.localizedCaseInsensitiveCompare($1.commonName) == .orderedAscending
        }
        return CountryQueryResult(countries: sorted, origin: result.origin)
    }
}
