import 'package:datex/logic/reminder_logic.dart';
import 'package:datex/logic/shopping_logic.dart';
import 'package:flutter_test/flutter_test.dart';

Reminder r({String repeat = 'none', String time = '15:00', int before = 0, Map<String, dynamic>? extra}) =>
    {'id': 1766000000, 'title': 'x', 'time': time, 'repeat': repeat, 'before': before, ...?extra};

void main() {
  final now = DateTime(2026, 12, 30, 12, 0); // Çarşamba

  test('eski kayit bicimi (ek alansiz) tek sefer kurulur', () {
    final p = planReminder('2026-12-31', {'id': 5, 'title': 'eski', 'time': '9:05'}, now);
    expect(p.length, 1);
    expect(p.first.when, DateTime(2026, 12, 31, 9, 5));
    expect(p.first.match, isNull);
  });

  test('gecmis tek seferlik kurulmaz', () {
    expect(planReminder('2026-12-29', r(), now), isEmpty);
  });

  test('gunluk telefonun kendi tekrariyla kurulur', () {
    final p = planReminder('2026-12-01', r(repeat: 'daily'), now);
    expect(p.length, 1);
    expect(p.first.match, 'daily');
    expect(p.first.when, DateTime(2026, 12, 30, 15));
  });

  test('ileri tarihte baslayan gunluk erken calmaz', () {
    final p = planReminder('2027-02-01', r(repeat: 'daily'), now);
    expect(p.length, 14);
    expect(p.every((x) => x.match == null), isTrue);
    expect(p.first.when, DateTime(2027, 2, 1, 15));
  });

  test('bugunku tekrar tamamlandiysa bugun calmaz', () {
    final p = planReminder('2026-12-01', r(repeat: 'daily', extra: {'doneDates': ['2026-12-30']}), now);
    expect(p.first.when, DateTime(2026, 12, 31, 15));
    expect(p.every((x) => x.match == null), isTrue);
  });

  test('hafta ici 5 ayri haftalik tekrar, hafta sonu yok', () {
    final p = planReminder('2026-12-01', r(repeat: 'weekdays'), now);
    expect(p.length, 5);
    expect(p.every((x) => x.match == 'weekly' && x.when.weekday <= 5), isTrue);
    expect(p.map((x) => x.when.weekday).toSet().length, 5);
  });

  test('onceden haber verme ayri bildirim uretir', () {
    final p = planReminder('2026-12-31', r(before: 60), now);
    expect(p.length, 2);
    final lead = p.firstWhere((x) => x.kind == PlanKind.lead);
    expect(lead.when, DateTime(2026, 12, 31, 14));
    expect(lead.occurrence, DateTime(2026, 12, 31, 15));
  });

  test('ayin 1i + 1 gun once tek tek kurulur', () {
    final p = planReminder('2026-12-01', r(repeat: 'monthly', before: 1440), now);
    final lead = p.where((x) => x.kind == PlanKind.lead).toList();
    expect(lead.first.when, DateTime(2026, 12, 31, 15));
    expect(lead.every((x) => x.match == null), isTrue);
    expect(p.firstWhere((x) => x.kind == PlanKind.main).match, 'monthly');
  });

  test('ayin 31i olmayan aylar atlanir', () {
    final o = occurrencesAfter(r(repeat: 'monthly'), '2026-12-31', now, count: 3);
    expect(o, [DateTime(2026, 12, 31, 15), DateTime(2027, 1, 31, 15), DateTime(2027, 3, 31, 15)]);
  });

  test('erteleme kurulur, kimlikler benzersiz ve 32 bit', () {
    final e = r(repeat: 'weekdays', before: 10, extra: {
      'snooze': now.add(const Duration(minutes: 10)).millisecondsSinceEpoch,
    });
    final p = planReminder('2026-12-01', e, now);
    expect(p.where((x) => x.kind == PlanKind.snooze).length, 1);
    final ids = p.map((x) => x.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.every((i) => i >= -2147483648 && i < 0), isTrue);
  });

  test('bildirimdeki tamamlandi dogru gune yazilir', () {
    final e = r(repeat: 'daily');
    expect(lastNotifiedKey(e, '2026-12-01', DateTime(2026, 12, 30, 15, 1)), '2026-12-30');
    expect(lastNotifiedKey(e, '2026-12-01', DateTime(2026, 12, 31, 8)), '2026-12-30');
    expect(lastNotifiedKey(r(repeat: 'daily', before: 30), '2026-12-01', DateTime(2026, 12, 30, 14, 35)), '2026-12-30');
  });

  test('gun gorunumu tekrarlari icerir ve siralar', () {
    final ReminderMap ev = {
      '2026-12-01': [r(repeat: 'weekly', time: '18:00')], // Salı
      '2027-01-05': [r(time: '8:30')],
    };
    final l = remindersOn(ev, DateTime(2027, 1, 5));
    expect(l.map((x) => x.$2['time']), ['8:30', '18:00']);
    expect(remindersOn(ev, DateTime(2026, 11, 24)), isEmpty);
  });

  test('alinacaklar metni ayristirma', () {
    expect(parseShoppingInput('2 kg domates, süt; 3 ekmek\n- 1,5 lt ayran'),
        [('domates', '2 kg'), ('süt', ''), ('ekmek', '3'), ('ayran', '1,5 lt')]);
    expect(parseShoppingInput(' , \n'), isEmpty);
    expect(parseShoppingInput('7up'), [('7up', '')]);
  });

  test('paylasim metni alinmislari icermez', () {
    expect(
      shoppingAsText('Market', [
        {'name': 'süt', 'qty': '2', 'done': false},
        {'name': 'ekmek', 'qty': '', 'done': true},
      ]),
      'Market\n- 2 süt',
    );
  });
}
