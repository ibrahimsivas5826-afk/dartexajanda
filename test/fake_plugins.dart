import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bildirim eklentisinin taklidi: kurulan bildirimleri kaydeder.
class FakePlugins {
  final Map<int, Map<dynamic, dynamic>> scheduled = {};

  void install() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'), (call) async {
      switch (call.method) {
        case 'areNotificationsEnabled':
        case 'canScheduleExactNotifications':
          return true;
        case 'pendingNotificationRequests':
          return [
            for (final id in scheduled.keys)
              {'id': id, 'title': '', 'body': '', 'payload': ''},
          ];
        case 'zonedSchedule':
          final a = call.arguments as Map;
          scheduled[a['id'] as int] = a;
        case 'cancel':
          scheduled.remove((call.arguments as Map)['id'] as int);
      }
      return null;
    });
    m.setMockMethodCallHandler(const MethodChannel('com.simsek.datex/device'), (call) async {
      switch (call.method) {
        case 'isSamsung':
          return true;
        case 'batteryUnrestricted':
        case 'backgroundRestricted':
          return false;
        case 'timeZone':
          return 'Europe/Istanbul';
      }
      return null;
    });
  }
}
