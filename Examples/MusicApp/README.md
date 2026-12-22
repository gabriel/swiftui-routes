# MusicApp

Open [MusicApp.xcodeproj](MusicApp.xcodeproj) and run the MusicApp scheme on **My Mac** (macOS 15+) or an **iPhone or iPad** (iOS 17+). The project uses the local SwiftUIRoutes package. Each window owns its navigation path and sheet selection.

Select an album to push it onto the library stack. Choose **Preview second album** to open a sheet with its own stack. Choose **View** on a recommendation, then **Close** to return to the preview. Choose **Close** again to dismiss it.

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
