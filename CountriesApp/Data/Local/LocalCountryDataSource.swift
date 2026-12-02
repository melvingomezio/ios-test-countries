import Foundation

protocol LocalCountryDataSourceProtocol: Sendable {
    func loadCountries() throws -> [Country]
}

struct BundleLocalCountryDataSource: LocalCountryDataSourceProtocol {
    private let bundle: Bundle
    private let resourceName: String

    init(bundle: Bundle = .main, resourceName: String = "countries_fallback") {
        self.bundle = bundle
        self.resourceName = resourceName
    }

    func loadCountries() throws -> [Country] {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json") else {
            throw CountryError.localDataUnavailable
        }

        do {
            let data = try Data(contentsOf: url)
            let envelope = try JSONDecoder().decode(CountriesV5EnvelopeDTO.self, from: data)
            return (envelope.data?.objects ?? []).compactMap { $0.toDomain() }
        } catch {
            throw CountryError.decodingFailed
        }
    }
}
