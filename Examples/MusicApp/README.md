# MusicApp

Open [MusicApp.xcodeproj](MusicApp.xcodeproj) and run the MusicApp scheme on **My Mac** (macOS 15+) or an **iPhone or iPad** (iOS 18+). The project uses the local SwiftUIRoutes package for navigation and [SettingsUI](https://github.com/gabriel/swift-settings-ui/tree/0.1.9) for grouped forms and rows. SettingsUI and its FormsUI dependency are scoped to this example. Each window owns its navigation path and sheet selection.

Select an album, then choose **View** on a recommendation. Use **Back** and **Forward** in the toolbar to revisit both albums. On Mac, you can also use **⌘[** and **⌘]**. On iOS, swipe back or hold the native Back button to jump several levels. After going back, open a different album to clear Forward.

Choose **Preview second album** to open a sheet with its own stack. Choose **View** on a recommendation, then **Close** to return to the preview. Choose **Close** again to dismiss it. The library keeps its own Back and Forward history.

## Try a restart

1. Open **Sunrise Drive** and set **Sort by** to **Artist**.
2. Open **Golden Hour** from the recommendations, select **Year**, then go Back.
3. Quit MusicApp and relaunch it. Sunrise Drive should reopen with **Artist** selected.
4. Go Forward. Golden Hour should reopen with **Year** selected. Go Back and choose a different recommendation to replace that forward entry.

[AlbumDetailView](MusicApp/AlbumDetailView.swift) uses `@RouteStorage` to remember a choice per visit. [MusicApp](MusicApp/MusicApp.swift) saves the library history when a route or sort order changes and looks up albums by ID on restore. Each window uses its own scene storage. If the system starts a fresh session, the first window resumes the last saved library from user defaults. Additional new windows start at Albums. Preview sheets are temporary and never overwrite the library history.

## Deep links

The [deep link handler](MusicApp/MusicApp.swift) uses the same [registered album view](MusicApp/Routes.swift) for both presentations. With the app installed, try these links on macOS.

```sh
open -b com.example.MusicApp 'myapp://album/sunrise-drive'
open -b com.example.MusicApp 'myapp://album/sunrise-drive?presentation=sheet'
```

For the iOS simulator, replace `open -b com.example.MusicApp` with `xcrun simctl openurl booted`.

## UI tests

Choose **Product → Test** in Xcode or run the following from this directory. Adjust the simulator name and OS to match your installation. macOS may request authorization for Xcode UI automation.

```sh
xcodebuild test -project MusicApp.xcodeproj -scheme MusicApp \
  -destination 'platform=macOS' -parallel-testing-enabled NO
xcodebuild test -project MusicApp.xcodeproj -scheme MusicApp \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.0' -parallel-testing-enabled NO
```
