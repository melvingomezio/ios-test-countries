import Foundation

struct Country: Identifiable, Hashable, Sendable {
    struct Currency: Hashable, Sendable {
        let code: String
        let name: String
        let symbol: String?

        var formattedDisplay: String {
            if let symbol, !symbol.isEmpty {
                return "\(name) (\(code) · \(symbol))"
            }
            return "\(name) (\(code))"
        }
    }

    struct Coordinates: Hashable, Sendable {
        let latitude: Double
        let longitude: Double
    }

    let id: String
    let commonName: String
    let officialName: String
    let alpha2Code: String
    let alpha3Code: String
    let capitals: [String]
    let region: String
    let subregion: String?
    let population: Int
    let areaKilometers: Double?
    let currencies: [Currency]
    let languages: [String]
    let timezones: [String]
    let callingCodes: [String]
    let flagEmoji: String
    let flagPNGURL: URL?
    let flagDescription: String?
    let shortDescription: String?
    let coordinates: Coordinates?

    var primaryCapital: String {
        capitals.first ?? "N/A"
    }

    var listSubtitle: String {
        if let shortDescription, !shortDescription.isEmpty {
            return shortDescription
        }
        var parts: [String] = []
        if let capital = capitals.first, !capital.isEmpty {
            parts.append("Capital: \(capital)")
        }
        if !region.isEmpty {
            parts.append(region)
        }
        return parts.isEmpty ? officialName : parts.joined(separator: " · ")
    }

    var formattedPopulation: String {
        Self.integerFormatter.string(from: NSNumber(value: population)) ?? "\(population)"
    }

    var formattedArea: String? {
        guard let areaKilometers else { return nil }
        let formatted = Self.decimalFormatter.string(from: NSNumber(value: areaKilometers)) ?? "\(areaKilometers)"
        return "\(formatted) km²"
    }

    var formattedCallingCodes: String? {
        let cleaned = callingCodes.filter { !$0.isEmpty }.map { "+\($0)" }
        return cleaned.isEmpty ? nil : cleaned.joined(separator: ", ")
    }

    private static let integerFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    private static let decimalFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 1
        return formatter
    }()
}
