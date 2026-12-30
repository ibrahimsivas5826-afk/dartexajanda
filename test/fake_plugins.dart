import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bildirim eklentisinin taklidi: kurulan bildirimleri kaydeder.
class FakePlugins {
  final Map<int, Map<dynamic, dynamic>> scheduled = {};

  /// Telefon takvimi: numara -> başlık
  final Map<String, String> calendar = {};
  bool calendarAllowed = true;

  /// Telefona verilen son alan kaydı ve telefondan gelecek olaylar.
  String? placeConfig;
  String? placeEvents;
  (double, double)? location = (41.0151, 28.9795);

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
    m.setMockMethodCallHandler(
        const MethodChannel('plugins.builttoroam.com/device_calendar'), (call) async {
      switch (call.method) {
        case 'hasPermissions':
          return calendarAllowed;
        case 'retrieveCalendars':
          return jsonEncode([
            {'id': '1', 'name': 'Takvim', 'isReadOnly': false, 'isDefault': true},
          ]);
        case 'retrieveEvents':
          final ids = (call.arguments as Map)['eventIds'] as List;
          return jsonEncode([
            for (final id in ids)
              if (calendar[id] != null)
                {
                  'calendarId': '1',
                  'eventId': id,
                  'eventTitle': calendar[id],
                  'eventStartDate': 1798700000000,
                  'eventEndDate': 1798703600000,
                  'eventStartTimeZone': 'Europe/Istanbul',
                  'eventEndTimeZone': 'Europe/Istanbul',
                  'eventAllDay': false,
                  'availability': 'BUSY',
                },
          ]);
        case 'deleteEvent':
          calendar.remove((call.arguments as Map)['eventId']);
          return true;
      }
      fail('Takvime yazılmamalı: ${call.method}');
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
        case 'placeSync':
          placeConfig = (call.arguments as Map)['config'] as String;
          return 'ok';
        case 'placeEvents':
          final e = placeEvents;
          placeEvents = null;
          return e;
        case 'placeStatus':
          return {'fine': true, 'background': true, 'service': true};
        case 'currentLocation':
          return location == null ? null : [location!.$1, location!.$2];
        case 'placeOpened':
          return false;
      }
      return null;
    });
  }
}
