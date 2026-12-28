# Buho Swift

Native SwiftUI version of Buho for macOS 14 or later (Intel and Apple silicon).

Open `Buho.xcodeproj` in Xcode and press Run, or from Terminal:

```sh
xcodebuild -project Buho.xcodeproj -target Buho -configuration Release build
```

Keys and history are stored in `~/Library/Application Support/Buho`.

The panel can also be opened from an iPhone on the home Wi-Fi (port 8766, protected by a PIN).

Updates: the app installs the latest GitHub release when it is newer and has a `Buho-Swift.zip`
file (built by the "Build Swift app" workflow).

## Búho Link · v13 beta

[Configuración y prueba de relevo en español](BUHO-LINK.es.md)

Enable Búho Link on each Mac using the same Tuya project on a trusted LAN. Bonjour discovers peers. TLS with a project-derived pre-shared key protects the connection. Each Mac keeps its own SQLite history and can poll independently. During a network partition, both can consume Tuya quota. The optional password-encrypted transfer file includes Tuya settings, not history or web sessions.

Run `bash Swift/Tests/link.sh` from the repository root for offline tests. Add `--network` on macOS to start temporary Bonjour peers with randomized test credentials, verify failover and reconcile offline readings. These tests do not contact Tuya.
