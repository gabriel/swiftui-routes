# MusicApp

Open [MusicApp.xcodeproj](MusicApp.xcodeproj) and run the MusicApp scheme on **My Mac** (macOS 15+) or an **iPhone or iPad** (iOS 18+). The project uses the local SwiftUIRoutes package for navigation and [SettingsUI](https://github.com/gabriel/swift-settings-ui/tree/0.1.9) for the Mac sidebar and grouped forms. SettingsUI and its FormsUI dependency are scoped to this example. Each window owns its navigation path and sheet selection.

## Browse the library

Use the sidebar to browse **Albums**, **Artists** or **Release Years**, or search for an album by title, artist or year. On iPhone, go Back from Albums to open the sidebar. Try searching for **Yellow Arch** to jump to **Zenith**, the last album in the library.

<img src="../../docs/media/music-sidebar.png" width="420" alt="MusicApp on iPad with Artists selected in the sidebar, Back and Forward available, and a search field in the toolbar">

The [sidebar](MusicApp/LibrarySidebar.swift) highlights the current route. A sidebar choice, a recommendation and a deep link all use the same window history. Selecting the current destination again keeps the existing visit, including its scroll position and Forward history.

Select an album, then choose **View** on a recommendation. Use **Back** and **Forward** in the toolbar to revisit both albums. On Mac, you can also use **⌘[** and **⌘]**. On iOS, swipe back or hold the native Back button to jump several levels. After going back, open a different album to clear Forward.

Choose **Preview second album** to open a sheet with its own stack. Choose **View** on a recommendation, then **Close** to return to the preview. Choose **Close** again to dismiss it. On Mac the sheet has its own Back, Forward and Close buttons along the bottom. The library keeps its own history and scroll positions.

## Try a restart

1. Open **Sunrise Drive** and set **Sort by** to **Artist**.
2. Open **Golden Hour** from the recommendations, select **Year**, then go Back.
3. Quit MusicApp and relaunch it. Sunrise Drive should reopen with **Artist** selected.
4. Go Forward. Golden Hour should reopen with **Year** selected. Go Back and choose a different recommendation to replace that forward entry.

## Try scroll restoration

1. Scroll partway through the 40 albums and open one near the middle of the window.
2. Scroll down its recommendations. Notice which row is at the top, then use **Back** to return to the same spot in the library.
3. Quit and relaunch at the library. The list should still be scrolled. Use **Forward** to return to the same recommendations.
4. On iOS, scroll until a row is partly hidden at the top. Let the list settle and quit. Increase Text Size in Settings and reopen MusicApp. The same album should be at the top with the same fraction of its row hidden.

[AlbumListView](MusicApp/AlbumListView.swift) and [AlbumDetailView](MusicApp/AlbumDetailView.swift) each use `.routeScrollPosition()` and mark their rows with `.routeScrollTarget(id:)`. Each visit remembers the first visible album by ID and falls back to the saved distance from the top if that album disappears. The detail view also uses `@RouteStorage` for its sort order. [MusicApp](MusicApp/MusicApp.swift) saves the history when navigation, the sort order or a scroll position changes.

Each window uses its own scene storage. [LibrarySession](MusicApp/LibrarySession.swift) also writes the last edited library to Application Support atomically. If the system restores an older copy of that same window, the newer revision wins. On a fresh launch the first window resumes the last library. Additional new windows start at Albums. Preview sheets are temporary and never overwrite library history.

## Deep links

The [deep link handler](MusicApp/MusicApp.swift) uses the same [registered routes](MusicApp/Routes.swift) as the sidebar. With the app installed, try these links on macOS.

```sh
open -b com.example.MusicApp 'myapp://library/artists'
open -b com.example.MusicApp 'myapp://library/years'
open -b com.example.MusicApp 'myapp://album/sunrise-drive'
open -b com.example.MusicApp 'myapp://album/sunrise-drive?presentation=sheet'
```

For the iOS simulator, replace `open -b com.example.MusicApp` with `xcrun simctl openurl booted`.

## UI tests

To keep your desktop free, run the iOS tests in a simulator and use [GitHub Actions](../../.github/workflows/ci.yml) for the native Mac UI tests. Both jobs run on pull requests. The tests use separate saved histories and relaunch MusicApp to verify sidebar navigation, search, sort order and scroll restoration.

Run this from the MusicApp directory, substituting an available simulator from `xcrun simctl list devices available`.

```sh
xcodebuild test -project MusicApp.xcodeproj -scheme MusicApp \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5' -parallel-testing-enabled NO
```

Local macOS UI tests take control of the active desktop, including mouse and keyboard input. To run them in a dedicated Mac session, use the following command.

```sh
xcodebuild test -project MusicApp.xcodeproj -scheme MusicApp \
  -destination 'platform=macOS' -parallel-testing-enabled NO
```
