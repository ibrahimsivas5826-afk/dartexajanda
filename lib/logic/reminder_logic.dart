/// Hatırlatıcıların saf mantığı (Flutter'a bağlı değil, test edilebilir).
///
/// Kayıt biçimi eski sürümlerle uyumludur:
///   calendar_events = { "2026-12-30": [ {id, title, time, ...} ] }
/// 1.1.0 ile eklenen isteğe bağlı alanlar:
///   note, repeat, before (dk), alarm, done, doneDates, snooze (ms), calendarId
library;

typedef Reminder = Map<String, dynamic>;
typedef ReminderMap = Map<String, List<Reminder>>;

const List<String> repeatModes = [
  'none', 'daily', 'weekdays', 'weekly', 'monthly', 'yearly',
];
const List<int> beforeOptions = [0, 5, 10, 30, 60, 1440];

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDayKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// Yaz/kış saati geçişlerinden etkilenmeyen gün ekleme.
DateTime addDays(DateTime d, int n) =>
    DateTime(d.year, d.month, d.day + n, d.hour, d.minute);

(int, int) timeOf(Reminder e) {
  final p = (e['time'] ?? '09:00').toString().split(':');
  final h = int.tryParse(p.first) ?? 9;
  final m = p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0;
  return (h, m);
}

String repeatOf(Reminder e) {
  final r = e['repeat'];
  return r is String && repeatModes.contains(r) ? r : 'none';
}

int beforeOf(Reminder e) => e['before'] is int ? e['before'] as int : 0;

bool _matchesRule(String repeat, DateTime start, DateTime day) {
  switch (repeat) {
    case 'daily':
      return true;
    case 'weekdays':
      return day.weekday <= 5;
    case 'weekly':
      return day.weekday == start.weekday;
    case 'monthly':
      return day.day == start.day;
    case 'yearly':
      return day.day == start.day && day.month == start.month;
    default:
      return day.year == start.year &&
          day.month == start.month &&
          day.day == start.day;
  }
}

/// Hatırlatıcı bu günde var mı?
bool occursOn(Reminder e, String startKey, DateTime day) {
  final start = parseDayKey(startKey);
  final d = DateTime(day.year, day.month, day.day);
  if (d.isBefore(start)) return false;
  return _matchesRule(repeatOf(e), start, d);
}

bool isDoneOn(Reminder e, String key) {
  if (repeatOf(e) == 'none') return e['done'] == true;
  final list = e['doneDates'];
  return list is List && list.contains(key);
}

DateTime _at(DateTime day, Reminder e) {
  final (h, m) = timeOf(e);
  return DateTime(day.year, day.month, day.day, h, m);
}

/// [after] anından SONRA başlayan ilk [count] tekrar.
/// [lead]: "önceden haber ver" süresi; (tekrar - lead) > after aranır.
List<DateTime> occurrencesAfter(
  Reminder e,
  String startKey,
  DateTime after, {
  int count = 1,
  int lead = 0,
  bool ignoreStart = false,
}) {
  final start = parseDayKey(startKey);
  final repeat = repeatOf(e);
  final out = <DateTime>[];
  if (repeat == 'none') {
    final t = _at(start, e);
    if (t.subtract(Duration(minutes: lead)).isAfter(after)) out.add(t);
    return out;
  }
  var day = DateTime(after.year, after.month, after.day);
  if (!ignoreStart && day.isBefore(start)) day = start;
  // 29 Şubat yıllık tekrarı için en fazla ~8 yıl ileri bakılır.
  for (var i = 0; i < 3000 && out.length < count; i++) {
    if (_matchesRule(repeat, start, day)) {
      final t = _at(day, e);
      if (t.subtract(Duration(minutes: lead)).isAfter(after)) out.add(t);
    }
    day = addDays(day, 1);
  }
  return out;
}

/// Bildirimdeki "Tamamlandı" düğmesi hangi güne ait? (en son haber verilen tekrar)
String lastNotifiedKey(Reminder e, String startKey, DateTime now) {
  if (repeatOf(e) == 'none') return startKey;
  final limit = now.add(Duration(minutes: beforeOf(e)));
  var day = DateTime(limit.year, limit.month, limit.day);
  final start = parseDayKey(startKey);
  for (var i = 0; i < 3000 && !day.isBefore(start); i++) {
    if (_matchesRule(repeatOf(e), start, day) && !_at(day, e).isAfter(limit)) {
      return dayKey(day);
    }
    day = addDays(day, -1);
  }
  return startKey;
}

