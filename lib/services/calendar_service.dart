import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../logic/reminder_logic.dart' as logic;

/// Telefonun kendi takvimiyle isteğe bağlı eşitleme (Ayarlar > Bildirim ayarları).
class CalendarService {
  static final DeviceCalendarPlugin _plugin = DeviceCalendarPlugin();
  static const String prefKey = 'sync_system_calendar';

  static Future<bool> isEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(prefKey) ?? false;

  /// Ayar 1.1.0 ile geldi: eskiden takvime yazmış kullanıcılarda açık başlar.
  static Future<void> migrate(logic.ReminderMap events) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(prefKey)) return;
    final used = events.values.any((l) => l.any((e) => e['calendarEventId'] != null));
    await prefs.setBool(prefKey, used);
  }

  static Future<bool> requestPermission() async {
    try {
      final r = await _plugin.requestPermissions();
      return r.isSuccess && r.data == true;
    } catch (e) {
      debugPrint('Takvim izni: $e');
      return false;
    }
  }

  static Future<bool> _hasPermission() async {
    final r = await _plugin.hasPermissions();
    return r.isSuccess && r.data == true;
  }

  static Future<String?> _defaultCalendarId() async {
    final list = (await _plugin.retrieveCalendars()).data;
    if (list == null) return null;
    final writable = list.where((c) => c.isReadOnly != true).toList();
    if (writable.isEmpty) return null;
    return writable
        .firstWhere((c) => c.isDefault == true, orElse: () => writable.first)
        .id;
  }

  static RecurrenceRule? _rule(String repeat, DateTime start) {
    switch (repeat) {
      case 'daily':
        return RecurrenceRule(RecurrenceFrequency.Daily);
      case 'weekdays':
        return RecurrenceRule(RecurrenceFrequency.Weekly,
            daysOfWeek: DayOfWeek.values.sublist(0, 5));
      case 'weekly':
        return RecurrenceRule(RecurrenceFrequency.Weekly,
            daysOfWeek: [DayOfWeek.values[start.weekday - 1]]);
      case 'monthly':
        return RecurrenceRule(RecurrenceFrequency.Monthly, dayOfMonth: start.day);
      case 'yearly':
        return RecurrenceRule(RecurrenceFrequency.Yearly,
            dayOfMonth: start.day, monthOfYear: MonthOfYear.values[start.month - 1]);
      default:
        return null;
    }
  }

  /// Takvime yazar; kayda eklenecek alanları döndürür (kapalıysa boş).
  static Future<Map<String, dynamic>> addFor(String key, logic.Reminder r) async {
    if (!await isEnabled()) return const {};
    try {
      if (!await _hasPermission() && !await requestPermission()) {
        return const {};
      }
      final calendarId = await _defaultCalendarId();
      if (calendarId == null) return const {};
      final day = logic.parseDayKey(key);
      final (h, m) = logic.timeOf(r);
      final start = DateTime(day.year, day.month, day.day, h, m);
      final result = await _plugin.createOrUpdateEvent(Event(
        calendarId,
        title: r['title'] as String?,
        description: (r['note'] ?? AppConfig.appName).toString(),
        start: TZDateTime.from(start, local),
        end: TZDateTime.from(start.add(const Duration(hours: 1)), local),
        recurrenceRule: _rule(logic.repeatOf(r), start),
        // Telefonun takvimi ayrıca çalmasın; bildirimi biz veriyoruz.
        reminders: [],
      ));
      final id = result?.data;
      if (result?.isSuccess != true || id == null) return const {};
      return {'calendarEventId': id, 'calendarId': calendarId};
    } catch (e) {
      debugPrint('Takvime eklenemedi: $e');
      return const {};
    }
  }

  static Future<void> removeFor(logic.Reminder r) async {
    final eventId = r['calendarEventId'];
    if (eventId is! String) return;
    try {
      if (!await _hasPermission()) return;
      final calendarId = r['calendarId'] as String? ?? await _defaultCalendarId();
      if (calendarId != null) await _plugin.deleteEvent(calendarId, eventId);
    } catch (e) {
      debugPrint('Takvimden silinemedi: $e');
    }
  }
}
