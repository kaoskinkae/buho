# Buho Swift

Native SwiftUI version of Buho for macOS 14 or later (Intel and Apple silicon).

Open `Buho.xcodeproj` in Xcode and press Run, or from Terminal:

```sh
xcodebuild -project Buho.xcodeproj -target Buho -configuration Release build
```

It shares keys and history with the Python version (`~/Library/Application Support/Buho`).
Run only one of the two at a time, or they will use twice the Tuya API quota.

The panel can also be opened from an iPhone on the home Wi-Fi (port 8766, protected by a PIN).

Updates: the app installs the latest GitHub release when it is newer and has a `Buho-Swift.zip`
file (built by the "Build Swift app" workflow).
