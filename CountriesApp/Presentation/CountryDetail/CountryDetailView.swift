import MapKit
import SwiftUI

struct CountryDetailView: View {
    let country: Country

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard
                currenciesSection
                generalInfoSection

                if let description = country.shortDescription, !description.isEmpty {
                    descriptionSection(description)
                }

                if let coordinates = country.coordinates {
                    mapSection(coordinates: coordinates)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(country.commonName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            FlagImageView(
                url: country.flagPNGURL,
                emoji: country.flagEmoji,
                accessibilityLabelText: country.flagDescription ?? "Bandera de \(country.commonName)"
            )
            .frame(maxWidth: .infinity)
            .frame(height: 180)

            VStack(alignment: .leading, spacing: 4) {
                Text(country.commonName)
                    .font(.title2.bold())

                Text(country.officialName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                if !country.alpha2Code.isEmpty {
                    badgeView(title: "ISO-2", value: country.alpha2Code)
                }
                if !country.alpha3Code.isEmpty {
                    badgeView(title: "ISO-3", value: country.alpha3Code)
                }
                if !country.region.isEmpty {
                    badgeView(title: "Región", value: country.region)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var currenciesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Monedas", systemImage: "banknote")
                .font(.headline)

            if country.currencies.isEmpty {
                Text("Sin moneda oficial registrada")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(country.currencies, id: \.code) { currency in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(currency.name)
                                .font(.subheadline.weight(.medium))
                            Text("Código ISO: \(currency.code)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let symbol = currency.symbol, !symbol.isEmpty {
                            Text(symbol)
                                .font(.headline)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var generalInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Información general", systemImage: "info.circle")
                .font(.headline)

            infoRow(title: "Capital", value: country.primaryCapital)
            if let subregion = country.subregion, !subregion.isEmpty {
                infoRow(title: "Subregión", value: subregion)
            }
            infoRow(title: "Población", value: country.formattedPopulation)
            if let area = country.formattedArea {
                infoRow(title: "Área", value: area)
            }
            if !country.languages.isEmpty {
                infoRow(title: "Idiomas", value: country.languages.joined(separator: ", "))
            }
            if let callingCodes = country.formattedCallingCodes {
                infoRow(title: "Código telefónico", value: callingCodes)
            }
            if !country.timezones.isEmpty {
                infoRow(title: "Husos horarios", value: country.timezones.joined(separator: ", "))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func descriptionSection(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Resumen", systemImage: "doc.text")
                .font(.headline)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func mapSection(coordinates: Country.Coordinates) -> some View {
        let coordinate = CLLocationCoordinate2D(latitude: coordinates.latitude, longitude: coordinates.longitude)
        let region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 12, longitudeDelta: 12)
        )

        return VStack(alignment: .leading, spacing: 10) {
            Label("Ubicación", systemImage: "map")
                .font(.headline)

            Map(initialPosition: .region(region)) {
                Marker(country.commonName, coordinate: coordinate)
            }
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            Text(value)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.trailing)
        }
    }

    private func badgeView(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
