import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/notification_capture_service.dart';
import 'services/localsend_service.dart';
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
    _notificationService.setCallback((notification) {
      _onNotification(notification);
    });

    _localSendService.startAutoDiscovery(
      Duration(seconds: 30),
      (devices) {
        if (mounted) setState(() { _devices = devices; });
      },
    );

    final started = await _notificationService.startListening();
    if (mounted) setState(() { _isListening = started; });
  }

  Future<void> _onNotification(NotificationData notification) async {
    if (!_isEnabled || _devices.isEmpty) return;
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
          if (mounted) setState(() => _devices = devices);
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
