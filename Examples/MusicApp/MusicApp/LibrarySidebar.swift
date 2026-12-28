import SettingsUI
import SwiftUI
import SwiftUIRoutes

struct LibraryBrowser<Detail: View>: View {
    let history: RouteHistory
    @ViewBuilder let detail: Detail
    @State private var query = ""
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var compactColumn = NavigationSplitViewColumn.detail
    #endif

    var body: some View {
        ScrollViewReader { reader in
            browser
                .task(id: history.libraryRoute) {
                    // On a cold launch the search field changes the list's insets
                    // during layout. Wait for that main queue pass before scrolling.
                    await withCheckedContinuation { continuation in
                        DispatchQueue.main.async { continuation.resume() }
                    }
                    guard !Task.isCancelled else { return }
                    reader.scrollTo(history.libraryRoute)
                }
        }
    }

    @ViewBuilder
    private var browser: some View {
        #if os(macOS)
        // A bound List selection tells NavigationSplitView to pop the detail stack
        // every time it changes. Let the route buttons own navigation on both platforms.
        SettingsSplitView(selection: .constant(nil as Route?), sidebarWidth: (180, 230, 320)) {
            sidebar
        } detail: {
            detail
        }
        .searchable(text: $query, placement: .sidebar)
        .frame(minWidth: 660, minHeight: 420)
        #else
        // SettingsSplitView uses a fixed "Settings" title on iOS.
        NavigationSplitView(preferredCompactColumn: $compactColumn) {
            List {
                sidebar
            }
            .navigationTitle("Music")
            .navigationSplitViewColumnWidth(min: 210, ideal: 245, max: 320)
        } detail: {
            detail
        }
        .searchable(text: $query, placement: sizeClass == .compact ? .sidebar : .automatic)
        .onChange(of: history.libraryRoute) {
            // A deep link can arrive while the compact sidebar is on screen.
            if compactColumn == .sidebar && history.canGoBack { compactColumn = .detail }
        }
        #endif
    }

    @ViewBuilder
    private var sidebar: some View {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let panes = LibraryPane.allCases.filter { term.isEmpty || $0.title.localizedStandardContains(term) }
        let albums = AlbumStore.library.filter {
            term.isEmpty || $0.title.localizedStandardContains(term)
                || $0.artist.localizedStandardContains(term) || String($0.year).contains(term)
        }

        if !panes.isEmpty {
            Section("Library") {
                ForEach(panes, id: \.self) { pane in
                    row(pane.title, systemImage: pane.symbol, color: pane.color, value: pane.route)
                        .accessibilityIdentifier("sidebar-\(pane.rawValue)")
                }
            }
        }
        if term.isEmpty {
            Section("Featured Albums") {
                ForEach(albums.prefix(4)) { album in
                    albumRow(album)
                }
            }
            Section("More Albums") {
                ForEach(albums.dropFirst(4).sorted { $0.title < $1.title }) { album in
                    albumRow(album)
                }
            }
        } else if !albums.isEmpty {
            Section("Albums") {
                ForEach(albums) { album in
                    albumRow(album)
                }
            }
        } else if panes.isEmpty {
            Text("No matching music").foregroundStyle(.secondary)
        }
    }

    private func row(_ title: String, systemImage: String, color: Color, value: Route) -> some View {
        let selected = history.libraryRoute == value
        return Button {
            history.open(value)
            #if os(iOS)
            compactColumn = .detail
            #endif
        } label: {
            #if os(macOS)
            SettingsSidebarRow("\(title)", systemImage: systemImage, color: color, value: value)
                .padding(.horizontal, 7)
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                .contentShape(Rectangle())
            #else
            // SettingsSidebarRow contains a NavigationLink on iOS.
            Label {
                HStack {
                    Text(title)
                        .foregroundStyle(selected && sizeClass != .compact ? Color.accentColor : .primary)
                    if sizeClass == .compact {
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.footnote.bold())
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                }
            } icon: {
                Image(systemName: systemImage)
                    .foregroundStyle(.white)
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 30, height: 30)
                    .background(color.gradient, in: .rect(cornerRadius: 7))
            }
            #endif
        }
        #if os(macOS)
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10))
        .foregroundStyle(selected ? Color.white : .primary)
        .listRowBackground(
            RoundedRectangle(cornerRadius: 7)
                .fill(selected ? Color.accentColor : .clear)
                .padding(.horizontal, 10)
        )
        #else
        .listRowBackground(selected && sizeClass != .compact ? Capsule().fill(.quaternary) : nil)
        #endif
        .accessibilityAddTraits(selected ? .isSelected : [])
        .id(value)
    }

    private func albumRow(_ album: Album) -> some View {
        let icon: (name: String, color: Color) = switch album.id {
        case "midnight-blue": ("moon.stars.fill", .indigo)
        case "sunrise-drive": ("sunrise.fill", .orange)
        case "golden-hour": ("sun.max.fill", .yellow)
        case "echoes": ("waveform", .teal)
        default: ("opticaldisc.fill", .pink)
        }
        return row(album.title, systemImage: icon.name, color: icon.color, value: album.route)
            .accessibilityIdentifier("sidebar-\(album.id)")
    }
}

private extension LibraryPane {
    var symbol: String {
        switch self {
        case .albums: "square.stack.fill"
        case .artists: "music.mic"
        case .years: "calendar"
        }
    }

    var color: Color {
        switch self {
        case .albums: .pink
        case .artists: .purple
        case .years: .blue
        }
    }
}
