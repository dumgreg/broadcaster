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
      _multicastSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
        reusePort: true,
      );

      final multicastGroup = InternetAddress(multicastAddress);
      _multicastSocket!.joinMulticast(multicastGroup);

      final announcement = {
        'alias': _deviceAlias,
        'version': '2.0',
        'deviceModel': 'Android',
        'deviceType': 'mobile',
        'port': httpPort,
        'protocol': 'http',
        'download': false,
        'announce': true,
      };

      final data = jsonEncode(announcement).codeUnits;
      _multicastSocket!.send(data, multicastGroup, multicastPort);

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

      if (response.statusCode != 200) return false;

      final responseBody = jsonDecode(response.body);
      final sessionId = responseBody['sessionId'] as String?;
      final files = responseBody['files'] as Map<String, dynamic>?;

      if (sessionId == null || files == null) return false;

      final fileToken = files[notification.id] as String?;
      if (fileToken == null) return false;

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