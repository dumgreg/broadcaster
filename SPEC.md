# Broadcastly: Android → macOS Notification Broadcasting

> Specification for a notification mirroring system using the LocalSend protocol.

---

## Overview

A two-app system that mirrors Android notifications to macOS in real-time using LocalSend's secure P2P file transfer.

| Endpoint | Platform | Framework |
|----------|---------|-----------|
| **Sender** | Android | Flutter |
| **Receiver** | macOS | Native Swift |

---

## Architecture

```
┌─────────────────┐                     ┌─────────────────┐
│   Android App   │──LocalSend v2──────▶│    macOS App    │
│  (Flutter NLS)  │   HTTPS/TCP         │  (Swift Native) │
│                 │   224.0.0.167:53317 │                 │
│ • Captures notif│                     │ • Menu bar icon │
│ • Encodes .json│                     │ • Displays notif│
│ • Uploads via   │                     │ • Settings UI   │
│   LocalSend API │◀────────────────────│ • Dismiss sync  │
│                 │   (files only)      │                 │
└─────────────────┘                     └─────────────────┘
```

**Data Flow:**
1. Android: `NotificationListenerService` intercepts notification
2. Android: Extract title, body, app name, icon (Base64) → serialize to `.json`
3. Android: `POST /prepare-upload` + `POST /upload` via LocalSend API
4. macOS: LocalSend receiver → parses JSON notification → displays via `UNUserNotificationCenter`
5. macOS: Optional → send dismiss signal back via LocalSend (reverse upload)

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| **Android App** | Flutter 3.x + flutter_notification_listener |
| **macOS App** | Swift 5.9+ + SwiftUI MenuBarExtra |
| **Protocol** | LocalSend v2 REST API |
| **Transport** | HTTPS (self-signed cert on port 53317) |
| **Discovery** | LocalSend multicast UDP 224.0.0.167:53317 |
| **Data Format** | JSON notification files |

---

## Component 1: Android App (Sender)

### Platform & Permissions
- **Min SDK**: 26 (Android 8.0)
- **Target SDK**: 34 (Android 14)
- **Required Permission**: `BIND_NOTIFICATION_LISTENER_SERVICE` (user-granted)

### Core Features
1. **Notification Capture**
   - Service runs in foreground (persistent notification)
   - Captures: title, body, app name, package name, timestamp
   - Base64-encodes app icon (48x48 PNG)
   - Configurable app filters (whitelist/blacklist)

2. **LocalSend Integration**
   - Discovers macOS receivers via multicast
   - Sends notification JSON via LocalSend v2 API
   - Handles self-signed certs (Network Security Config)
   - Graceful fallback to HTTP mode

3. **Settings UI**
   - Toggle notification mirroring on/off
   - Per-app filter list
   - Target device selector
   - Service status indicator

4. **Background Execution**
   - Foreground service with notification
   - Boot-completed receiver for auto-start
   - Battery optimization exemption request

### Project Structure
```
android/
├── lib/
│   ├── main.dart
│   ├── services/
│   │   ├── notification_capture_service.dart
│   │   └── localsend_service.dart
│   ├── models/
│   │   └── notification_data.dart
│   ├── screens/
│   │   ├── home_screen.dart
│   │   └── settings_screen.dart
│   └── utils/
│       └── app_filter.dart
├── android/
│   ├── app/src/main/AndroidManifest.xml
│   └── app/src/main/res/xml/network_security_config.xml
└── pubspec.yaml
```

---

## Component 2: macOS App (Receiver)

### Platform & Entitlements
- **Min macOS**: 13.0 (Ventura)
- **Required**: None beyond standard (no special entitlements needed for local notifications)

### Core Features
1. **LocalSend Server**
   - Runs LocalSend-compatible HTTP server on port 53317
   - Accepts notification JSON files via `POST /prepare-upload` + `POST /upload`
   - Handles TLS with self-signed certificate

2. **Menu Bar Interface**
   - `MenuBarExtra` with popover
   - Device status (connected, pending notifications)
   - Recent notifications list (last 20)
   - Per-app filter settings
   - Toggle on/off