/// O güne ait hatırlatıcılar (başlangıç günü anahtarıyla birlikte), saate göre sıralı.
List<(String, Reminder)> remindersOn(ReminderMap events, DateTime day) {
  final out = <(String, Reminder)>[];
  events.forEach((key, list) {
    for (final e in list) {
      if (occursOn(e, key, day)) out.add((key, e));
    }
  });
  out.sort((a, b) => _at(day, a.$2).compareTo(_at(day, b.$2)));
  return out;
}

// ==================== BİLDİRİM PLANI ====================

enum PlanKind { main, lead, snooze }

class PlannedNotification {
  final int id;
  final DateTime when;

  /// null: tek sefer. Diğerleri: daily, weekly, monthly, yearly (telefon kendisi tekrarlar).
  final String? match;
  final PlanKind kind;
  final String startKey;
  final Reminder event;

  /// Tekrarın kendi zamanı ([when] + önceden haber verme süresi).
  final DateTime occurrence;

  const PlannedNotification({
    required this.id,
    required this.when,
    required this.kind,
    required this.startKey,
    required this.event,
    required this.occurrence,
    this.match,
  });
}

const int slotsPerKind = 14;
const int snoozeSlot = 28;
const int totalSlots = 29;

/// Bir hatırlatıcının [slot] numaralı bildirimi için sabit, negatif kimlik.
int notificationId(int eventId, int slot) =>
    -((eventId * 32 + slot) & 0x7FFFFFFF) - 1;

List<PlannedNotification> planReminder(
    String startKey, Reminder e, DateTime now) {
  final id = e['id'];
  if (id is! int) return const [];
  final plans = <PlannedNotification>[];

  void add(int slot, DateTime occ, int lead, PlanKind kind, [String? match]) {
    plans.add(PlannedNotification(
      id: notificationId(id, slot),
      when: occ.subtract(Duration(minutes: lead)),
      kind: kind,
      startKey: startKey,
      event: e,
      occurrence: occ,
      match: match,
    ));
  }

  final snooze = e['snooze'];
  if (snooze is int) {
    final t = DateTime.fromMillisecondsSinceEpoch(snooze);
    if (t.isAfter(now)) add(snoozeSlot, t, 0, PlanKind.snooze);
  }

  final repeat = repeatOf(e);

  void series(int lead, PlanKind kind) {
    final base = kind == PlanKind.lead ? slotsPerKind : 0;
    final upcoming = occurrencesAfter(e, startKey, now,
        count: repeat == 'none' ? 1 : slotsPerKind, lead: lead);
    if (upcoming.isEmpty) return;
    if (repeat == 'none') {
      if (!isDoneOn(e, startKey)) add(base, upcoming.first, lead, kind);
      return;
    }

    // Telefonun kendi tekrarı yalnızca sıradaki tekrar gerçekten "ilk uyan zaman" ise doğru çalar:
    // ileri tarihte başlayan ya da sıradaki tekrarı şimdiden tamamlanan kayıtlar tek tek kurulur.
    final ignoringStart = occurrencesAfter(e, startKey, now,
        lead: lead, ignoreStart: true);
    final crossesDay = dayKey(upcoming.first.subtract(Duration(minutes: lead))) !=
        dayKey(upcoming.first);
    final canRepeat = ignoringStart.isNotEmpty &&
        ignoringStart.first == upcoming.first &&
        !isDoneOn(e, dayKey(upcoming.first)) &&
        !(crossesDay && (repeat == 'monthly' || repeat == 'yearly'));

    if (canRepeat) {
      if (repeat == 'weekdays') {
        for (var i = 0; i < 5 && i < upcoming.length; i++) {
          add(base + i, upcoming[i], lead, kind, 'weekly');
        }
      } else {
        add(base, upcoming.first, lead, kind, repeat);
      }
      return;
    }
    for (var i = 0; i < upcoming.length; i++) {
      if (isDoneOn(e, dayKey(upcoming[i]))) continue;
      add(base + i, upcoming[i], lead, kind);
    }
  }

  series(0, PlanKind.main);
  final before = beforeOf(e);
  if (before > 0) series(before, PlanKind.lead);
  return plans;
}

/// Tüm bildirimler, en yakından uzağa. Android uygulama başına 500 alarma izin verir;
/// güvenli pay bırakılır, kalanlar uygulama her açıldığında yeniden hesaplanır.
List<PlannedNotification> planAll(ReminderMap events, DateTime now,
    {int limit = 400}) {
  final all = <PlannedNotification>[];
  events.forEach((key, list) {
    for (final e in list) {
      all.addAll(planReminder(key, e, now));
    }
  });
  all.sort((a, b) => a.when.compareTo(b.when));
  return all.length > limit ? all.sublist(0, limit) : all;
}
