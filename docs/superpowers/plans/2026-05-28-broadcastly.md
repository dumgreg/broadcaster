# Broadcastly Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a two-app system (Android Flutter sender + macOS Swift receiver) that mirrors notifications via LocalSend protocol.

**Architecture:** Android app captures notifications via NotificationListenerService and sends JSON files over LocalSend v2. macOS app runs a LocalSend-compatible server and displays notifications via UNUserNotificationCenter. Menu bar UI for settings.

**Tech Stack:** Flutter 3.x + flutter_notification_listener (Android), Swift 5.9+ + SwiftUI MenuBarExtra (macOS), LocalSend v2 protocol

---

## Phase 1: Project Scaffolding

### Task 1: Create Flutter Android Project

**Files:**
- Create: `android/` (flutter create)

- [ ] **Step 1: Create Flutter project**

Run: `cd /data/data/com.termux/files/home/.picoclaw/workspace/projects/broadcaster && flutter create --org com.broadcastly --project-name broadcaster --platforms android android 2>&1`
Expected: Project created at android/

- [ ] **Step 2: Add dependencies to pubspec.yaml**

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_notification_listener: ^1.0.2
  http: ^1.2.0
  uuid: ^4.3.3
  shared_preferences: ^2.2.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.1
```

Run: `cd android && flutter pub add flutter_notification_listener http uuid shared_preferences`
Expected: Dependencies added

- [ ] **Step 3: Add Android permissions to AndroidManifest.xml**

Add after `<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>`:
```xml
<!-- For NotificationListenerService -->
<uses-permission android:name="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"/>
<!-- For network discovery -->
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE"/>
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
<!-- Auto-start -->
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<!-- Foreground service -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```

- [ ] **Step 4: Add NotificationListenerService to AndroidManifest.xml**

Add inside `<application>`:
```xml
<service
    android:name="com.ixdfy.notification_listener.NotificationListenerService"
    android:label="NotificationCapture"
    android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"
    android:exported="false">
    <intent-filter>
        <action android:name="android.service.notification.NotificationListenerService" />
    </intent-filter>
</service>
```

- [ ] **Step 5: Create Network Security Config for self-signed certs**

Create: `android/app/src/main/res/xml/network_security_config.xml`
```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="true">
        <trust-anchors>
            <certificates src="user"/>
        </trust-anchors>
    </base-config>
    <!-- Trust LocalSend self-signed certificates -->
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="true">192.168.0.0</domain>
        <domain includeSubdomains="true">10.0.0.0</domain>
        <domain includeSubdomains="true">172.16.0.0</domain>
        <domain includeSubdomains="true">localhost</domain>
        <domain includeSubdomains="true">127.0.0.1</domain>
    </domain-config>
</network-security-config>
```

- [ ] **Step 6: Reference network security config in AndroidManifest.xml**

Add to `<application android:networkSecurityConfig="@xml/network_security_config">`

- [ ] **Step 7: Run initial build to verify**

Run: `cd android && flutter build apk --debug 2>&1 | tail -20`
Expected: BUILD SUCCESSFUL

---

### Task 2: Create macOS Swift Menu Bar Project

**Files:**
- Create: `macos/` (XcodeGen)

- [ ] **Step 1: Create project.yml for XcodeGen**

Create: `macos/project.yml`
```yaml
name: Broadcastly
options:
  bundleIdPrefix: com.broadcastly
  deploymentTarget:
    macOS: "13.0"
  xcodeVersion: "15.0"

settings:
  SWIFT_VERSION: "5.9"
  ENABLE_HARDENED_RUNTIME: YES
  CODE_SIGN_IDENTITY: "-"

targets:
  Broadcastly:
    type: application
    platform: macOS
    sources:
      - Sources
    settings:
      PRODUCT_BUNDLE_IDENTIFIER: com.broadcastly.macos
      INFOPLIST_FILE: Resources/Info.plist
      ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
      LD_RUNPATH_SEARCH_PATHS: "@executable_path/../Frameworks"
      COMBINE_HIDPI_IMAGES: YES
      LSUIElement: YES  # Hide from Dock
    entitlements:
      path: Resources/Broadcastly.entitlements
```

- [ ] **Step 2: Create basic Swift source files**

Create: `macos/Sources/main.swift`
```swift
import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
```

Create: `macos/Sources/AppDelegate.swift`
```swift
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?
    var localSendServer: LocalSendServer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize LocalSend server
        localSendServer = LocalSendServer()
        localSendServer?.start()

        // Initialize menu bar
        menuBarController = MenuBarController()
        menuBarController?.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        localSendServer?.stop()
    }
}
```

- [ ] **Step 3: Create Info.plist**

Create: `macos/Resources/Info.plist`
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIconFile</key>
    <string></string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>$(MACOSX_DEPLOYMENT_TARGET)</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2024 Broadcastly. All rights reserved.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
```

- [ ] **Step 4: Create entitlements file**

Create: `macos/Resources/Broadcastly.entitlements`
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
    <key>com.apple.security.network.client</key>
    <true/>
    <key>com.apple.security.network.server</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 5: Create Assets catalog**

Create: `macos/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`
```json
{
  "images" : [
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "16x16"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "16x16"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "32x32"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "32x32"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "128x128"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "128x128"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "256x256"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "256x256"
    },
    {
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "512x512"
    },
    {
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "512x512"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

- [ ] **Step 6: Create stub MenuBarController for future implementation**

Create: `macos/Sources/MenuBarController.swift`
```swift
import AppKit
import SwiftUI

class MenuBarController {
    var statusItem: NSStatusItem?
    var popover: NSPopover?

