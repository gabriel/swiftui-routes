import SettingsUI
import SwiftUI
import SwiftUIRoutes

struct AlbumDetailView: View {
    private enum SortOrder: String, Codable {
        case album, artist, year
    }

    @RouteStorage("recommendationOrder") private var order = SortOrder.album
    @State private var sheet: Routable?

    let album: Album

    private var recommended: [Album] {
        let sortOrder = order
        return AlbumStore.library.filter { $0 != album }.sorted { lhs, rhs in
            switch sortOrder {
            case .album: lhs.title < rhs.title
            case .artist: lhs.artist < rhs.artist
            case .year: lhs.year > rhs.year
            }
        }
    }

    var body: some View {
        let recommendations = recommended
        AlbumForm {
            Section {
                SettingsRow("\(album.artist)", subtitle: "Released \(String(album.year))") {
                    Image(systemName: "music.note")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                Text(album.description)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(album.title)
                    .accessibilityIdentifier("detail-\(album.id)")
            }

            if !recommendations.isEmpty {
                Section("You might also like") {
                    SettingsRow("Sort by") {
                        Picker("Sort recommendations", selection: $order) {
                            Text("Album").tag(SortOrder.album)
                            Text("Artist").tag(SortOrder.artist)
                            Text("Year").tag(SortOrder.year)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .accessibilityIdentifier("recommendation-order")
                    }

                    ForEach(recommendations) { candidate in
                        SettingsRow("\(candidate.title)", subtitle: "\(candidate.artist) · \(String(candidate.year))") {
                            Text("View")
                                .push(candidate, style: .button(.bordered))
                                .accessibilityLabel("View \(candidate.title) by \(candidate.artist)")
                                .accessibilityIdentifier("recommend-\(candidate.id)")
                        }
                        .routeScrollTarget(id: candidate.id)
                    }
                }
            }
        }
        .routeScrollPosition()
        .historyToolbar()
        .navigationTitle(album.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #else
        .frame(minWidth: 380, idealWidth: 480, minHeight: 400, idealHeight: 560)
        #endif
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Preview") {
                    sheet = album
                }
                CloseAlbumButton()
                    .labelStyle(.iconOnly)
            }
        }
        .routeSheet(routes: routes, item: $sheet, stacked: true)
    }
}

#Preview {
    RouteStack(routes: routes) {
        AlbumDetailView(album: AlbumStore.library[0])
    }
}
