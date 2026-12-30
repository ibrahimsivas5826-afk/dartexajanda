import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:datex/l10n/app_localizations.dart';
import 'package:datex/l10n/tr.dart';
import 'package:datex/logic/reminder_logic.dart';
import 'package:datex/screens/all_notes_screen.dart';
import 'package:datex/screens/calendar_screen.dart';
import 'package:datex/screens/home_screen.dart';
import 'package:datex/screens/notification_settings_screen.dart';
import 'package:datex/screens/place_edit_screen.dart';
import 'package:datex/screens/places_screen.dart';
import 'package:datex/screens/shopping_screen.dart';
import 'package:datex/services/place_store.dart';
import 'package:datex/services/reminder_store.dart';
import 'package:datex/services/shopping_store.dart';
import 'package:datex/widgets/reminder_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_plugins.dart';

final _shot = GlobalKey();

/// Testte internete çıkmayan boş harita.
class _NoTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  for (final (family, file) in [
    ('Roboto', 'Roboto-Regular.ttf'),
    ('MaterialIcons', 'MaterialIcons-Regular.otf'),
  ]) {
    final f = File('$dir/$file');
    if (!f.existsSync()) continue;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await loader.load();
  }
}

Widget _app(Widget home, String lang, {bool dark = false}) => RepaintBoundary(
      key: _shot,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          brightness: dark ? Brightness.dark : Brightness.light,
          colorSchemeSeed: const Color(0xFF6C63FF),
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF6C63FF), foregroundColor: Colors.white),
        ),
        home: home,
      ),
    );

