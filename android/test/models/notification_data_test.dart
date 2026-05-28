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