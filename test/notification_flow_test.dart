import 'dart:convert';

import 'package:datex/l10n/tr.dart';
import 'package:datex/logic/reminder_logic.dart';
import 'package:datex/services/notification_service.dart';
import 'package:datex/services/reminder_store.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_plugins.dart';

NotificationResponse press(int id, String action) => NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotificationAction,
      actionId: action,
      payload: jsonEncode({'id': id}),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakePlugins fake;
  final store = ReminderStore.instance;
  final tomorrow = dayKey(addDays(DateTime.now(), 1));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fake = FakePlugins()..install();
    appLang = 'tr';
    await NotificationService().initTimeZone(await SharedPreferences.getInstance());
    await store.load();
  });

  test('kaydet, ertele, tamamla, sil', () async {
    await store.save(tomorrow, {'id': 1766000001, 'title': 'İlaç', 'time': '15:00', 'before': 60, 'note': 'tok karnına'});
    expect(fake.scheduled.length, 2);
    final main = fake.scheduled[notificationId(1766000001, 0)]!;
    expect(main['title'], 'İlaç');
    expect(main['body'], contains('tok karnına'));
    expect(main['timeZoneName'], 'Europe/Istanbul');
    final actions = (main['platformSpecifics'] as Map)['actions'] as List;
    expect(actions.length, 3);

    await NotificationService().handleAction(press(1766000001, 'snooze10'));
    expect(fake.scheduled.containsKey(notificationId(1766000001, snoozeSlot)), isTrue);

    await NotificationService().handleAction(press(1766000001, 'done'));
    expect(fake.scheduled, isEmpty);
    expect(store.find(1766000001)!.$2['done'], true);

    await store.setDone(1766000001, tomorrow, false);
    expect(fake.scheduled.length, 2);

    await store.delete(1766000001);
    expect(fake.scheduled, isEmpty);
    expect(store.events, isEmpty);
  });

  test('tarih degisince eski gun kalmaz', () async {
    await store.save(tomorrow, {'id': 7, 'title': 'a', 'time': '15:00'});
    final later = dayKey(addDays(DateTime.now(), 9));
    await store.save(later, {'id': 7, 'title': 'a', 'time': '16:00'});
    expect(store.events.keys, [later]);
    expect(fake.scheduled.length, 1);
  });

  test('eski surumun kurulu bildirimi temizlenip yenisi kurulur', () async {
    fake.scheduled[1766000002] = {};
    SharedPreferences.setMockInitialValues({
      'calendar_events': jsonEncode({
        tomorrow: [{'id': 1766000002, 'title': 'eski', 'time': '10:00'}],
      }),
    });
    await store.load();
    await NotificationService().syncAll(store.events);
    expect(fake.scheduled.keys, [notificationId(1766000002, 0)]);
  });

  test('gunluk tekrar telefonun tekrariyla kurulur, bozuk kayit cokertmez', () async {
    await store.save(dayKey(DateTime.now()), {'id': 9, 'title': 'su iç', 'time': '10:00', 'repeat': 'daily'});
    expect(fake.scheduled.values.single['matchDateTimeComponents'], DateTimeComponents.time.index);
    SharedPreferences.setMockInitialValues({'calendar_events': 'bozuk'});
    await store.load();
    expect(store.events, isEmpty);
  });

  test('eski takvim kayitlari silinir, baskasinin etkinligine dokunulmaz', () async {
    fake.calendar.addAll({'51': 'eski', '52': 'Annemin randevusu'});
    SharedPreferences.setMockInitialValues({
      'calendar_events': jsonEncode({
        tomorrow: [
          {'id': 1, 'title': 'eski', 'time': '10:00', 'calendarEventId': '51'},
          {'id': 2, 'title': 'başka', 'time': '11:00', 'calendarEventId': '52'},
        ],
      }),
    });
    await store.load();
    fake.calendarAllowed = false;
    await store.cleanPhoneCalendar();
    expect(fake.calendar.length, 2); // izin yoksa bağlantı durur
    expect(store.find(1)!.$2['calendarEventId'], '51');

    fake.calendarAllowed = true;
    await store.cleanPhoneCalendar();
    expect(fake.calendar.keys, ['52']);
    expect(store.find(1)!.$2.containsKey('calendarEventId'), isFalse);
    expect(fake.scheduled.length, 2); // kendi bildirimlerimiz kurulu
  });

  test('alarm secilince alarm kanali ve susmayan ses kullanilir', () async {
    await store.save(tomorrow, {'id': 3, 'title': 'kalk', 'time': '07:00', 'alarm': true});
    final p = fake.scheduled.values.single['platformSpecifics'] as Map;
    expect(p['channelId'], 'datex_alarm_v1');
    expect(p['additionalFlags'], [4]);
  });
}
