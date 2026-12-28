import SettingsUI
import SwiftUI
import SwiftUIRoutes

struct AlbumListView: View {
    @Binding var sheet: Routable?

    private let albums = AlbumStore.library

    var body: some View {
        AlbumForm {
            Section("Quick Actions") {
                if let first = albums.first {
                    Label("Push first album", systemImage: "music.note.list")
                        .push(first, style: .button(.default))
                }

                if let second = albums.dropFirst().first {
                    Button {
                        sheet = second
                    } label: {
                        Label("Preview second album", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }

                if let featured = AlbumStore.album(id: "echoes") {
                    Label("Deep link to \(featured.title)", systemImage: "link")
                        .push(featured.route, style: .button(.default))
                }
            }

            Section("Library") {
                ForEach(albums) { album in
                    SettingsRow("\(album.title)", subtitle: "\(album.artist)") {
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                    .push(album, style: .tap)
                    .accessibilityIdentifier("album-\(album.id)")
                    .routeScrollTarget(id: album.id)
                }
            }
        }
        .routeScrollPosition()
        .historyToolbar()
        .navigationTitle("Albums")
    }
}

#Preview {
    @Previewable @State var sheet: Routable?
    RouteStack(routes: routes) {
        AlbumListView(sheet: $sheet)
    }
    .routeSheet(routes: routes, item: $sheet, stacked: true)
}