3. **Native Notifications**
   - Uses `UNUserNotificationCenter`
   - Displays: Title (app name), Body (notification content)
   - App icon from Base64 or default
   - Action: Dismiss locally
   - Action: Dismiss on Android (sends back via LocalSend)

4. **Settings Persistence**
   - `UserDefaults` for app filters and preferences
   - Device fingerprint stored for reconnection

### Project Structure
```
macos/
├── Sources/
│   ├── main.swift
│   ├── BroadcastlyApp.swift
│   ├── Views/
│   │   ├── MenuBarPopover.swift
│   │   └── SettingsView.swift
│   ├── Services/
│   │   ├── LocalSendServer.swift
│   │   └── NotificationDisplayService.swift
│   └── Models/
│       └── NotificationData.swift
├── Resources/
│   ├── Assets.xcassets/
│   └── Info.plist
└── Broadcastly.entitlements
```

---

## Data Format

### Notification JSON Schema
```json
{
  "type": "notification",
  "version": 1,
  "timestamp": 1716896000000,
  "id": "uuid-v4",
  "source": {
    "appName": "WhatsApp",
    "package": "com.whatsapp",
    "iconBase64": "iVBORw0KGgoAAAANSUhEUgAAAD..."
  },
  "content": {
    "title": "John Doe",
    "body": "Hey, what's up?",
    "priority": "high",
    "category": "message"
  },
  "action": {
    "dismissKey": "dismiss:abc123",
    "replySupported": false
  }
}
```

### MIME Types
- `application/json` or `text/plain` for notification files
- Receiver identifies by `type` field in JSON

---

## Error Handling

| Scenario | Android | macOS |
|----------|---------|-------|
| No notification permission | Show permission request dialog | N/A |
| No LocalSend receiver found | Retry every 30s, exponential backoff | Server always listening |
| Network error | Log error, queue for retry | Log error, discard |
| Self-signed cert issue | Fall back to HTTP mode (port 53317) | N/A |
| Invalid JSON received | N/A | Log error, ignore file |
| macOS notification denied | N/A | Show prompt to enable in System Settings |

---

## Security Considerations

| Concern | Mitigation |
|---------|-----------|
| Self-signed certs | Trust via fingerprint, no CA needed |
| Local network only | No internet connectivity required |
| Data privacy | Notifications never leave local network |
| Permission abuse | User explicitly grants NLS access |
| macOS notifications denied | Graceful degradation, show settings link |

---

## Implementation Phases

### Phase 1: Core Infrastructure
- Project scaffolding (Flutter + Swift)
- Basic LocalSend discovery and ping-pong
- Empty file transfer (verify connection works)

### Phase 2: Android Sender
- NotificationListenerService implementation
- JSON serialization
- LocalSend upload integration
- Foreground service setup

### Phase 3: macOS Receiver
- LocalSend server implementation
- MenuBarExtra setup
- Native notification display
- Settings persistence

### Phase 4: Settings & Polish
- App filter UI (both platforms)
- Dismiss sync (reverse LocalSend)
- Error handling and retry logic
- Testing & documentation

---

## Out of Scope

- ~~Notification history sync (macOS → Android)~~
- ~~Reply to notifications from macOS~~
- ~~Push notification support (cloud-based)~~
- ~~iOS implementation~~
- ~~Windows/Linux receivers~~

---

## Glossary

| Term | Definition |
|------|------------|
| **NLS** | NotificationListenerService (Android) |
| **LocalSend** | Open P2P file transfer protocol |
| **Fingerprint** | SHA-256 hash of device TLS certificate |
| **MenuBarExtra** | SwiftUI macOS menu bar component |
| **Base64** | Binary-to-text encoding for icons |

---

## References

- [LocalSend Protocol v2](https://github.com/localsend/protocol)
- [LocalSend REST API](https://deepwiki.com/localsend/localsend/6-rest-api-reference)
- [flutter_notification_listener](https://pub.dev/packages/flutter_notification_listener)
- [SwiftUI MenuBarExtra](https://developer.apple.com/documentation/SwiftUI/Building-and-customizing-the-menu-bar-with-SwiftUI)
- [UNUserNotificationCenter](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter)