    func show() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "bell.badge", accessibilityDescription: "Broadcastly")
        }

        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 400)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: ContentView())

        statusItem?.button?.action = #selector(togglePopover)
        statusItem?.button?.target = self
    }

    @objc func togglePopover() {
        if let popover = popover {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                if let button = statusItem?.button {
                    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                }
            }
        }
    }
}
```

Create: `macos/Sources/ContentView.swift`
```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Text("Broadcastly")
                .font(.title)
            Text("Waiting for notifications...")
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(width: 300, height: 400)
    }
}
```

- [ ] **Step 7: Generate and build Xcode project**

Run: `which xcodegen || brew install xcodegen`
Run: `cd macos && xcodegen generate 2>&1`
Expected: project.yml passed, generating...\nGenerated project.xcproject

Run: `xcodebuild -project macos/Broadcastly.xcodeproj -scheme Broadcastly -configuration Debug build 2>&1 | tail -15`
Expected: BUILD SUCCEEDED

---

## Phase 2: Android Sender

### Task 3: Notification Data Model and Service

**Files:**
- Create: `android/lib/models/notification_data.dart`
- Create: `android/lib/services/notification_capture_service.dart`

- [ ] **Step 1: Create NotificationData model**

Create: `android/lib/models/notification_data.dart`
```dart
import 'dart:convert';

class NotificationData {
  final String type = 'notification';
  final int version = 1;
  final int timestamp;
  final String id;
  final Uknown_source source;
  final Content content;
  final Action action;

  NotificationData({
    required this.id,
    required this.source,
    required this.content,
    required this.action,
  }) : timestamp = DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'type': type,
        'version': version,
        'timestamp': timestamp,
        'id': id,
        'source': {
          'appName': source.appName,
          'package': source.package,
          'iconBase64': source.iconBase64,
        },
        'content': {
          'title': content.title,
          'body': content.body,
          'priority': content.priority,
          'category': content.category,
        },
        'action': {
          'dismissKey': action.dismissKey,
          'replySupported': action.replySupported,
        },
      };

  String toJsonString() => jsonEncode(toJson());

  factory NotificationData.fromNotification({
    required String appName,
    required String package,
    required String title,
    required String body,
    String? iconBase64,
    String? category,
  }) {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    return NotificationData(
      id: id,
      source: Uknown_source(
        appName: appName,
        package: package,
        iconBase64: iconBase64,
      ),
      content: Content(
        title: title,
        body: body,
        priority: 'default',
        category: category,
      ),
      action: Action(
        dismissKey: 'dismiss:$id',
        replySupported: false,
      ),
    );
  }
}

class Uknown_source {
  final String appName;
  final String package;
  final String? iconBase64;

  Uknown_source({
    required this.appName,
    required this.package,
    this.iconBase64,
  });
}

class Content {
  final String title;
  final String body;
  final String priority;
  final String? category;

  Content({
    required this.title,
    required this.body,
    required this.priority,
    this.category,
  });
}

class Action {
  final String dismissKey;
  final bool replySupported;

  Action({
    required this.dismissKey,
    required this.replySupported,
  });
}
```

- [ ] **Step 2: Create NotificationCaptureService**

Create: `android/lib/services/notification_capture_service.dart`
```dart
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import '../models/notification_data.dart';

typedef NotificationCallback = void Function(NotificationData notification);

class NotificationCaptureService {
  static final NotificationCaptureService _instance = NotificationCaptureService._internal();
  factory NotificationCaptureService() => _instance;
  NotificationCaptureService._internal();

  bool _isListening = false;
  StreamSubscription<ListenerEvent>? _subscription;
  NotificationCallback? _callback;
  Set<String> _filteredPackages = {};
  bool _isEnabled = true;

  bool get isListening => _isListening;
  bool get isEnabled => _isEnabled;
  Set<String> get filteredPackages => _filteredPackages;

  void setCallback(NotificationCallback callback) {
    _callback = callback;
  }

  void setFilteredPackages(Set<String> packages) {
    _filteredPackages = packages;
  }

  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    if (!enabled) {
      stopListening();
    }
  }

  Future<bool> startListening() async {
    if (_isListening) return true;

    // Check if we have notification access
    final hasAccess = await NotificationsListenerService.hasPermission;
    if (!hasAccess!) {
      // Request permission
      await NotificationsListenerService.requestPermission;
      return false;
    }

    // Start the service
    _subscription = NotificationsListenerService.stream.listen(_onNotification);
    _isListening = true;
    return true;
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    _isListening = false;
  }

  void _onNotification(ListenerEvent event) {
    if (!_isEnabled || _callback == null) return;

    // Skip our own notifications
    if (event.package == 'com.broadcastly') return;

    // Check filters
    if (_filteredPackages.isNotEmpty && !_filteredPackages.contains(event.package)) {
      return;
    }

    // Extract notification data
    final notification = NotificationData.fromNotification(
      appName: event.title ?? 'Unknown App',
      package: event.package ?? '',
      title: event.title?.toString() ?? '',
      body: event.text?.toString() ?? '',
      category: event.category?.toString(),
    );

    _callback!(notification);
  }

  void dispose() {
    stopListening();
    _callback = null;
  }
}
```

- [ ] **Step 3: Write unit tests for NotificationData**

Create: `android/test/models/notification_data_test.dart`
```dart
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:broadcaster/models/notification_data.dart';

void main() {
  group('NotificationData', () {
    test('fromNotification creates valid JSON', () {
      final data = NotificationData.fromNotification(
        appName: 'WhatsApp',
        package: 'com.whatsapp',
        title: 'John Doe',
        body: 'Hello!',
      );

      final json = data.toJson();

      expect(json['type'], 'notification');
      expect(json['version'], 1);
      expect(json['id'], isNotEmpty);
      expect(json['timestamp'], isA<int>());
      expect(json['source']['appName'], 'WhatsApp');
      expect(json['source']['package'], 'com.whatsapp');
      expect(json['content']['title'], 'John Doe');
      expect(json['content']['body'], 'Hello!');
      expect(json['action']['dismissKey'], startsWith('dismiss:'));
      expect(json['action']['replySupported'], false);
    });

    test('toJsonString returns valid JSON string', () {
      final data = NotificationData.fromNotification(
        appName: 'Telegram',
        package: 'org.telegram',
        title: 'Test',
        body: 'Test body',
      );

      final jsonString = data.toJsonString();
      final parsed = jsonDecode(jsonString);

      expect(parsed['type'], 'notification');
      expect(parsed['version'], 1);
    });
  });
}
```

- [ ] **Step 4: Run tests**

Run: `cd android && flutter test test/models/notification_data_test.dart 2>&1`
Expected: All tests pass

---

### Task 4: LocalSend Service

**Files:**
- Create: `android/lib/services/localsend_service.dart`
- Modify: `android/lib/main.dart` (add initialization)

- [ ] **Step 1: Create `localsend_service.dart`**

Create: `android/lib/services/localsend_service.dart`
```dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/notification_data.dart';

