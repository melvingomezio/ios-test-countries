import XCTest
@testable import CountriesApp

@MainActor
final class CountryListViewModelTests: XCTestCase {
    private var mockRepository: MockCountryRepository!
    private var sut: CountryListViewModel!

    override func setUp() async throws {
        try await super.setUp()
        mockRepository = MockCountryRepository()
        sut = CountryListViewModel(
            fetchCountriesUseCase: FetchCountriesUseCase(repository: mockRepository),
            searchCountriesUseCase: SearchCountriesUseCase(repository: mockRepository),
            debounceDuration: .milliseconds(30)
        )
    }

    override func tearDown() async throws {
        sut = nil
        mockRepository = nil
        try await super.tearDown()
    }

    func testInitialLoadTransitionsFromLoadingToSortedLoadedCountries() async {
        await mockRepository.setFetchAllResult(
            .success(CountryQueryResult(countries: [CountryTestFixtures.peru, CountryTestFixtures.canada], origin: .remoteV5))
        )

        XCTAssertEqual(sut.state, .loading)

        await sut.loadInitialCountries()

        XCTAssertEqual(sut.state, .loaded([CountryTestFixtures.canada, CountryTestFixtures.peru]))
        XCTAssertEqual(sut.dataSourceOrigin, .remoteV5)
    }

    func testInitialLoadFailureTransitionsToErrorState() async {
        await mockRepository.setFetchAllResult(.failure(CountryError.networkUnavailable))

        await sut.loadInitialCountries()

        XCTAssertEqual(sut.state, .error(CountryError.networkUnavailable.localizedDescription))
    }

    func testReactiveSearchDebouncesAndCancelsPreviousQueries() async throws {
        await mockRepository.setFetchAllResult(
            .success(CountryQueryResult(countries: [CountryTestFixtures.peru, CountryTestFixtures.malaysia], origin: .remoteV5))
        )
        await mockRepository.setSearchResult(
            .success(CountryQueryResult(countries: [CountryTestFixtures.malaysia], origin: .remoteV5)),
            for: "Ma"
        )

        await sut.loadInitialCountries()

        // Simulate rapid typing: "M" then "Ma" before debounce elapses.
        sut.searchText = "M"
        sut.onSearchTextChanged("M")
        sut.searchText = "Ma"
        sut.onSearchTextChanged("Ma")

        try await Task.sleep(for: .milliseconds(120))

        let executedQueries = await mockRepository.searchQueries
        XCTAssertEqual(executedQueries, ["Ma"])
        XCTAssertEqual(sut.state, .loaded([CountryTestFixtures.malaysia]))
    }

    func testSearchWithNoMatchesTransitionsToEmptyState() async throws {
        await mockRepository.setDefaultSearchResult(
            .success(CountryQueryResult(countries: [], origin: .remoteV5))
        )

        sut.searchText = "Zzzzz"
        sut.onSearchTextChanged("Zzzzz")

        try await Task.sleep(for: .milliseconds(120))

        XCTAssertEqual(sut.state, .empty(query: "Zzzzz"))
    }

    func testClearingSearchRestoresAllCountries() async throws {
        await mockRepository.setFetchAllResult(
            .success(CountryQueryResult(countries: [CountryTestFixtures.canada, CountryTestFixtures.peru], origin: .remoteV5))
        )
        await mockRepository.setSearchResult(
            .success(CountryQueryResult(countries: [CountryTestFixtures.peru], origin: .remoteV5)),
            for: "Peru"
        )

        await sut.loadInitialCountries()
        sut.searchText = "Peru"
        sut.submitSearch()
        try await Task.sleep(for: .milliseconds(60))
        XCTAssertEqual(sut.state, .loaded([CountryTestFixtures.peru]))

        sut.clearSearch()
        try await Task.sleep(for: .milliseconds(60))

        XCTAssertEqual(sut.searchText, "")
        XCTAssertEqual(sut.state, .loaded([CountryTestFixtures.canada, CountryTestFixtures.peru]))
    }

    func testSearchRanksPrefixMatchesFirstAndFiltersOutNonNameMatches() async throws {
        let anguilla = Country(
            id: "AIA", commonName: "Anguilla", officialName: "Anguilla",
            alpha2Code: "AI", alpha3Code: "AIA", capitals: ["The Valley"],
            region: "Americas", subregion: "Caribbean", population: 15_000,
            areaKilometers: 91, currencies: [], languages: ["English"],
            timezones: ["UTC-04:00"], callingCodes: ["1264"], flagEmoji: "🇦🇮",
            flagPNGURL: nil, flagDescription: nil, shortDescription: nil, coordinates: nil
        )
        let armenia = Country(
            id: "ARM", commonName: "Armenia", officialName: "Republic of Armenia",
            alpha2Code: "AM", alpha3Code: "ARM", capitals: ["Yerevan"],
            region: "Asia", subregion: "Western Asia", population: 2_963_000,
            areaKilometers: 29_743, currencies: [], languages: ["Armenian"],
            timezones: ["UTC+04:00"], callingCodes: ["374"], flagEmoji: "🇦🇲",
            flagPNGURL: nil, flagDescription: nil, shortDescription: nil, coordinates: nil
        )
        let sanMarino = Country(
            id: "SMR", commonName: "San Marino", officialName: "Most Serene Republic of San Marino",
            alpha2Code: "SM", alpha3Code: "SMR", capitals: ["City of San Marino"],
            region: "Europe", subregion: "Southern Europe", population: 33_938,
            areaKilometers: 61, currencies: [], languages: ["Italian"],
            timezones: ["UTC+01:00"], callingCodes: ["378"], flagEmoji: "🇸🇲",
            flagPNGURL: nil, flagDescription: nil, shortDescription: nil, coordinates: nil
        )

        await mockRepository.setSearchResult(
            .success(CountryQueryResult(countries: [anguilla, armenia, sanMarino, CountryTestFixtures.malaysia], origin: .remoteV5)),
            for: "m"
        )

        sut.searchText = "m"
        sut.submitSearch()
        try await Task.sleep(for: .milliseconds(60))

        XCTAssertEqual(
            sut.state,
            .loaded([CountryTestFixtures.malaysia, sanMarino, armenia])
        )
    }
}