Future<void> _save(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/ekranlar/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadFonts);
  PlaceEditScreen.tiles = _NoTiles.new;

  setUp(() => FakePlugins().install());

  Future<void> seed(String lang) async {
    appLang = lang;
    final now = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'calendar_events': jsonEncode({
        dayKey(now): [
          {'id': 1, 'title': 'Tansiyon ilacı', 'time': '09:00', 'repeat': 'daily', 'alarm': true, 'doneDates': [dayKey(now)]},
          {'id': 2, 'title': 'Diş hekimi randevusu', 'time': '23:59', 'before': 60, 'note': 'Röntgeni götür'},
        ],
        dayKey(addDays(now, -3)): [
          {'id': 3, 'title': 'Fatura öde', 'time': '9:5'},
        ],
        dayKey(addDays(now, 5)): [
          {'id': 4, 'title': 'Doğum günü', 'time': '10:00', 'repeat': 'yearly', 'before': 1440},
        ],
      }),
      'shopping_lists': jsonEncode({
        'active': 1,
        'history': {'Süt': 5, 'Ekmek': 4, 'Yumurta': 3},
        'lists': [
          {'id': 1, 'name': 'Market', 'items': [
            {'id': 11, 'name': 'Domates', 'qty': '2 kg', 'done': false},
            {'id': 12, 'name': 'Peynir', 'qty': '', 'done': false},
            {'id': 13, 'name': 'Zeytinyağı', 'qty': '1 lt', 'done': true},
          ]},
          {'id': 2, 'name': 'Eczane', 'items': []},
        ],
      }),
      'places': jsonEncode([
        {'id': 51, 'name': 'Ev', 'icon': 'home', 'lat': 41.01, 'lng': 28.97, 'r': 150, 'on': true},
        {'id': 52, 'name': 'Market', 'icon': 'market', 'lat': 41.02, 'lng': 28.98, 'r': 250, 'on': false},
      ]),
      'place_tasks': jsonEncode([
        {'id': 61, 'place': 51, 'title': 'Çöpü çıkar', 'when': 'enter', 'once': false, 'alarm': true},
        {'id': 62, 'place': 51, 'title': 'Faturayı öde', 'note': 'Çekmecede', 'when': 'exit', 'once': true, 'fired': 5},
        {'id': 63, 'place': 52, 'title': 'Alışveriş', 'when': 'enter', 'once': false, 'list': 1},
      ]),
    });
    await ReminderStore.instance.load();
    await ShoppingStore.instance.load();
    await PlaceStore.instance.load();
  }

  final screens = <String, Widget>{
    'takvim': const CalendarScreen(),
    'notlar': const AllNotesScreen(),
    'alinacaklar': const ShoppingScreen(),
    'bildirim': const NotificationSettingsScreen(),
    'yerler': const PlacesScreen(),
    'alan': const PlaceEditScreen(),
  };

  // Dar telefon + büyük yazı: taşma olursa test hata verir.
  for (final lang in ['tr', 'en', 'de', 'ru']) {
    for (final s in screens.entries) {
      testWidgets('${s.key} $lang', (t) async {
        t.view.physicalSize = const Size(360, 740);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = lang == 'tr' ? 1.0 : 1.3;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        await seed(lang);
        await t.pumpWidget(_app(s.value, lang));
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 300));
        await _save(t, '${s.key}_$lang');
      });
    }
  }

  testWidgets('ana ekran sekmeleri', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await seed('tr');
    await t.pumpWidget(_app(HomeScreen(onThemeChanged: (_) {}, isDarkMode: false), 'tr'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sohbet'), findsNothing);
    await t.tap(find.text('Alınacaklar'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Domates'), findsOneWidget);
    await _save(t, 'ana_ekran');
  });

  testWidgets('hatirlatici penceresi', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await seed('tr');
    await t.pumpWidget(_app(
      Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            onPressed: () => showReminderEditor(c, day: DateTime.now()),
            child: const Text('ac'),
          ),
        ),
      ),
      'tr',
    ));
    await t.tap(find.text('ac'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Tekrar yok'), findsOneWidget);
    await _save(t, 'hatirlatici');
  });

  testWidgets('alinacak ekle, isaretle, sil, geri al', (t) async {
    await seed('tr');
    await t.pumpWidget(_app(const ShoppingScreen(), 'tr'));
    await t.enterText(find.byType(TextField).first, '3 ekmek, çay');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    final store = ShoppingStore.instance;
    expect(store.items.map((i) => i['name']), containsAll(['ekmek', 'çay']));
    expect(store.items.firstWhere((i) => i['name'] == 'ekmek')['qty'], '3');

    await store.addText('Zeytinyağı'); // alınmıştı: ikinci kez eklenmez, yeniden açılır
    expect(store.items.where((i) => i['name'] == 'Zeytinyağı').length, 1);
    expect(store.items.firstWhere((i) => i['name'] == 'Zeytinyağı')['done'], false);

    final item = store.items.first;
    await store.remove(item);
    expect(store.items.contains(item), isFalse);
    await store.restore(1, 0, item);
    expect(store.items.first['name'], 'Domates');

    await store.load(); // diskten aynı gelmeli
    expect(store.items.first['name'], 'Domates');
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('haritadan alan olustur ve gorev ekle', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await seed('tr');
    await t.pumpWidget(_app(const PlacesScreen(), 'tr'));
    await t.pumpAndSettle();
    await t.tap(find.text('Alan ekle'));
    await t.pumpAndSettle();
    // Konum bulundu: iğne oraya gitti, ad kendiliğinden geldi (Ev ve Market var, sıradaki İş).
    expect(find.widgetWithText(TextField, 'İş'), findsOneWidget);
    await t.drag(find.byType(Slider), const Offset(60, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    final p = PlaceStore.instance.places.last;
    expect(p['name'], 'İş');
    expect(p['lat'], closeTo(41.0151, 0.0001));
    expect(p['r'] as double, greaterThan(150));

    // Kaydedince hemen görev penceresi açılır.
    expect(find.text('Girince'), findsWidgets);
    await _save(t, 'yer_gorev');
    await t.enterText(find.byType(TextField).first, 'Çayı demle');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Kaydet'));
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(PlaceStore.instance.tasks.last['title'], 'Çayı demle');
    expect(PlaceStore.instance.tasks.last['place'], p['id']);
  });

  testWidgets('kucuk ekranda alan ve gorev penceresi tasmaz', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await seed('de');
    await t.pumpWidget(_app(PlacesScreen(newTaskTitle: 'Test', newTaskNote: ''), 'de'));
    await t.pumpAndSettle();
    expect(find.text('Test'), findsWidgets);
    await t.pumpWidget(_app(PlaceEditScreen(existing: PlaceStore.instance.places.first), 'de'));
    await t.pumpAndSettle();
  });
}