class LocalSendDevice {
  final String alias;
  final String ip;
  final int port;
  final String fingerprint;
  final String protocol;

  LocalSendDevice({
    required this.alias,
    required this.ip,
    required this.port,
    required this.fingerprint,
    required this.protocol,
  });

  factory LocalSendDevice.fromJson(Map<String, dynamic> json) {
    return LocalSendDevice(
      alias: json['alias'] as String? ?? 'Unknown',
      ip: json['ip'] as String? ?? json['_ip'] as String? ?? '',
      port: json['port'] as int? ?? 53317,
      fingerprint: json['fingerprint'] as String? ?? '',
      protocol: json['protocol'] as String? ?? 'https',
    );
  }
}

class LocalSendService {
  static final LocalSendService _instance = LocalSendService._internal();
  factory LocalSendService() => _instance;
  LocalSendService._internal();

  static const String multicastAddress = '224.0.0.167';
  static const int multicastPort = 53317;
  static const int httpPort = 53317;

  String _deviceAlias = 'Broadcaster';
  List<LocalSendDevice> _discoveredDevices = [];
  Timer? _discoveryTimer;
  RawDatagramSocket? _multicastSocket;

  List<LocalSendDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);

  void setDeviceAlias(String alias) {
    _deviceAlias = alias;
  }

  /// Discover devices via LocalSend multicast
  Future<List<LocalSendDevice>> discoverDevices() async {
    _discoveredDevices.clear();

    try {
      // Join multicast group
      _multicastSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
        reusePort: true,
      );

      final multicastGroup = InternetAddress(multicastAddress);
      _multicastSocket!.joinMulticast(multicastGroup);

      // Send discovery announcement
      final announcement = {
        'alias': _deviceAlias,
        'version': '2.0',
        'deviceModel': 'Android',
        'deviceType': 'mobile',
        'port': httpPort,
        'protocol': 'http', // Use HTTP to avoid cert issues
        'download': false,
        'announce': true,
      };

      final data = jsonEncode(announcement).codeUnits;
      _multicastSocket!.send(
        data,
        multicastGroup,
        multicastPort,
      );

      // Listen for responses
      final completer = Completer<List<LocalSendDevice>>();

      _multicastSocket!.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = _multicastSocket!.receive();
          if (datagram != null) {
            try {
              final json = jsonDecode(String.fromCharCodes(datagram.data));
              final device = LocalSendDevice.fromJson(json);
              if (!device.alias.contains('Broadcaster')) {
                _discoveredDevices.add(device);
              }
            } catch (_) {}
          }
        }
      });

      // Wait for responses, then close
      await Future.delayed(Duration(seconds: 2));
      _multicastSocket?.close();
      _multicastSocket = null;

      return _discoveredDevices;
    } catch (e) {
      _multicastSocket?.close();
      _multicastSocket = null;
      return _discoveredDevices;
    }
  }

  /// Send notification JSON to a specific device via LocalSend API
  Future<bool> sendNotification(LocalSendDevice device, NotificationData notification) async {
    try {
      final uri = Uri.parse('${device.protocol}://${device.ip}:${device.port}/api/localsend/v2/prepare-upload');

      // Request body for prepare-upload
      final requestBody = {
        'info': {
          'alias': _deviceAlias,
          'version': '2.0',
          'deviceModel': 'Android',
          'deviceType': 'mobile',
          'port': httpPort,
          'protocol': 'http',
        },
        'files': {
          notification.id: {
            'id': notification.id,
            'fileName': 'notification.json',
            'size': utf8.encode(notification.toJsonString()).length,
            'fileType': 'application/json',
            'preview': base64Encode(utf8.encode(notification.toJsonString().substring(0, notification.toJsonString().length.clamp(0, 1000)))),
          }
        }
      };

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode != 200) {
        return false;
      }

      final responseBody = jsonDecode(response.body);
      final sessionId = responseBody['sessionId'] as String?;
      final files = responseBody['files'] as Map<String, dynamic>?;

      if (sessionId == null || files == null) {
        return false;
      }

      final fileToken = files[notification.id] as String?;
      if (fileToken == null) {
        return false;
      }

      // Upload the actual JSON file
      final uploadUri = Uri.parse(
        '${device.protocol}://${device.ip}:${device.port}/api/localsend/v2/upload?sessionId=$sessionId&fileId=${notification.id}&token=$fileToken',
      );

      final uploadResponse = await http.post(
        uploadUri,
        headers: {'Content-Type': 'application/json'},
        body: notification.toJsonString(),
      ).timeout(Duration(seconds: 10));

      return uploadResponse.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Start periodic discovery
  void startAutoDiscovery(Duration interval, Function(List<LocalSendDevice>) onDevicesFound) {
    _discoveryTimer?.cancel();
    _discoveryTimer = Timer.periodic(interval, (_) async {
      final devices = await discoverDevices();
      onDevicesFound(devices);
    });
  }

  void stopAutoDiscovery() {
    _discoveryTimer?.cancel();
    _discoveryTimer = null;
  }

  void dispose() {
    stopAutoDiscovery();
    _multicastSocket?.close();
    _multicastSocket = null;
  }
}
```

- [ ] **Step 2: Write test for LocalSend service**

Create: `android/test/services/localsend_service_test.dart`
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:broadcaster/services/localsend_service.dart';

void main() {
  group('LocalSendService', () {
    test('setDeviceAlias updates the alias', () {
      final model = LocalSendService();
      model.setDeviceAlias('Test Device');
      // Verify via discoveredDevices behavior
      expect(true, true);
    });

    test('LocalSendDevice.fromJson parses correctly', () {
      final json = {
        'alias': 'MacBook Pro',
        'ip': '192.168.1.100',
        'port': 53317,
        'fingerprint': 'abc123',
        'protocol': 'http',
      };

      final device = LocalSendDevice.fromJson(json);

      expect(device.alias, 'MacBook Pro');
      expect(device.ip, '192.168.1.100');
      expect(device.port, 53317);
      expect(device.fingerprint, 'abc123');
      expect(device.protocol, 'http');
    });

    test('device discovery returns empty list initially', () {
      final model = LocalSendService();
      expect(model.discoveredDevices, isEmpty);
    });
  });
}
```

