import 'dart:convert';

class NotificationData {
  final String type = 'notification';
  final int version = 1;
  final int timestamp;
  final String id;
  final Source source;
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
      source: Source(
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

class Source {
  final String appName;
  final String package;
  final String? iconBase64;

  Source({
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