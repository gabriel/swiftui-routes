import SettingsUI
import SwiftUI
import SwiftUIRoutes

struct AlbumDetailView: View {
    @State private var sheet: Routable?

    let album: Album

    private var recommended: [Album] {
        AlbumStore.library.filter { $0 != album }
    }

    var body: some View {
        SettingsForm {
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

            if !recommended.isEmpty {
                Section("You might also like") {
                    ForEach(recommended) { candidate in
                        SettingsRow("\(candidate.title)", subtitle: "\(candidate.artist)") {
                            Text("View")
                                .push(candidate, style: .button(.bordered))
                                .accessibilityLabel("View \(candidate.title) by \(candidate.artist)")
                                .accessibilityIdentifier("recommend-\(candidate.id)")
                        }
                    }
                }
            }

            Section {
                CloseAlbumButton()
            }
        }
        .historyToolbar()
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
    RouteStack(routes: routes) {
        AlbumDetailView(album: AlbumStore.library[0])
    }
}
