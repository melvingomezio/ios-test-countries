import XCTest
@testable import CountriesApp

final class CountryV5DTOTests: XCTestCase {
    func testDecodesCompleteV5CountryPayload() throws {
        let json = """
        {
          "data": {
            "objects": [
              {
                "names": { "common": "Peru", "official": "Republic of Peru" },
                "codes": { "alpha_2": "PE", "alpha_3": "PER" },
                "capitals": [{ "name": "Lima" }],
                "flag": {
                  "emoji": "🇵🇪",
                  "url_png": "https://flags.restcountries.com/v5/w640/pe.png",
                  "description": "Red, white, and red vertical bands."
                },
                "region": "Americas",
                "subregion": "South America",
                "population": 34352719,
                "area": { "kilometers": 1285216 },
                "currencies": [{ "code": "PEN", "name": "Peruvian sol", "symbol": "S/ " }],
                "languages": [{ "name": "Spanish" }, { "name": "Quechua" }],
                "timezones": ["UTC-05:00"],
                "calling_codes": ["51"],
                "coordinates": { "lat": -10.0, "lng": -76.0 },
                "descriptions": { "short": "Andean South American nation." }
              }
            ]
          }
        }
        """

        let envelope = try JSONDecoder().decode(CountriesV5EnvelopeDTO.self, from: Data(json.utf8))
        let countries = (envelope.data?.objects ?? []).compactMap { $0.toDomain() }

        XCTAssertEqual(countries.count, 1)
        let peru = try XCTUnwrap(countries.first)
        XCTAssertEqual(peru.id, "PER")
        XCTAssertEqual(peru.commonName, "Peru")
        XCTAssertEqual(peru.officialName, "Republic of Peru")
        XCTAssertEqual(peru.primaryCapital, "Lima")
        XCTAssertEqual(peru.currencies.first?.code, "PEN")
        XCTAssertEqual(peru.languages, ["Spanish", "Quechua"])
        XCTAssertEqual(peru.coordinates?.latitude, -10.0)
        XCTAssertEqual(peru.coordinates?.longitude, -76.0)
    }

    func testDecodesCountryWithMissingOptionalFieldsLikeAntarctica() throws {
        let json = """
        {
          "data": {
            "objects": [
              {
                "names": { "common": "Antarctica", "official": "Antarctica" },
                "codes": { "alpha_2": "AQ", "alpha_3": "ATA" },
                "capitals": [],
                "region": "Antarctic",
                "population": 1000,
                "currencies": [],
                "languages": []
              }
            ]
          }
        }
        """

        let envelope = try JSONDecoder().decode(CountriesV5EnvelopeDTO.self, from: Data(json.utf8))
        let country = try XCTUnwrap(envelope.data?.objects?.first?.toDomain())

        XCTAssertEqual(country.commonName, "Antarctica")
        XCTAssertEqual(country.primaryCapital, "N/A")
        XCTAssertTrue(country.currencies.isEmpty)
        XCTAssertTrue(country.languages.isEmpty)
        XCTAssertNil(country.coordinates)
    }
}
