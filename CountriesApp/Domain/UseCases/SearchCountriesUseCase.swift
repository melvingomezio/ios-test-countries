import Foundation

protocol SearchCountriesUseCaseProtocol: Sendable {
    func execute(query: String) async throws -> CountryQueryResult
}

struct SearchCountriesUseCase: SearchCountriesUseCaseProtocol {
    private let repository: CountryRepositoryProtocol

    init(repository: CountryRepositoryProtocol) {
        self.repository = repository
    }

    func execute(query: String) async throws -> CountryQueryResult {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            let result = try await repository.fetchAllCountries(forceRefresh: false)
            let sorted = result.countries.sorted {
                $0.commonName.localizedCaseInsensitiveCompare($1.commonName) == .orderedAscending
            }
            return CountryQueryResult(countries: sorted, origin: result.origin)
        }

        let result = try await repository.searchCountries(query: trimmed)
        let sorted = result.countries.sorted {
            $0.commonName.localizedCaseInsensitiveCompare($1.commonName) == .orderedAscending
        }
        return CountryQueryResult(countries: sorted, origin: result.origin)
    }
}
