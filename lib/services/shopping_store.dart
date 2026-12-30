import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/tr.dart';
import '../logic/shopping_logic.dart';

typedef ShoppingItem = Map<String, dynamic>;

/// Alınacaklar listeleri. Yalnızca cihazda saklanır; yedeğe dahildir.
class ShoppingStore extends ChangeNotifier {
  ShoppingStore._();
  static final ShoppingStore instance = ShoppingStore._();
  static const String _key = 'shopping_lists';

  List<Map<String, dynamic>> lists = [];
  int activeId = 0;
  Map<String, int> _history = {};
  int _lastId = 0;

  int _newId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastId = now > _lastId ? now : _lastId + 1;
    return _lastId;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    lists = [];
    _history = {};
    try {
      final data = jsonDecode(prefs.getString(_key) ?? '{}') as Map<String, dynamic>;
      for (final l in data['lists'] as List? ?? const []) {
        final m = Map<String, dynamic>.from(l as Map);
        m['items'] = [
          for (final i in m['items'] as List? ?? const []) Map<String, dynamic>.from(i as Map)
        ];
        lists.add(m);
      }
      activeId = data['active'] as int? ?? 0;
      _history = (data['history'] as Map? ?? const {})
          .map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    } catch (e) {
      debugPrint('Alınacaklar okunamadı: $e');
    }
    if (lists.isEmpty) {
      lists.add({'id': _newId(), 'name': tr('shop_default'), 'items': <ShoppingItem>[]});
    }
    if (!lists.any((l) => l['id'] == activeId)) activeId = lists.first['id'] as int;
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode({'lists': lists, 'active': activeId, 'history': _history}));
  }

  Map<String, dynamic> get active =>
      lists.firstWhere((l) => l['id'] == activeId, orElse: () => lists.first);
  List<ShoppingItem> itemsOf(Map<String, dynamic> list) =>
      (list['items'] as List).cast<ShoppingItem>();
  List<ShoppingItem> get items => itemsOf(active);
  int remaining(Map<String, dynamic> list) =>
      itemsOf(list).where((i) => i['done'] != true).length;

  Future<void> select(int id) {
    activeId = id;
    return _save();
  }

  /// Aynı ürün listede varsa ikinci kez eklenmez; alınmışsa yeniden alınacak yapılır.
  Future<void> addText(String text) async {
    final parsed = parseShoppingInput(text);
    if (parsed.isEmpty) return;
    for (final (name, qty) in parsed) {
      final n = normalizeName(name);
      final same = items.where((i) => normalizeName(i['name'].toString()) == n);
      if (same.isNotEmpty) {
        same.first['done'] = false;
        if (qty.isNotEmpty) same.first['qty'] = qty;
      } else {
        items.add({'id': _newId(), 'name': name, 'qty': qty, 'done': false});
      }
      _history[name] = (_history[name] ?? 0) + 1;
    }
    if (_history.length > 200) {
      final keep = _history.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      _history = Map.fromEntries(keep.take(150));
    }
    await _save();
  }

  /// En az iki kez eklenmiş ve şu an listede olmayan ürünler.
  List<String> suggestions() {
    final current = items
        .where((i) => i['done'] != true)
        .map((i) => normalizeName(i['name'].toString()))
        .toSet();
    final list = _history.entries
        .where((e) => e.value >= 2 && !current.contains(normalizeName(e.key)))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list.take(10).map((e) => e.key).toList();
  }

  Future<void> toggle(ShoppingItem item) {
    item['done'] = item['done'] != true;
    return _save();
  }

  Future<void> edit(ShoppingItem item, String name, String qty) {
    item['name'] = name;
    item['qty'] = qty;
    return _save();
  }

  Future<void> remove(ShoppingItem item) {
    items.removeWhere((i) => i['id'] == item['id']);
    return _save();
  }

  Future<void> restore(int listId, int index, ShoppingItem item) {
    for (final l in lists.where((l) => l['id'] == listId)) {
      final target = itemsOf(l);
      target.insert(index.clamp(0, target.length), item);
    }
    return _save();
  }

  Future<void> clearBought() {
    items.removeWhere((i) => i['done'] == true);
    return _save();
  }

  Future<void> uncheckAll() {
    for (final i in items) {
      i['done'] = false;
    }
    return _save();
  }

  Future<void> addList(String name) {
    final id = _newId();
    lists.add({'id': id, 'name': name, 'items': <ShoppingItem>[]});
    activeId = id;
    return _save();
  }

  Future<void> renameActive(String name) {
    active['name'] = name;
    return _save();
  }

  Future<void> deleteActive() {
    if (lists.length < 2) return Future<void>.value();
    lists.removeWhere((l) => l['id'] == activeId);
    activeId = lists.first['id'] as int;
    return _save();
  }
}
