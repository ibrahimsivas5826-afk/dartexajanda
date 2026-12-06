import 'package:device_calendar/device_calendar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

class CalendarService {
  static final DeviceCalendarPlugin _deviceCalendar = DeviceCalendarPlugin();

  static Future<String?> addEventToCalendar({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final status = await Permission.calendar.request();
    if (!status.isGranted) {
      debugPrint('Takvim izni verilmedi');
      return null;
    }

    final calendarsResult = await _deviceCalendar.retrieveCalendars();
    final calendars = calendarsResult.data;
    if (calendars == null || calendars.isEmpty) {
      debugPrint('Takvim bulunamadı');
      return null;
    }

    final defaultCalendar = calendars.firstWhere(
      (cal) => cal.isDefault == true,
      orElse: () => calendars.first,
    );

    final event = Event(
      defaultCalendar.id!,
      title: title,
      description: description,
      start: TZDateTime.from(startDate, local),
      end: TZDateTime.from(endDate, local),
    );

    final result = await _deviceCalendar.createOrUpdateEvent(event);
    if (result?.isSuccess == true) {
      debugPrint('Etkinlik eklendi, ID: ${result?.data}');
      return result?.data;
    } else {
      debugPrint('Etkinlik eklenemedi');
      return null;
    }
  }

  static Future<bool> deleteEvent(String calendarId, String eventId) async {
    final status = await Permission.calendar.request();
    if (!status.isGranted) return false;

    // deleteEvent List<Event>? döner; çağrıyı yapıp sonucu görmezden geleceğiz
    await _deviceCalendar.deleteEvent(calendarId, eventId);
    // Silme işlemi herhangi bir istisna fırlatmazsa başarılı sayalım
    return true;
  }

  static Future<String?> getDefaultCalendarId() async {
    final calendarsResult = await _deviceCalendar.retrieveCalendars();
    final calendars = calendarsResult.data;
    if (calendars == null || calendars.isEmpty) return null;

    final defaultCalendar = calendars.firstWhere(
      (cal) => cal.isDefault == true,
      orElse: () => calendars.first,
    );
    return defaultCalendar.id;
  }
}