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
        let normalizedQuery = Self.normalize(trimmed)

        let ranked = result.countries
            .compactMap { country -> (rank: Int, country: Country)? in
                guard let rank = Self.relevanceRank(for: country, normalizedQuery: normalizedQuery) else {
                    return nil
                }
                return (rank, country)
            }
            .sorted { lhs, rhs in
                if lhs.rank != rhs.rank {
                    return lhs.rank < rhs.rank
                }
                return lhs.country.commonName.localizedCaseInsensitiveCompare(rhs.country.commonName) == .orderedAscending
            }
            .map(\.country)

        return CountryQueryResult(countries: ranked, origin: result.origin)
    }

    private static func relevanceRank(for country: Country, normalizedQuery: String) -> Int? {
        let common = normalize(country.commonName)
        if common.hasPrefix(normalizedQuery) {
            return 0
        }

        let words = common.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        if words.contains(where: { $0.hasPrefix(normalizedQuery) }) {
            return 1
        }

        if common.contains(normalizedQuery) {
            return 2
        }

        let official = normalize(country.officialName)
        if official.hasPrefix(normalizedQuery) || official.contains(normalizedQuery) {
            return 3
        }

        return nil
    }

    private static func normalize(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    }
}
