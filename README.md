# Broadcastly

Mirror Android notifications to macOS via LocalSend protocol.

## Architecture

```
┌─────────────────┐      LocalSend v2      ┌─────────────────┐
│  Android App    │ ──────────────────────▶ │   macOS App     │
│  (Flutter)      │   Multicast Discovery   │  (Swift/SwiftUI) │
│  - Capture NL   │   Port 53317            │  - LocalSend    │
│  - Send JSON    │   HTTP                  │    Server        │
└─────────────────┘                         │  - Display Notif │
                                            │  - Menu Bar UI   │
                                            └─────────────────┘
```

## Tech Stack

- **Android**: Flutter 3.x + flutter_notification_listener
- **macOS**: Swift 5.9 + SwiftUI + SwiftNIO
- **Protocol**: LocalSend v2 (multicast discovery + HTTP)

## Project Structure

```
broadcaster/
├── android/                    # Flutter Android app
│   └── lib/
│       ├── main.dart           # App entry + service wiring
│       ├── models/
│       │   └── notification_data.dart
│       ├── screens/
│       │   ├── home_screen.dart
│       │   └── settings_screen.dart
│       └── services/
│           ├── localsend_service.dart
│           ├── notification_capture_service.dart
│           └── background_service.dart
├── macos/                      # Swift macOS menu bar app
│   └── Sources/
│       ├── main.swift          # App entry
│       ├── AppDelegate.swift   # Lifecycle + wiring
│       ├── LocalSendServer.swift   # TCP server (port 53317)
│       ├── LocalSendHandler.swift   # LocalSend v2 protocol
│       ├── NotificationData.swift   # Shared data model
│       ├── NotificationDisplayService.swift
│       ├── MenuBarController.swift
│       ├── ContentView.swift
│       └── SettingsView.swift
├── docs/                       # Planning docs
│   └── superpowers/
│       ├── plans/
│       │   └── 2026-05-28-broadcastly.md
│       └── TODO.md
├── SPEC.md                     # Project specification
└── README.md
```

## Build Instructions

### Android

Requires Flutter SDK 3.x + Android SDK

```bash
cd android

# Get dependencies
flutter pub get

# Build debug APK
flutter build apk --debug

# Build release APK
flutter build apk --release
```

The APK will be at: `android/build/app/outputs/flutter-apk/app-debug.apk`

### macOS

Requires macOS 13+, Xcode 15+, XcodeGen

```bash
cd macos

# Generate Xcode project (requires XcodeGen)
xcodegen generate

# Open in Xcode
open Broadcastly.xcodeproj

# Or build from command line
xcodebuild -project Broadcastly.xcodeproj -scheme Broadcastly -configuration Debug build
```

## Permissions Required

### Android
- `BIND_NOTIFICATION_LISTENER_SERVICE` — read notifications
- `INTERNET` — network communication
- `ACCESS_WIFI_STATE` — network discovery
- `ACCESS_NETWORK_STATE` — network state
- `RECEIVE_BOOT_COMPLETED` — auto-start
- `POST_NOTIFICATIONS` — foreground service

### macOS
- Network access (incoming + outgoing)
- App Sandbox enabled
- User Notifications

## How It Works

1. **Discovery**: Android sends multicast UDP to `224.0.0.167:53317`
2. **macOS responds** with its info (alias, IP, port)
3. **Android stores** discovered devices
4. **On notification**: Android sends JSON via LocalSend prepare-upload/upload flow
5. **macOS receives** notification and displays via UNUserNotificationCenter

## License

MIT