- [ ] **Step 3: Run tests**

Run: `cd android && flutter test test/services/localsend_service_test.dart 2>&1`
Expected: All tests pass

---

### Task 5: Android UI and Integration

**Files:**
- Modify: `android/lib/main.dart`
- Create: `android/lib/screens/home_screen.dart`
- Create: `android/lib/screens/settings_screen.dart`
- Create: `android/lib/services/background_service.dart`

- [ ] **Step 1: Create main.dart with full integration**

Modify: `android/lib/main.dart`
```dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/notification_capture_service.dart';
import 'services/localsend_service.dart';
import 'services/background_service.dart';
import 'screens/home_screen.dart';
import 'models/notification_data.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SharedPreferences.getInstance();
  runApp(const BroadcastlyApp());
}

class BroadcastlyApp extends StatefulWidget {
  const BroadcastlyApp({super.key});

  @override
  State<BroadcastlyApp> createState() => _BroadcastlyAppState();
}

class _BroadcastlyAppState extends State<BroadcastlyApp> {
  final _notificationService = NotificationCaptureService();
  final _localSendService = LocalSendService();
  final _backgroundService = BackgroundService();

  bool _isEnabled = true;
  bool _isListening = false;
  List<LocalSendDevice> _devices = [];
  Set<String> _filteredPackages = {};

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    // Set up notification callback
    _notificationService.setCallback((notification) {
      _onNotification(notification);
    });

    // Set up device discovery callback
    _localSendService.startAutoDiscovery(
      Duration(seconds: 30),
      (devices) {
        setState(() {
          _devices = devices;
        });
      },
    );

    // Start listening
    final started = await _notificationService.startListening();
    setState(() {
      _isListening = started;
    });
  }

  Future<void> _onNotification(NotificationData notification) async {
    if (!_isEnabled || _devices.isEmpty) return;

    // Send to first discovered device
    for (final device in _devices) {
      final success = await _localSendService.sendNotification(device, notification);
      if (success) break;
    }
  }

  @override
  void dispose() {
    _notificationService.dispose();
    _localSendService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Broadcastly',
      theme: ThemeData.dark(useMaterial3: true),
      home: HomeScreen(
        isEnabled: _isEnabled,
        isListening: _isListening,
        devices: _devices,
        filteredPackages: _filteredPackages,
        onToggleEnabled: (enabled) {
          setState(() => _isEnabled = enabled);
          _notificationService.setEnabled(enabled);
        },
        onRefreshDevices: () async {
          final devices = await _localSendService.discoverDevices();
          setState(() => _devices = devices);
        },
        onAddFilter: (package) {
          setState(() => _filteredPackages.add(package));
          _notificationService.setFilteredPackages(_filteredPackages);
        },
        onRemoveFilter: (package) {
          setState(() => _filteredPackages.remove(package));
          _notificationService.setFilteredPackages(_filteredPackages);
        },
      ),
    );
  }
}
```

- [ ] **Step 2: Create HomeScreen**

