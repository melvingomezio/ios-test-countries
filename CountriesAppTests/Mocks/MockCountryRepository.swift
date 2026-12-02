import Foundation
@testable import CountriesApp

enum CountryTestFixtures {
    static let peru = Country(
        id: "PER",
        commonName: "Peru",
        officialName: "Republic of Peru",
        alpha2Code: "PE",
        alpha3Code: "PER",
        capitals: ["Lima"],
        region: "Americas",
        subregion: "South America",
        population: 34_352_719,
        areaKilometers: 1_285_216,
        currencies: [.init(code: "PEN", name: "Peruvian sol", symbol: "S/ ")],
        languages: ["Spanish", "Quechua"],
        timezones: ["UTC-05:00"],
        callingCodes: ["51"],
        flagEmoji: "🇵🇪",
        flagPNGURL: URL(string: "https://flags.restcountries.com/v5/w640/pe.png"),
        flagDescription: nil,
        shortDescription: "South American republic with Lima as its capital.",
        coordinates: .init(latitude: -10.0, longitude: -76.0)
    )

    static let canada = Country(
        id: "CAN",
        commonName: "Canada",
        officialName: "Canada",
        alpha2Code: "CA",
        alpha3Code: "CAN",
        capitals: ["Ottawa"],
        region: "Americas",
        subregion: "North America",
        population: 41_798_407,
        areaKilometers: 9_984_670,
        currencies: [.init(code: "CAD", name: "Canadian dollar", symbol: "$")],
        languages: ["English", "French"],
        timezones: ["UTC-05:00"],
        callingCodes: ["1"],
        flagEmoji: "🇨🇦",
        flagPNGURL: URL(string: "https://flags.restcountries.com/v5/w640/ca.png"),
        flagDescription: nil,
        shortDescription: "Federal parliamentary state in northern North America.",
        coordinates: .init(latitude: 60.0, longitude: -95.0)
    )

    static let malaysia = Country(
        id: "MYS",
        commonName: "Malaysia",
        officialName: "Malaysia",
        alpha2Code: "MY",
        alpha3Code: "MYS",
        capitals: ["Kuala Lumpur"],
        region: "Asia",
        subregion: "South-Eastern Asia",
        population: 34_308_525,
        areaKilometers: 330_803,
        currencies: [.init(code: "MYR", name: "Malaysian ringgit", symbol: "RM")],
        languages: ["Malay", "English"],
        timezones: ["UTC+08:00"],
        callingCodes: ["60"],
        flagEmoji: "🇲🇾",
        flagPNGURL: URL(string: "https://flags.restcountries.com/v5/w640/my.png"),
        flagDescription: nil,
        shortDescription: "Southeast Asian country with Kuala Lumpur as its capital.",
        coordinates: .init(latitude: 2.5, longitude: 112.5)
    )
}

actor MockCountryRepository: CountryRepositoryProtocol {
    private var fetchAllResult: Result<CountryQueryResult, Error> = .success(
        CountryQueryResult(countries: [], origin: .remoteV5)
    )
    private var searchResultsByQuery: [String: Result<CountryQueryResult, Error>] = [:]
    private var defaultSearchResult: Result<CountryQueryResult, Error> = .success(
        CountryQueryResult(countries: [], origin: .remoteV5)
    )

    private(set) var fetchAllCallCount = 0
    private(set) var searchQueries: [String] = []

    func setFetchAllResult(_ result: Result<CountryQueryResult, Error>) {
        fetchAllResult = result
    }

    func setSearchResult(_ result: Result<CountryQueryResult, Error>, for query: String) {
        searchResultsByQuery[query] = result
    }

    func setDefaultSearchResult(_ result: Result<CountryQueryResult, Error>) {
        defaultSearchResult = result
    }

    func fetchAllCountries(forceRefresh: Bool) async throws -> CountryQueryResult {
        fetchAllCallCount += 1
        return try fetchAllResult.get()
    }

    func searchCountries(query: String) async throws -> CountryQueryResult {
        searchQueries.append(query)
        if let specific = searchResultsByQuery[query] {
            return try specific.get()
        }
        return try defaultSearchResult.get()
    }
}
