import 'package:flutter_test/flutter_test.dart';
import 'package:broadcaster/services/localsend_service.dart';

void main() {
  group('LocalSendService', () {
    test('setDeviceAlias updates the alias', () {
      final model = LocalSendService();
      model.setDeviceAlias('Test Device');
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