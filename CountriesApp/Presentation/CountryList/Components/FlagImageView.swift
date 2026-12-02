import SwiftUI

struct FlagImageView: View {
    let url: URL?
    let emoji: String
    let accessibilityLabelText: String

    @State private var loadedImage: UIImage?

    var body: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color(.secondarySystemBackground))
            .overlay {
                if let loadedImage {
                    Image(uiImage: loadedImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    Text(emoji)
                        .font(.title2)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color(.separator).opacity(0.4), lineWidth: 0.5)
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabelText)
            .task(id: url) {
                guard let url else { return }
                loadedImage = await ImageCacheService.shared.image(for: url)
            }
    }
}
