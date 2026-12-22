import SwiftUI
import SwiftUIRoutes

struct AlbumDetailView: View {
    @Environment(\.routePath) private var routePath

    @State var sheet: Routable?

    let album: Album

    private var recommended: [Album] {
        AlbumStore.library.filter { $0 != album }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(album.title)
                        .font(.largeTitle)
                        .fontWeight(.semibold)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("detail-\(album.id)")

                    Text(album.artist)
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    Text("Released \(String(album.year))")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                }

                Text(album.description)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)

                if !recommended.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("You might also like")
                            .font(.headline)

                        ForEach(recommended) { candidate in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(candidate.title)
                                        .font(.subheadline)
                                    Text(candidate.artist)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("View") {
                                    routePath.push(candidate)
                                }
                                .buttonStyle(.bordered)
                                .accessibilityLabel("View \(candidate.title) by \(candidate.artist)")
                                .accessibilityIdentifier("recommend-\(candidate.id)")
                            }
                        }
                    }
                }

                CloseAlbumButton()
            }
            .padding(24)
        }
        .navigationTitle(album.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #else
        .frame(minWidth: 380, idealWidth: 480, minHeight: 400, idealHeight: 560)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Preview") {
                    sheet = album
                }
            }
        }
        .routeSheet(routes: routes, item: $sheet, stacked: true)
    }
}

#Preview {
    NavigationStack {
        AlbumDetailView(album: AlbumStore.library[0])
    }
}
