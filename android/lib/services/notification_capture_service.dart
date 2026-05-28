import 'dart:async';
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

    final hasAccess = await NotificationsListenerService.hasPermission;
    if (!hasAccess!) {
      await NotificationsListenerService.requestPermission;
      return false;
    }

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
    if (event.package == 'com.broadcastly') return;
    if (_filteredPackages.isNotEmpty && !_filteredPackages.contains(event.package)) return;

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