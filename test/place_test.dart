import 'dart:convert';

import 'package:datex/l10n/tr.dart';
import 'package:datex/logic/place_logic.dart';
import 'package:datex/services/place_store.dart';
import 'package:datex/services/shopping_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_plugins.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = PlaceStore.instance;
  late FakePlugins fake;

  Map<String, dynamic> sent() => jsonDecode(fake.placeConfig!) as Map<String, dynamic>;
  List<String> titles() => [for (final t in sent()['tasks'] as List) (t as Map)['title'] as String];

  setUp(() async {
    fake = FakePlugins()..install();
    appLang = 'tr';
    SharedPreferences.setMockInitialValues({
      'shopping_lists': jsonEncode({
        'active': 1,
        'lists': [
          {'id': 1, 'name': 'Market', 'items': [
            {'id': 11, 'name': 'Domates', 'qty': '2 kg', 'done': false},
            {'id': 12, 'name': 'Süt', 'qty': '', 'done': true},
          ]},
        ],
      }),
    });
    await ShoppingStore.instance.load();
    await store.load();
  });

  Future<int> home() => store.savePlace({'name': 'Ev', 'icon': 'home', 'lat': 41.0, 'lng': 29.0, 'r': 150.0});

  test('alan genisligi sinirlari ve yakinlastirma', () {
    expect(radiusOf({'r': 20}), 100);
    expect(radiusOf({'r': 5000}), 1000);
    expect(radiusOf({}), 150);
    // 150 m'lik alan 360 px ekranin %60'ini kaplar.
    final z = zoomForRadius(150, 41, 360);
    expect(z, inInclusiveRange(15, 17));
    expect(zoomForRadius(1000, 41, 360), lessThan(z));
    expect(formatRadius(150), '150 m');
    expect(formatRadius(1000), '1 km');
  });

  test('gorevi olmayan ya da kapali alan telefona verilmez', () async {
    final id = await home();
    expect(sent()['places'], isEmpty);
    await store.saveTask({'place': id, 'title': 'Çöpü çıkar', 'when': 'enter', 'once': true});
    expect((sent()['places'] as List).single['r'], 150);
    expect((sent()['tasks'] as List).single['on'], 'enter');
    expect((sent()['tasks'] as List).single['body'], 'Alana girdiniz: Ev');
    await store.setOn(id, false);
    expect(sent()['places'], isEmpty);
    expect(sent()['tasks'], isEmpty);
  });

  test('birden fazla alan', () async {
    final a = await home();
    final b = await store.savePlace({'name': 'İş', 'icon': 'work', 'lat': 41.1, 'lng': 29.1, 'r': 300.0});
    expect(a, isNot(b));
    await store.saveTask({'place': a, 'title': 'Çöp', 'when': 'enter', 'once': true});
    await store.saveTask({'place': b, 'title': 'Ekmek al', 'when': 'exit', 'once': false});
    expect(sent()['places'], hasLength(2));
    expect((sent()['tasks'] as List).map((t) => t['on']), ['enter', 'exit']);
    expect({for (final t in store.tasks) t['id']}, hasLength(2));
  });

  test('bir kez calan gorev yeniden kurulana kadar calmaz, her seferinde olan calar', () async {
    final id = await home();
    await store.saveTask({'place': id, 'title': 'Bir kez', 'when': 'enter', 'once': true});
    await store.saveTask({'place': id, 'title': 'Hep', 'when': 'enter', 'once': false});
    final first = store.tasks.first['id'] as int;
    fake.placeEvents = jsonEncode({
      'fired': {for (final t in store.tasks) '${t['id']}': 1798700000000},
      'done': [],
    });
    await store.refresh();
    await store.sync();
    expect(titles(), ['Hep']);
    await store.setDone(first, false);
    expect(titles(), containsAll(['Bir kez', 'Hep']));
  });

  test('bildirimden tamamlama kaydedilir', () async {
    final id = await home();
    await store.saveTask({'place': id, 'title': 'A', 'when': 'enter', 'once': true});
    final t = store.tasks.single['id'];
    fake.placeEvents = jsonEncode({'fired': {'$t': 1}, 'done': [t]});
    await store.load();
    expect(store.tasks.single['done'], true);
  });

  test('alinacaklar bildirimde yazar, liste bitince calmaz', () async {
    final id = await home();
    await store.saveTask({'place': id, 'title': 'Alışveriş', 'when': 'enter', 'once': false, 'list': 1});
    expect((sent()['tasks'] as List).single['body'], 'Alana girdiniz: Ev\n2 kg Domates');
    await ShoppingStore.instance.toggle(ShoppingStore.instance.items.first);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(sent()['tasks'], isEmpty);
  });

  test('alan silme ve geri alma gorevleriyle birlikte', () async {
    final id = await home();
    await store.saveTask({'place': id, 'title': 'A', 'when': 'enter', 'once': true});
    final undo = await store.deletePlace(id);
    expect(store.places, isEmpty);
    expect(store.tasks, isEmpty);
    expect(sent()['places'], isEmpty);
    await undo();
    expect(sent()['places'], hasLength(1));
    // Kayit diske de yazildi.
    await store.load();
    expect(store.tasks.single['title'], 'A');
  });

  test('bozuk kayit uygulamayi durdurmaz', () async {
    SharedPreferences.setMockInitialValues({'places': '{bozuk', 'place_tasks': '[{"x":1}]'});
    await store.load();
    expect(store.places, isEmpty);
    expect(store.tasks, isEmpty);
  });
}
