import Foundation
import OSLog

actor CountryRepository: CountryRepositoryProtocol {
    private let httpClient: HTTPClientProtocol
    private let localDataSource: LocalCountryDataSourceProtocol
    private let baseURL: String
    private let apiKey: String?
    private let decoder: JSONDecoder
    private let logger = Logger(subsystem: "com.coforge.countries", category: "Repository")

    private var cachedAllCountries: CountryQueryResult?

    init(
        httpClient: HTTPClientProtocol,
        localDataSource: LocalCountryDataSourceProtocol,
        baseURL: String,
        apiKey: String?,
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.httpClient = httpClient
        self.localDataSource = localDataSource
        self.baseURL = baseURL
        let trimmedKey = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let trimmedKey, !trimmedKey.isEmpty, trimmedKey != "your_api_key_here" {
            self.apiKey = trimmedKey
        } else {
            self.apiKey = nil
        }
        self.decoder = decoder
    }

    func fetchAllCountries(forceRefresh: Bool) async throws -> CountryQueryResult {
        if !forceRefresh, let cachedAllCountries {
            return cachedAllCountries
        }

        guard let apiKey else {
            logger.info("No API key configured. Using bundled v5 fallback catalog.")
            let localCountries = try localDataSource.loadCountries()
            let result = CountryQueryResult(countries: localCountries, origin: .localFallback)
            cachedAllCountries = result
            return result
        }

        let countries = try await fetchAllPaginatedRemoteCountries(apiKey: apiKey)
        let result = CountryQueryResult(countries: countries, origin: .remoteV5)
        cachedAllCountries = result
        return result
    }

    private func fetchAllPaginatedRemoteCountries(apiKey: String) async throws -> [Country] {
        let pageSize = Endpoint.defaultPageLimit
        let maxPages = 10

        var collected: [Country] = []
        var seenIDs: Set<String> = []
        var offset = 0

        for _ in 0..<maxPages {
            try Task.checkCancellation()

            let endpoint = Endpoint.allCountriesV5(
                baseURL: baseURL,
                apiKey: apiKey,
                limit: pageSize,
                offset: offset
            )
            let response = try await httpClient.send(endpoint)

            if response.statusCode == 404 {
                break
            }

            let envelope = try decodeEnvelope(from: response.data)
            let pageCountries = (envelope.data?.objects ?? []).compactMap { $0.toDomain() }

            for country in pageCountries where seenIDs.insert(country.id).inserted {
                collected.append(country)
            }

            guard envelope.data?.meta?.more == true else {
                break
            }

            let step = envelope.data?.meta?.count ?? envelope.data?.meta?.limit ?? pageSize
            guard step > 0 else {
                break
            }
            offset += step
        }

        return collected
    }

    func searchCountries(query: String) async throws -> CountryQueryResult {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return try await fetchAllCountries(forceRefresh: false)
        }

        guard let apiKey else {
            let base = try await fetchAllCountries(forceRefresh: false)
            let filtered = filterLocally(base.countries, query: trimmed)
            return CountryQueryResult(countries: filtered, origin: .localFallback)
        }

        let endpoint = Endpoint.searchCountriesV5(baseURL: baseURL, apiKey: apiKey, query: trimmed)
        let response = try await httpClient.send(endpoint)

        // RestCountries returns 404 when no country matches the query; treat as empty state.
        if response.statusCode == 404 {
            return CountryQueryResult(countries: [], origin: .remoteV5)
        }

        let countries = try decodeCountries(from: response.data)
        return CountryQueryResult(countries: countries, origin: .remoteV5)
    }

    private func decodeCountries(from data: Data) throws -> [Country] {
        let envelope = try decodeEnvelope(from: data)
        return (envelope.data?.objects ?? []).compactMap { $0.toDomain() }
    }

    private func decodeEnvelope(from data: Data) throws -> CountriesV5EnvelopeDTO {
        do {
            return try decoder.decode(CountriesV5EnvelopeDTO.self, from: data)
        } catch {
            throw CountryError.decodingFailed
        }
    }

    private func filterLocally(_ countries: [Country], query: String) -> [Country] {
        countries.filter { country in
            country.commonName.localizedStandardContains(query) ||
            country.officialName.localizedStandardContains(query) ||
            country.alpha2Code.localizedCaseInsensitiveCompare(query) == .orderedSame ||
            country.alpha3Code.localizedCaseInsensitiveCompare(query) == .orderedSame
        }
    }
}
