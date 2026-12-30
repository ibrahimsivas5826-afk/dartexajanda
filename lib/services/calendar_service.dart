import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import '../logic/reminder_logic.dart' as logic;

/// 1.1.1: Telefon takvimi artık KULLANILMAZ; alarm ve bildirimi uygulama kendisi verir.
/// Bu sınıf yalnızca eski sürümlerin takvime yazdığı kayıtları temizler
/// (kalırlarsa telefonun takvimi de ayrıca çalar). Yeni izin istemez.
class CalendarService {
  static final DeviceCalendarPlugin _plugin = DeviceCalendarPlugin();

  /// Kaydı siler. true: takvimde artık yok. false: izin yok ya da hata; sonra yine denenir.
  static Future<bool> removeFor(logic.Reminder r) async {
    final eventId = r['calendarEventId'];
    if (eventId is! String) return true;
    try {
      final allowed = await _plugin.hasPermissions();
      if (!allowed.isSuccess || allowed.data != true) return false;
      final calendars = (await _plugin.retrieveCalendars()).data;
      if (calendars == null) return false;
      for (final c in calendars.where((c) => c.isReadOnly != true)) {
        final found =
            await _plugin.retrieveEvents(c.id, RetrieveEventsParams(eventIds: [eventId]));
        for (final e in found.data ?? const <Event>[]) {
          // Numara başka bir etkinliğe aitse dokunma: başlık da aynı olmalı.
          if (e.eventId == eventId && e.title == r['title']) {
            final done = await _plugin.deleteEvent(c.id, eventId);
            if (!done.isSuccess) return false;
          }
        }
      }
      return true;
    } catch (e) {
      debugPrint('Takvim temizliği: $e');
      return false;
    }
  }
}
