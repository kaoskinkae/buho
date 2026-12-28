# Buho Swift

Native SwiftUI version of Buho for macOS 14 or later (Intel and Apple silicon).

Open `Buho.xcodeproj` in Xcode and press Run, or from Terminal:

```sh
xcodebuild -project Buho.xcodeproj -target Buho -configuration Release build
```

It shares keys and history with the Python version (`~/Library/Application Support/Buho`).
Run only one of the two at a time, or they will use twice the Tuya API quota.

Not ported yet: viewing the panel on iPhone and in-app installation of updates
(it opens the Releases page instead).
