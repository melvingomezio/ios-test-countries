import XCTest
@testable import CountriesApp

private actor StubHTTPClient: HTTPClientProtocol {
    var responses: [HTTPResponse] = []
    private(set) var callCount = 0
    private(set) var receivedEndpoints: [Endpoint] = []

    func enqueue(_ response: HTTPResponse) {
        responses.append(response)
    }

    func send(_ endpoint: Endpoint) async throws -> HTTPResponse {
        callCount += 1
        receivedEndpoints.append(endpoint)
        guard !responses.isEmpty else {
            throw CountryError.serverError(statusCode: 500)
        }
        return responses.removeFirst()
    }
}

private struct StubLocalDataSource: LocalCountryDataSourceProtocol {
    let countries: [Country]

    func loadCountries() throws -> [Country] {
        countries
    }
}

final class CountryRepositoryTests: XCTestCase {
    private let sampleV5JSON = Data("""
    {
      "data": {
        "objects": [
          {
            "names": { "common": "Peru", "official": "Republic of Peru" },
            "codes": { "alpha_2": "PE", "alpha_3": "PER" },
            "capitals": [{ "name": "Lima" }],
            "region": "Americas",
            "population": 34352719
          }
        ]
      }
    }
    """.utf8)

    func testFetchAllUsesMemoryCacheUnlessForceRefreshIsTrue() async throws {
        let httpClient = StubHTTPClient()
        await httpClient.enqueue(HTTPResponse(data: sampleV5JSON, statusCode: 200))
        await httpClient.enqueue(HTTPResponse(data: sampleV5JSON, statusCode: 200))

        let sut = CountryRepository(
            httpClient: httpClient,
            localDataSource: StubLocalDataSource(countries: []),
            baseURL: "https://api.restcountries.com",
            apiKey: "valid_api_key"
        )

        let first = try await sut.fetchAllCountries(forceRefresh: false)
        let second = try await sut.fetchAllCountries(forceRefresh: false)
        let forced = try await sut.fetchAllCountries(forceRefresh: true)

        XCTAssertEqual(first.origin, .remoteV5)
        XCTAssertEqual(first.countries.count, 1)
        XCTAssertEqual(second.countries.count, 1)
        XCTAssertEqual(forced.countries.count, 1)

        let calls = await httpClient.callCount
        XCTAssertEqual(calls, 2)
    }

    func testSearch404ReturnsEmptyArrayInsteadOfError() async throws {
        let httpClient = StubHTTPClient()
        await httpClient.enqueue(HTTPResponse(data: Data(), statusCode: 404))

        let sut = CountryRepository(
            httpClient: httpClient,
            localDataSource: StubLocalDataSource(countries: []),
            baseURL: "https://api.restcountries.com",
            apiKey: "valid_api_key"
        )

        let result = try await sut.searchCountries(query: "Atlantis")
        XCTAssertTrue(result.countries.isEmpty)
        XCTAssertEqual(result.origin, .remoteV5)
    }

    func testUsesLocalFallbackWhenAPIKeyIsMissing() async throws {
        let httpClient = StubHTTPClient()
        let sut = CountryRepository(
            httpClient: httpClient,
            localDataSource: StubLocalDataSource(countries: [CountryTestFixtures.peru, CountryTestFixtures.canada]),
            baseURL: "https://api.restcountries.com",
            apiKey: nil
        )

        let all = try await sut.fetchAllCountries(forceRefresh: false)
        XCTAssertEqual(all.origin, .localFallback)
        XCTAssertEqual(all.countries.count, 2)

        let search = try await sut.searchCountries(query: "per")
        XCTAssertEqual(search.origin, .localFallback)
        XCTAssertEqual(search.countries.map(\.commonName), ["Peru"])

        let networkCalls = await httpClient.callCount
        XCTAssertEqual(networkCalls, 0)
    }

    func testFetchAllPaginatesWhileMetaMoreIsTrue() async throws {
        let page1JSON = Data("""
        {
          "data": {
            "meta": { "total": 2, "count": 1, "limit": 100, "offset": 0, "more": true },
            "objects": [
              {
                "names": { "common": "Canada", "official": "Canada" },
                "codes": { "alpha_2": "CA", "alpha_3": "CAN" },
                "capitals": [{ "name": "Ottawa" }],
                "region": "Americas",
                "population": 41798407
              }
            ]
          }
        }
        """.utf8)

        let page2JSON = Data("""
        {
          "data": {
            "meta": { "total": 2, "count": 1, "limit": 100, "offset": 1, "more": false },
            "objects": [
              {
                "names": { "common": "Peru", "official": "Republic of Peru" },
                "codes": { "alpha_2": "PE", "alpha_3": "PER" },
                "capitals": [{ "name": "Lima" }],
                "region": "Americas",
                "population": 34352719
              }
            ]
          }
        }
        """.utf8)

        let httpClient = StubHTTPClient()
        await httpClient.enqueue(HTTPResponse(data: page1JSON, statusCode: 200))
        await httpClient.enqueue(HTTPResponse(data: page2JSON, statusCode: 200))

        let sut = CountryRepository(
            httpClient: httpClient,
            localDataSource: StubLocalDataSource(countries: []),
            baseURL: "https://api.restcountries.com",
            apiKey: "valid_api_key"
        )

        let result = try await sut.fetchAllCountries(forceRefresh: false)
        XCTAssertEqual(result.origin, .remoteV5)
        XCTAssertEqual(result.countries.map(\.commonName), ["Canada", "Peru"])

        let endpoints = await httpClient.receivedEndpoints
        XCTAssertEqual(endpoints.count, 2)
        XCTAssertEqual(endpoints[0].queryItems.first(where: { $0.name == "offset" })?.value, "0")
        XCTAssertEqual(endpoints[1].queryItems.first(where: { $0.name == "offset" })?.value, "1")
    }
}
