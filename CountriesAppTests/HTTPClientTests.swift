import XCTest
@testable import CountriesApp

final class HTTPClientTests: XCTestCase {
    private var session: URLSession!
    private var sut: URLSessionHTTPClient!

    override func setUp() {
        super.setUp()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        session = URLSession(configuration: configuration)
        sut = URLSessionHTTPClient(session: session)
    }

    override func tearDown() {
        MockURLProtocol.setHandler(nil)
        sut = nil
        session = nil
        super.tearDown()
    }

    func testSendBuildsBearerAuthHeaderAndQueryParameters() async throws {
        let expectedData = Data("{\"data\":{\"objects\":[]}}".utf8)

        MockURLProtocol.setHandler { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test_key_123")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Accept"), "application/json")

            let components = try XCTUnwrap(URLComponents(url: try XCTUnwrap(request.url), resolvingAgainstBaseURL: false))
            XCTAssertEqual(components.path, "/countries/v5")
            let queryDict = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
            XCTAssertEqual(queryDict["q"], "Costa Rica")
            XCTAssertNotNil(queryDict["response_fields"])

            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, expectedData)
        }

        let endpoint = Endpoint.searchCountriesV5(
            baseURL: "https://api.restcountries.com",
            apiKey: "test_key_123",
            query: "Costa Rica"
        )
        let response = try await sut.send(endpoint)

        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(response.data, expectedData)
    }

    func testSendMapsUnauthorizedStatusCodeToUnauthorizedError() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 401,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, Data())
        }

        let endpoint = Endpoint.allCountriesV5(baseURL: "https://api.restcountries.com", apiKey: "invalid")

        do {
            _ = try await sut.send(endpoint)
            XCTFail("Expected unauthorized error")
        } catch let error as CountryError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSendPassesThrough404SoRepositoryCanReturnEmptyState() async throws {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: try XCTUnwrap(request.url),
                statusCode: 404,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, Data())
        }

        let endpoint = Endpoint.searchCountriesV5(
            baseURL: "https://api.restcountries.com",
            apiKey: "test_key",
            query: "UnknownCountry"
        )

        let response = try await sut.send(endpoint)
        XCTAssertEqual(response.statusCode, 404)
    }
}
