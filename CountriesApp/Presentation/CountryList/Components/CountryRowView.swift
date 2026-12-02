import SwiftUI

struct CountryRowView: View {
    let country: Country

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            FlagImageView(
                url: country.flagPNGURL,
                emoji: country.flagEmoji,
                accessibilityLabelText: "Bandera de \(country.commonName)"
            )
            .frame(width: 52, height: 36)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(country.commonName)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if !country.alpha2Code.isEmpty {
                        Text(country.alpha2Code)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                    }
                }

                Text(country.listSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
