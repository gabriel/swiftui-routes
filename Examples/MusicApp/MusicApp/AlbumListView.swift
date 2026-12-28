import SettingsUI
import SwiftUI
import SwiftUIRoutes

struct AlbumListView: View {
    let pane: LibraryPane
    @State private var sheet: Routable?

    private let albums = AlbumStore.library

    var body: some View {
        AlbumForm {
            switch pane {
            case .albums:
                quickActions
                Section("Library") {
                    albumRows(albums)
                }
            case .artists:
                Section {
                    albumRows(albums.sorted { $0.artist < $1.artist })
                }
            case .years:
                let byYear = Dictionary(grouping: albums, by: \.year)
                ForEach(byYear.keys.sorted(by: >), id: \.self) { year in
                    Section(String(year)) {
                        albumRows(byYear[year] ?? [])
                    }
                }
            }
        }
        .routeScrollPosition()
        .historyToolbar()
        .navigationTitle(pane.title)
        .routeSheet(routes: routes, item: $sheet, stacked: true)
    }

    private var quickActions: some View {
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
    }

    private func albumRows(_ albums: [Album]) -> some View {
        ForEach(albums) { album in
            let title = pane == .artists ? album.artist : album.title
            let subtitle = pane == .artists ? album.title : album.artist
            SettingsRow("\(title)", subtitle: "\(subtitle)") {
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

#Preview {
    RouteStack(routes: routes) {
        AlbumListView(pane: .albums)
    }
}
