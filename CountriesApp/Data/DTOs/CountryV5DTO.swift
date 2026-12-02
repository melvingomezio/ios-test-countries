import Foundation

struct CountriesV5EnvelopeDTO: Decodable, Sendable {
    struct MetaDTO: Decodable, Sendable {
        let total: Int?
        let count: Int?
        let limit: Int?
        let offset: Int?
        let more: Bool?
    }

    struct DataContainerDTO: Decodable, Sendable {
        let objects: [CountryV5DTO]?
        let meta: MetaDTO?
    }

    let data: DataContainerDTO?
}

struct CountryV5DTO: Decodable, Sendable {
    struct NamesDTO: Decodable, Sendable {
        let common: String?
        let official: String?
    }

    struct CodesDTO: Decodable, Sendable {
        let alpha2: String?
        let alpha3: String?

        enum CodingKeys: String, CodingKey {
            case alpha2 = "alpha_2"
            case alpha3 = "alpha_3"
        }
    }

    struct CapitalDTO: Decodable, Sendable {
        let name: String?
    }

    struct FlagDTO: Decodable, Sendable {
        let emoji: String?
        let urlPNG: String?
        let description: String?

        enum CodingKeys: String, CodingKey {
            case emoji
            case urlPNG = "url_png"
            case description
        }
    }

    struct AreaDTO: Decodable, Sendable {
        let kilometers: Double?
    }

    struct CurrencyDTO: Decodable, Sendable {
        let code: String?
        let name: String?
        let symbol: String?
    }

    struct LanguageDTO: Decodable, Sendable {
        let name: String?
    }

    struct CoordinatesDTO: Decodable, Sendable {
        let lat: Double?
        let lng: Double?
    }

    struct DescriptionsDTO: Decodable, Sendable {
        let short: String?
        let long: String?
    }

    let names: NamesDTO?
    let codes: CodesDTO?
    let capitals: [CapitalDTO]?
    let flag: FlagDTO?
    let region: String?
    let subregion: String?
    let population: Int?
    let area: AreaDTO?
    let currencies: [CurrencyDTO]?
    let languages: [LanguageDTO]?
    let timezones: [String]?
    let callingCodes: [String]?
    let coordinates: CoordinatesDTO?
    let descriptions: DescriptionsDTO?

    enum CodingKeys: String, CodingKey {
        case names
        case codes
        case capitals
        case flag
        case region
        case subregion
        case population
        case area
        case currencies
        case languages
        case timezones
        case callingCodes = "calling_codes"
        case coordinates
        case descriptions
    }

    func toDomain() -> Country? {
        guard let commonName = names?.common?.trimmingCharacters(in: .whitespacesAndNewlines),
              !commonName.isEmpty else {
            return nil
        }

        let alpha2 = codes?.alpha2 ?? ""
        let alpha3 = codes?.alpha3 ?? ""
        let identifier = !alpha3.isEmpty ? alpha3 : (!alpha2.isEmpty ? alpha2 : commonName)

        let mappedCapitals = (capitals ?? [])
            .compactMap { $0.name?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let mappedCurrencies = (currencies ?? []).compactMap { dto -> Country.Currency? in
            guard let code = dto.code, !code.isEmpty,
                  let name = dto.name, !name.isEmpty else {
                return nil
            }
            return Country.Currency(code: code, name: name, symbol: dto.symbol)
        }

        let mappedLanguages = (languages ?? [])
            .compactMap { $0.name?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let mappedCoordinates: Country.Coordinates? = {
            guard let lat = coordinates?.lat, let lng = coordinates?.lng else { return nil }
            return Country.Coordinates(latitude: lat, longitude: lng)
        }()

        let flagURL: URL? = flag?.urlPNG.flatMap { URL(string: $0) }

        return Country(
            id: identifier,
            commonName: commonName,
            officialName: names?.official ?? commonName,
            alpha2Code: alpha2,
            alpha3Code: alpha3,
            capitals: mappedCapitals,
            region: region ?? "Unknown",
            subregion: subregion,
            population: population ?? 0,
            areaKilometers: area?.kilometers,
            currencies: mappedCurrencies,
            languages: mappedLanguages,
            timezones: timezones ?? [],
            callingCodes: callingCodes ?? [],
            flagEmoji: flag?.emoji ?? "🏳️",
            flagPNGURL: flagURL,
            flagDescription: flag?.description,
            shortDescription: descriptions?.short,
            coordinates: mappedCoordinates
        )
    }
}
