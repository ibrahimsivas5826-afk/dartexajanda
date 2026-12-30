import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/tr.dart';
import '../logic/place_logic.dart';
import 'device_service.dart';
import 'shopping_store.dart';

/// Yerler ve yere bağlı görevler. Yalnızca cihazda saklanır.
/// Giriş/çıkışı telefon tarafı (PlaceReminders.kt) algılar.
class PlaceStore extends ChangeNotifier {
  PlaceStore._();
  static final PlaceStore instance = PlaceStore._();

  static const String _kPlaces = 'places';
  static const String _kTasks = 'place_tasks';

  List<Place> places = [];
  List<PlaceTask> tasks = [];

  /// Son kurulumun sonucu: ok, no_permission, location_off, failed.
  String result = 'ok';
  int _lastId = 0;
  bool _listening = false;
  Timer? _shoppingTimer;

  /// Bildirim kimliği olarak da kullanılır; 32 bit'e sığar.
  int _newId() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _lastId = now > _lastId ? now : _lastId + 1;
    return _lastId;
  }

  static List<Map<String, dynamic>> _decode(String? s) {
    try {
      return [
        for (final e in jsonDecode(s ?? '[]') as List)
          if (e is Map && e['id'] is int) Map<String, dynamic>.from(e),
      ];
    } catch (e) {
      debugPrint('Yerler okunamadı: $e');
      return [];
    }
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    places = _decode(prefs.getString(_kPlaces))
        .where((p) => p['lat'] is num && p['lng'] is num)
        .toList();
    tasks = _decode(prefs.getString(_kTasks));
    for (final e in [...places, ...tasks]) {
      if ((e['id'] as int) > _lastId) _lastId = e['id'] as int;
    }
    if (!_listening) {
      _listening = true;
      ShoppingStore.instance.addListener(_shoppingChanged);
    }
    await _takeEvents();
    notifyListeners();
  }

  /// Uygulama kapalıyken çalan ve bildirimden tamamlanan görevleri işler.
  Future<bool> _takeEvents() async {
    final raw = await DeviceService.placeEvents();
    if (raw == null) return false;
    var changed = false;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final fired = data['fired'] as Map? ?? const {};
      final done = (data['done'] as List? ?? const []).toSet();
      for (final t in tasks) {
        final at = fired['${t['id']}'];
        if (at is int) {
          t['fired'] = at;
          changed = true;
        }
        if (done.contains(t['id']) && isOnce(t)) {
          t['done'] = true;
          changed = true;
        }
      }
    } catch (e) {
      debugPrint('Yer olayları okunamadı: $e');
    }
    if (changed) await _write();
    return changed;
  }

  Future<void> refresh() async {
    if (await _takeEvents()) notifyListeners();
  }

  Future<void> _write() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPlaces, jsonEncode(places));
    await prefs.setString(_kTasks, jsonEncode(tasks));
  }

  Future<void> _commit() async {
    await _takeEvents();
    await _write();
    notifyListeners();
    await sync();
  }

  // ==================== TELEFONA TANITMA ====================

  /// [force]: alanlar değişmemiş olsa da yeniden kurar (açılışta, izin verilince).
  Future<String> sync({bool force = false}) async {
    result = await DeviceService.placeSync(jsonEncode(config()), force: force) ?? 'ok';
    notifyListeners();
    return result;
  }

  Map<String, dynamic> config() => buildPlaceConfig(
        places,
        tasks,
        body: _body,
        // Bağlı listede alınacak bir şey kalmadıysa boşuna çalmasın.
        skip: (t) {
          final list = _listOf(t);
          return list != null && ShoppingStore.instance.remaining(list) == 0;
        },
        texts: {'done': tr('act_done'), 'snooze': tr('act_snooze10')},
      );

  Map<String, dynamic>? _listOf(PlaceTask t) {
    if (t['list'] == null) return null;
    for (final l in ShoppingStore.instance.lists) {
      if (l['id'] == t['list']) return l;
    }
    return null;
  }

  String _body(Place p, PlaceTask t) {
    final note = (t['note'] ?? '').toString().trim();
    final list = _listOf(t);
    final items = list == null
        ? const <String>[]
        : ShoppingStore.instance
            .itemsOf(list)
            .where((i) => i['done'] != true)
            .map((i) => '${i['qty'] ?? ''} ${i['name']}'.trim())
            .toList();
    return [
      tr(whenOf(t) == 'enter' ? 'pl_n_enter' : 'pl_n_exit', {'p': p['name'] ?? ''}),
      if (note.isNotEmpty) note,
      if (items.isNotEmpty)
        items.length > 15 ? '${items.take(15).join(', ')}...' : items.join(', '),
    ].join('\n');
  }

  void _shoppingChanged() {
    if (!tasks.any((t) => t['list'] != null)) return;
    _shoppingTimer?.cancel();
    _shoppingTimer = Timer(const Duration(milliseconds: 700), sync);
  }

  // ==================== ALANLAR ====================

  Place? place(Object? id) {
    for (final p in places) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  List<PlaceTask> tasksOf(Object? placeId) {
    final list = tasks.where((t) => t['place'] == placeId).toList();
    list.sort((a, b) => (isWaiting(a) ? 0 : 1).compareTo(isWaiting(b) ? 0 : 1));
    return list;
  }

  Future<int> savePlace(Place p) async {
    final copy = Map<String, dynamic>.of(p);
    copy['id'] ??= _newId();
    copy['on'] ??= true;
    final i = places.indexWhere((x) => x['id'] == copy['id']);
    if (i < 0) {
      places.add(copy);
    } else {
      places[i] = copy;
    }
    await _commit();
    return copy['id'] as int;
  }

  Future<void> setOn(int id, bool on) async {
    place(id)?['on'] = on;
    await _commit();
  }

  /// Alanı ve görevlerini siler; dönen işlev geri alır.
  Future<Future<void> Function()> deletePlace(int id) async {
    final index = places.indexWhere((p) => p['id'] == id);
    if (index < 0) return () async {};
    final gone = places.removeAt(index);
    final goneTasks = tasks.where((t) => t['place'] == id).toList();
    tasks.removeWhere((t) => t['place'] == id);
    for (final t in goneTasks) {
      await DeviceService.placeCancel(t['id'] as int);
    }
    await _commit();
    return () async {
      places.insert(index.clamp(0, places.length), gone);
      tasks.addAll(goneTasks);
      await _commit();
    };
  }

  // ==================== GÖREVLER ====================

  Future<void> saveTask(PlaceTask t) async {
    final copy = Map<String, dynamic>.of(t)
      ..remove('done')
      ..remove('fired');
    copy['id'] ??= _newId();
    final i = tasks.indexWhere((x) => x['id'] == copy['id']);
    if (i < 0) {
      tasks.add(copy);
    } else {
      await DeviceService.placeCancel(copy['id'] as int);
      tasks[i] = copy;
    }
    await _commit();
  }

  /// İşaret kaldırılınca görev yeniden kurulur.
  Future<void> setDone(int id, bool done) async {
    for (final t in tasks.where((t) => t['id'] == id)) {
      t['done'] = done;
      if (!done) t.remove('fired');
    }
    if (done) await DeviceService.placeCancel(id);
    await _commit();
  }

  Future<Future<void> Function()> deleteTask(int id) async {
    final index = tasks.indexWhere((t) => t['id'] == id);
    if (index < 0) return () async {};
    final gone = tasks.removeAt(index);
    await DeviceService.placeCancel(id);
    await _commit();
    return () async {
      tasks.insert(index.clamp(0, tasks.length), gone);
      await _commit();
    };
  }
}