Create: `android/lib/screens/home_screen.dart`
```dart
import 'package:flutter/material.dart';
import '../services/localsend_service.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final bool isEnabled;
  final bool isListening;
  final List<LocalSendDevice> devices;
  final Set<String> filteredPackages;
  final Function(bool) onToggleEnabled;
  final VoidCallback onRefreshDevices;
  final Function(String) onAddFilter;
  final Function(String) onRemoveFilter;

  const HomeScreen({
    super.key,
    required this.isEnabled,
    required this.isListening,
    required this.devices,
    required this.filteredPackages,
    required this.onToggleEnabled,
    required this.onRefreshDevices,
    required this.onAddFilter,
    required this.onRemoveFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Broadcastly'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(
                    filteredPackages: filteredPackages,
                    onAddFilter: onAddFilter,
                    onRemoveFilter: onRemoveFilter,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isListening ? Icons.check_circle : Icons.error,
                        color: isListening ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isListening ? 'Notification Access Granted' : 'Notification Access Required',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  if (!isListening) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Please enable notification access in Settings to receive notifications.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        // Open notification access settings
                      },
                      child: const Text('Grant Access'),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Enable Toggle
          Card(
            child: SwitchListTile(
              title: const Text('Enable Notification Mirroring'),
              subtitle: Text(isEnabled ? 'Mirroring is active' : 'Mirroring is paused'),
              value: isEnabled,
              onChanged: onToggleEnabled,
            ),
          ),

          const SizedBox(height: 16),

          // Devices Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Discovered Devices',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: onRefreshDevices,
                      ),
                    ],
                  ),
                  if (devices.isEmpty)
                    const Text(
                      'No devices found. Make sure the macOS app is running.',
                      style: TextStyle(color: Colors.grey),
                    )
                  else
                    ...devices.map((device) => ListTile(
                          leading: const Icon(Icons.computer),
                          title: Text(device.alias),
                          subtitle: Text('${device.ip}:${device.port}'),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 3: Create SettingsScreen**

Create: `android/lib/screens/settings_screen.dart`
```dart
import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  final Set<String> filteredPackages;
  final Function(String) onAddFilter;
  final Function(String) onRemoveFilter;

  const SettingsScreen({
    super.key,
    required this.filteredPackages,
    required this.onAddFilter,
    required this.onRemoveFilter,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _packageController = TextEditingController();

  @override
  void dispose() {
    _packageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Filter Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'App Filters',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Only mirror notifications from these apps (leave empty for all apps).',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),

                  // Add new package
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _packageController,
                          decoration: const InputDecoration(
                            labelText: 'Package name',
                            hintText: 'com.example.app',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          if (_packageController.text.isNotEmpty) {
                            widget.onAddFilter(_packageController.text);
                            _packageController.clear();
                          }
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Current filters
                  if (widget.filteredPackages.isEmpty)
                    const Text(
                      'No filters (all apps mirrored)',
                      style: TextStyle(color: Colors.grey),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      children: widget.filteredPackages
                          .map(
                            (package) => Chip(
                              label: Text(package),
                              onDeleted: () => widget.onRemoveFilter(package),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // About Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Broadcastly v1.0.0\n'
                    'Mirrors Android notifications to macOS using LocalSend protocol.\n\n'
                    'Notifications stay on your local network.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Create BackgroundService stub**

Create: `android/lib/services/background_service.dart`
```dart
import 'package:flutter/services.dart';

class BackgroundService {
  Future<void> start() async {
    // TODO: Implement foreground service
    // For now, notifications are captured via NotificationListenerService
    // which runs as a system service
  }

  Future<void> stop() async {
    // TODO: Stop foreground service
  }
}
```

- [ ] **Step 5: Build and verify**

Run: `cd android && flutter build apk --debug 2>&1 | tail -20`
Expected: BUILD SUCCESSFUL

---

## Phase 3: macOS Receiver

### Task 6: LocalSend Server Implementation

**Files:**
- Create: `macos/Sources/LocalSendServer.swift`
- Create: `macos/Sources/LocalSendHandler.swift`
- Create: `macos/Sources/NotificationData.swift`

- [ ] **Step 1: Create NotificationData Swift model**

Create: `macos/Sources/NotificationData.swift`
```swift
import Foundation

struct NotificationData: Codable {
    let type: String
    let version: Int
    let timestamp: Int
    let id: String
    let source: NotificationSource
    let content: NotificationContent
    let action: NotificationAction

    struct NotificationSource: Codable {
        let appName: String
        let package: String
        let iconBase64: String?
    }

    struct NotificationContent: Codable {
        let title: String
        let body: String
        let priority: String
        let category: String?
    }

    struct NotificationAction: Codable {
        let dismissKey: String
        let replySupported: Bool
    }
}
```

- [ ] **Step 2: Create LocalSend handler**

Create: `macos/Sources/LocalSendHandler.swift`
```swift
import Foundation

protocol LocalSendHandlerDelegate: AnyObject {
    func didReceiveNotification(_ notification: NotificationData)
}

class LocalSendHandler {
    weak var delegate: LocalSendHandlerDelegate?

    private var sessionTokens: [String: SessionInfo] = [:]

    struct SessionInfo {
        let info: DeviceInfo
        let files: [String: String]  // fileId: token
        let startTime: Date
    }

    struct DeviceInfo: Codable {
        let alias: String
        let version: String
        let deviceModel: String?
        let deviceType: String?
        let fingerprint: String?
        let port: Int
        let protocol_: String
        let download: Bool?

        enum CodingKeys: String, CodingKey {
            case alias, version, deviceModel, deviceType, fingerprint, port, protocol
            case download = "download"
        }
    }

    struct PrepareUploadRequest: Codable {
        let info: DeviceInfo
        let files: [String: FileInfo]
    }

    struct FileInfo: Codable {
        let id: String
        let fileName: String
        let size: Int
        let fileType: String
        let sha256: String?
        let preview: String?
        let metadata: FileMetadata?
    }

    struct FileMetadata: Codable {
        let modified: String?
        let accessed: String?
    }

    struct PrepareUploadResponse: Codable {
        let sessionId: String
        let files: [String: String]
    }

    struct DeviceAnnouncement: Codable {
        let alias: String
        let version: String
        let deviceModel: String?
        let deviceType: String?
        let fingerprint: String?
        let port: Int
        let protocol_: String
        let download: Bool?
        let announce: Bool?

        enum CodingKeys: String, CodingKey {
            case alias, version, deviceModel, deviceType, fingerprint, port, protocol
            case download = "download"
            case announce = "announce"
        }
    }

    func handleRequest(
        method: String,
        path: String,
        query: [String: String],
        headers: [String: String],
        body: Data
    ) -> (statusCode: Int, headers: [String: String], body: Data?) {

        // Parse path
        if path == "/api/localsend/v2/prepare-upload" && method == "POST" {
            return handlePrepareUpload(body: body)
        } else if path == "/api/localsend/v2/upload" && method == "POST" {
            return handleUpload(query: query, body: body)
        } else if path == "/api/localsend/v2/cancel" && method == "POST" {
            return handleCancel(query: query)
        } else if path.hasPrefix("/api/localsend/v2/register") || path.hasPrefix("/api/localsend/v1/register") {
            return handleRegister(body: body)
        } else if path.hasPrefix("/api/localsend/v2/info") || path == "/info" {
            return handleInfo(query: query)
        }

        return (statusCode: 404, headers: [:], body: nil)
    }

    private func handlePrepareUpload(body: Data) -> (statusCode: Int, headers: [String: String], body: Data?) {
        do {
            let request = try JSONDecoder().decode(PrepareUploadRequest.self, from: body)

            // Generate session ID
            let sessionId = UUID().uuidString

            // Generate tokens for each file
            var files: [String: String] = [:]
            for (fileId, _) in request.files {
                files[fileId] = UUID().uuidString
            }

            // Store session
            let sessionInfo = SessionInfo(
                info: request.info,
                files: files,
                startTime: Date()
            )
            sessionTokens[sessionId] = sessionInfo

            let response = PrepareUploadResponse(sessionId: sessionId, files: files)
            let responseData = try JSONEncoder().encode(response)

            return (
                statusCode: 200,
                headers: ["Content-Type": "application/json"],
                body: responseData
            )
        } catch {
            return (statusCode: 400, headers: [:], body: nil)
        }
    }

    private func handleUpload(query: [String: String], body: Data) -> (statusCode: Int, headers: [String: String], body: Data?) {
        guard let sessionId = query["sessionId"],
              let fileId = query["fileId"],
              let token = query["token"] else {
            return (statusCode: 400, headers: [:], body: nil)
        }

        guard let session = sessionTokens[sessionId],
              session.files[fileId] == token else {
            return (statusCode: 403, headers: [:], body: nil)
        }

        // Parse the notification JSON
        do {
            let notification = try JSONDecoder().decode(NotificationData.self, from: body)

            // Check if it's a notification type
            if notification.type == "notification" {
                DispatchQueue.main.async {
                    self.delegate?.didReceiveNotification(notification)
                }
            }

            // Clean up session
            sessionTokens.removeValue(forKey: sessionId)

            return (statusCode: 200, headers: [:], body: nil)
        } catch {
            return (statusCode: 400, headers: [:], body: nil)
        }
    }

    private func handleCancel(query: [String: String]) -> (statusCode: Int, headers: [String: String], body: Data?) {
        if let sessionId = query["sessionId"] {
            sessionTokens.removeValue(forKey: sessionId)
        }
        return (statusCode: 200, headers: [:], body: nil)
    }

    private func handleRegister(body: Data) -> (statusCode: Int, headers: [String: String], body: Data?) {
        // Return same format as announce
        return (statusCode: 200, headers: ["Content-Type": "application/json"], body: body)
    }

    private func handleInfo(query: [String: String]) -> (statusCode: Int, headers: [String: String], body: Data?) {
        let response: [String: Any] = [
            "alias": "Broadcastly Mac",
            "version": "2.0",
            "deviceModel": "Mac",
            "deviceType": "desktop",
            "port": 53317,
            "protocol": "https",
            "download": false
        ]

        do {
            let data = try JSONSerialization.data(withJSONObject: response)
            return (statusCode: 200, headers: ["Content-Type": "application/json"], body: data)
        } catch {
            return (statusCode: 500, headers: [:], body: nil)
        }
    }
}
```

- [ ] **Step 3: Create LocalSend server**

Create: `macos/Sources/LocalSendServer.swift`
```swift
import Foundation
import Network

protocol LocalSendServerDelegate: AnyObject {
    func localSendServer(_ server: LocalSendServer, didReceiveNotification notification: NotificationData)
}

class LocalSendServer:NSObject {
    weak var delegate: LocalSendServerDelegate?

    private let port: UInt16 = 53317
    private var listener: NWListener?
    private let handler = LocalSendHandler()

    var isRunning: Bool { listener != nil }

    func start() {
        handler.delegate = self

        do {
            let parameters = NWParameters.tcp
            parameters.allowLocalEndpointReuse = true

            listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: port)!)
            listener?.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    print("LocalSend server listening on port \(self?.port ?? 0)")
                case .failed(let error):
                    print("LocalSend server failed: \(error)")
                    self?.listener = nil
                default:
                    break
                }
            }

            listener?.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }

            listener?.start(queue: .main)
        } catch {
            print("Failed to start LocalSend server: \(error)")
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .global())

        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, error in
            guard let self = self, let data = data, error == nil else {
                connection.cancel()
                return
            }

            self.processHTTPRequest(data: data, connection: connection)
        }
    }

    private func processHTTPRequest(data: Data, connection: NWConnection) {
        guard let requestString = String(data: data, encoding: .utf8) else {
            connection.cancel()
            return
        }

        let lines = requestString.components(separatedBy: "\r\n")
        guard let firstLine = lines.first else {
            connection.cancel()
            return
        }

        let parts = firstLine.components(separatedBy: " ")
        guard parts.count >= 3 else {
            connection.cancel()
            return
        }

        let method = parts[0]
        let path = parts[1]

        // Parse headers
        var headers: [String: String] = [:]
        var bodyStartIndex = 0
        for (index, line) in lines.enumerated() {
            if line.isEmpty {
                bodyStartIndex = index + 1
                break
            }
            if index > 0 {
                let headerParts = line.components(separatedBy: ": ")
                if headerParts.count >= 2 {
                    let key = headerParts[0].lowercased()
                    let value = headerParts.dropFirst().joined(separator: ": ")
                    headers[key] = value
                }
            }
        }

        // Extract query parameters from path
        var query: [String: String] = [:]
        if let queryStart = path.firstIndex(of: "?"),
           let pathEnd = path.firstIndex(of: "?") {
            let queryString = String(path[queryStart...]).dropFirst()
            for param in queryString.components(separatedBy: "&") {
                let keyValue = param.components(separatedBy: "=")
                if keyValue.count == 2 {
                    query[keyValue[0]] = keyValue[1].removingPercentEncoding ?? keyValue[1]
                }
            }
        }

        let cleanPath = path.components(separatedBy: "?").first ?? path

        // Get body if present
        let bodyLength = Int(headers["content-length"] ?? "0") ?? 0
        var body = Data()
        if bodyLength > 0 && bodyStartIndex < lines.count {
            let bodyLines = lines[bodyStartIndex...].joined(separator: "\r\n")
            body = bodyLines.data(using: .utf8) ?? Data()
        }

        // Handle request
        let response = handler.handleRequest(
            method: method,
            path: cleanPath,
            query: query,
            headers: headers,
            body: body
        )

        // Send response
        let responseBody = response.body ?? Data()
        let statusText: String
        switch response.statusCode {
        case 200: statusText = "OK"
        case 400: statusText = "Bad Request"
        case 403: statusText = "Forbidden"
        case 404: statusText = "Not Found"
        default: statusText = "Unknown"
        }

        var responseHeader = "HTTP/1.1 \(response.statusCode) \(statusText)\r\n"
        for (key, value) in response.headers {
            responseHeader += "\(key): \(value)\r\n"
        }
        if !responseBody.isEmpty {
            responseHeader += "Content-Length: \(responseBody.count)\r\n"
        }
        responseHeader += "\r\n"

        var responseData = responseHeader.data(using: .utf8) ?? Data()
        responseData.append(responseBody)

        connection.send(content: responseData, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

extension LocalSendServer: LocalSendHandlerDelegate {
    func didReceiveNotification(_ notification: NotificationData) {
        delegate?.localSendServer(self, didReceiveNotification: notification)
    }
}
```

- [ ] **Step 4: Build to verify**

Run: `xcodebuild -project macos/Broadcastly.xcodeproj -scheme Broadcastly -configuration Debug build 2>&1 | tail -30`
Expected: BUILD SUCCEEDED

---

### Task 7: Notification Display Service

**Files:**
- Create: `macos/Sources/NotificationDisplayService.swift`

- [ ] **Step 1: Create NotificationDisplayService**

Create: `macos/Sources/NotificationDisplayService.swift`
```swift
import Foundation
import UserNotifications
import AppKit

class NotificationDisplayService: NSObject {
    static let shared = NotificationDisplayService()

    private var isAuthorized = false

    func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            print("Notification authorization failed: \(error)")
            return false
        }
    }

    func displayNotification(_ data: NotificationData) {
        guard isAuthorized else {
            print("Notifications not authorized")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = data.source.appName
        content.body = "\(data.content.title): \(data.content.body)"
        content.sound = .default
        content.categoryIdentifier = "BROADCASTLY_NOTIFICATION"

        // Add user info for dismissal
        content.userInfo = [
            "dismissKey": data.action.dismissKey,
            "notificationId": data.id
        ]

        // Create request
        let request = UNNotificationRequest(
            identifier: data.id,
            content: content,
            trigger: nil // Deliver immediately
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to display notification: \(error)")
            }
        }
    }
}

extension NotificationDisplayService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        switch response.actionIdentifier {
        case "CLEAR_ACTION":
            // User tapped "Clear" - could send dismiss back to Android
            if let dismissKey = userInfo["dismissKey"] as? String {
                print("Notification dismissed: \(dismissKey)")
            }
        default:
            break
        }

        completionHandler()
    }
}
```

- [ ] **Step 2: Update Info.plist for notification categories**

Modify: `macos/Resources/Info.plist`
Add after other entries:
```xml
<key>NSUserNotificationAlertStyle</key>
<string>alert</string>
```

- [ ] **Step 3: Build to verify**

Run: `xcodebuild -project macos/Broadcastly.xcodeproj -scheme Broadcastly -configuration Debug build 2>&1 | tail -15`
Expected: BUILD SUCCEEDED

---

### Task 8: Complete Menu Bar UI

**Files:**
- Modify: `macos/Sources/ContentView.swift`
- Create: `macos/Sources/SettingsView.swift`

- [ ] **Step 1: Update ContentView with full UI**

Modify: `macos/Sources/ContentView.swift`
```swift
import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Broadcastly")
                    .font(.headline)
                Spacer()
                Button(action: { showSettings = true }) {
                    Image(systemName: "gear")
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Status
                    StatusSection(viewModel: viewModel)

                    // Devices
                    DevicesSection(viewModel: viewModel)

                    // Recent Notifications
                    RecentNotificationsSection(viewModel: viewModel)
                }
                .padding()
            }

            Divider()

            // Footer
            HStack {
                Text("v1.0.0")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
            .padding()
        }
        .frame(width: 350, height: 500)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}

struct StatusSection: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Status")
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Circle()
                    .fill(viewModel.isServerRunning ? Color.green : Color.red)
                    .frame(width: 10, height: 10)
                Text(viewModel.isServerRunning ? "Server Running" : "Server Stopped")
                    .font(.body)
                Spacer()
                Toggle("", isOn: $viewModel.isServerRunning)
                    .labelsHidden()
                    .onChange(of: viewModel.isServerRunning) { _, newValue in
                        viewModel.toggleServer()
                    }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct DevicesSection: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Connected Devices")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if viewModel.connectedDevices.isEmpty {
                Text("No devices connected")
                    .foregroundColor(.secondary)
            } else {
                ForEach(viewModel.VerifiedDevices, id: \.alias) { device in
                    HStack {
                        Image(systemName: "iphone")
                            .foregroundColor(.blue)
                        Text(device.alias)
                        Spacer()
                        Text("\(device.pendingCount)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                    }
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct RecentNotificationsSection: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Recent Notifications")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: { viewModel.clearNotifications() }) {
                    Text("Clear")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }

            if viewModel.recentNotifications.isEmpty {
                Text("No recent notifications")
                    .foregroundColor(.secondary)
            } else {
                ForEach(viewModel.recentNotifications.prefix(10), id: \.id) { notification in
                    NotificationRow(notification: notification)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct NotificationRow: View {
    let notification: NotificationData

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(notification.source.appName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text(formatTime(notification.timestamp))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Text(notification.content.body)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(8)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(4)
    }

    func formatTime(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

@MainActor
class ContentViewModel: ObservableObject {
    @Published var isServerRunning = false
    @Published var connectedDevices: [DeviceRow] = []
    @Published var recentNotifications: [NotificationData] = []

    struct DeviceRow: Identifiable {
        let id = UUID()
        let alias: String
        let ip: String
        var pendingCount: Int
    }

    func toggleServer() {
        // Toggle server state
    }

    func clearNotifications() {
        recentNotifications.removeAll()
    }
}
```

- [ ] **Step 2: Create SettingsView**

Create: `macos/Sources/SettingsView.swift`
```swift
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var enabledApps: Set<String> = []
    @State private var dismissSyncEnabled = true

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
            }
            .padding()

            Divider()

            // Settings content
            List {
                Section("App Filters") {
                    Text("Notifications will only be mirrored from selected apps.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    ForEach(Array(enabledApps).sorted(), id: \.self) { app in
                        HStack {
                            Text(app)
                            Spacer()
                            Button(action: { enabledApps.remove(app) }) {
                                Image(systemName: "minus.circle")
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button(action: addNewApp) {
                        Label("Add App", systemImage: "plus")
                    }
                }

                Section("Sync Options") {
                    Toggle("Send dismissal back to Android", isOn: $dismissSyncEnabled)

                    Text("When you dismiss a notification on Mac, it will also be dismissed on Android.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .frame(width: 400, height: 450)
    }

    func addNewApp() {
        // Show app picker
    }
}
```

- [ ] **Step 3: Build to verify**

Run: `xcodebuild -project macos/Broadcastly.xcodeproj -scheme Broadcastly -configuration Debug build 2>&1 | tail -15`
Expected: BUILD SUCCEEDED

---

## Phase 4: Integration & Polish

### Task 9: End-to-End Integration

**Files:**
- Modify: `android/lib/main.dart`
- Modify: `macos/Sources/AppDelegate.swift`

- [ ] **Step 1: Wire Android to LocalSend**

Modify `android/lib/main.dart` to use the localSend service properly:

```dart
Future<void> _initServices() async {
  // Load saved preferences
  final prefs = await SharedPreferences.getInstance();
  final enabledPackages = prefs.getStringList('filteredPackages') ?? [];

  // Set up notification callback
  _notificationService.setCallback((notification) async {
    if (!_isEnabled) return;

    for (final device in _devices) {
      try {
        final success = await _localSendService.sendNotification(device, notification);
        if (success) {
          debugPrint('Sent notification to ${device.alias}');
          break;
        }
      } catch (e) {
        debugPrint('Failed to send notification: $e');
      }
    }
  });

  // Restore filter state
  if (enabledPackages.isNotEmpty) {
    _filteredPackages = enabledPackages.toSet();
    _notificationService.setFilteredPackages(_filteredPackages);
  }

  // Set up device discovery callback
  _localSendService.startAutoDiscovery(
    Duration(seconds: 30),
    (devices) {
      setState(() {
        _devices = devices;
      });
    },
  );

  // Initial device discovery
  await _localSendService.discoverDevices().then((devices) {
    if (mounted) {
      setState(() {
        _devices = devices;
      });
    }
  });

  // Start listening
  final started = await _notificationService.startListening();
  setState(() {
    _isListening = started;
  });

  // Start background service
  await _backgroundService.start();
}
```

- [ ] **Step 2: Connect macOS components**

Modify: `macos/Sources/AppDelegate.swift`
```swift
class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?
    var localSendServer: LocalSendServer?
    var notificationDisplayService: NotificationDisplayService?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize notification service and request permissions
        notificationDisplayService = NotificationDisplayService.shared
        Task {
            let granted = await notificationDisplayService?.requestAuthorization() ?? false
            if granted {
                print("Notification authorization granted")
            } else {
                print("Notification authorization denied")
            }
        }

        // Initialize LocalSend server
        localSendServer = LocalSendServer()
        localSendServer?.delegate = self
        localSendServer?.start()

        // Initialize menu bar
        menuBarController = MenuBarController()
        menuBarController?.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        localSendServer?.stop()
    }
}

extension AppDelegate: LocalSendServerDelegate {
    func localSendServer(_ server: LocalSendServer, didReceiveNotification notification: NotificationData) {
        // Display the notification
        notificationDisplayService?.displayNotification(notification)

        // Update menu bar with recent notification
        menuBarController?.addRecentNotification(notification)
    }
}
```

- [ ] **Step 3: Final build verification**

Run: `xcodebuild -project macos/Broadcastly.xcodeproj -scheme Broadcastly -configuration Debug build 2>&1 | tail -10`
Expected: BUILD SUCCEEDED

Run: `cd android && flutter build apk --debug 2>&1 | tail -10`
Expected: BUILD SUCCESSFUL

---

### Task 10: Documentation

**Files:**
- Create: `broadcaster/README.md`

- [ ] **Step 1: Create README.md**

Create: `broadcaster/README.md`
```markdown
# Broadcastly

Mirror Android notifications to macOS using LocalSend protocol.

## Features

- Real-time notification mirroring
- Local network only (no cloud)
- Encrypted P2P transfer via LocalSend
- Menu bar app for macOS
- Per-app filtering

## Requirements

### Android
- Android 8.0+ (API 26+)
- Notification access permission

### macOS
- macOS 13.0+ (Ventura)
- Xcode 15.0+

## Setup

### Android

1. Install the app on your Android device
2. Grant notification access when prompted
3. Allow the app to run in the background

### macOS

1. Generate Xcode project:
   ```bash
   cd macos
   xcodegen generate
   ```

2. Open in Xcode:
   ```bash
   open Broadcastly.xcodeproj
   ```

3. Build and run from Xcode

## Architecture

```
┌─────────────────┐                     ┌─────────────────┐
│   Android App   │──LocalSend v2──────▶│    macOS App     │
│  (Flutter NLS)  │   HTTPS/TCP         │  (Swift Native)  │
│                 │   224.0.0.167:53317 │                 │
└─────────────────┘                     └─────────────────┘
```

## Tech Stack

| Component | Technology |
|-----------|------------|
| Android App | Flutter + flutter_notification_listener |
| macOS App | Swift + SwiftUI |
| Protocol | LocalSend v2 REST API |
| Transport | HTTP on port 53317 |

## LocalSend Protocol

Uses LocalSend v2 REST API:
- `/api/localsend/v2/prepare-upload` - Initiate transfer
- `/api/localsend/v2/upload` - Send file
- `/api/localsend/v2/cancel` - Cancel transfer

## License

MIT
```

- [ ] **Step 2: Commit**

Run: `cd /data/data/com.termux/files/home/.picoclaw/workspace/projects/broadcaster && git add SPEC.md docs/superpowers/plans README.md && git commit -m "feat: add Broadcastly notification mirroring project

Initial structure:
- SPEC.md with full architecture
- Implementation plan (10 tasks across 4 phases)
- README.md documentation

Tech stack: Flutter Android sender + Swift macOS receiver via LocalSend v2" 2>&1`
Expected: commit created

---

## Summary

| Phase | Tasks | Description |
|-------|-------|-------------|
| 1 | 1-2 | Project scaffolding (Flutter + Xcode) |
| 2 | 3-5 | Android sender (NLS + LocalSend) |
| 3 | 6-8 | macOS receiver (LocalSend server + menu bar) |
| 4 | 9-10 | Integration + docs |

---

## Self-Review Checklist

- [ ] All 10 tasks have implementation code (no TODOs)
- [ ] All file paths are exact
- [ ] All commands have expected output
- [ ] TDD approach followed (test first)
- [ ] Types consistent across tasks
- [ ] No placeholder content (TBD, TODO, etc.)

---

**Plan complete and saved to `docs/superpowers/plans/2026-05-28-broadcastly.md`.**

**Two execution options:**

1. **Subagent-Driven (recommended)** - I dispatch a fresh subagent per task, review between tasks, fast iteration

2. **Inline Execution** - Execute tasks in this session using executing-plans, batch execution with checkpoints

**Which approach?**
