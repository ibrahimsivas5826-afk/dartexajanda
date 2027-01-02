import 'dart:convert';
import 'dart:io';

import 'package:datex/l10n/app_localizations.dart';
import 'package:datex/l10n/tr.dart';
import 'package:datex/screens/gallery_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  late File a, b;

  setUp(() {
    appLang = 'tr';
    dir = Directory.systemTemp.createTempSync('galeri');
    a = File('${dir.path}/doc_1_a.pdf')..writeAsStringSync('a');
    b = File('${dir.path}/doc_2_b.pdf')..writeAsStringSync('b');
    SharedPreferences.setMockInitialValues({
      'gallery_items': jsonEncode({
        'Genel': [],
        'Boş': [],
        'Faturalar': [
          {'path': a.path, 'type': 'document'},
          {'path': b.path, 'type': 'document'},
        ],
      }),
    });
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<Map<String, dynamic>> saved() async =>
      jsonDecode((await SharedPreferences.getInstance()).getString('gallery_items')!)
          as Map<String, dynamic>;

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(MaterialApp(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const GalleryScreen(),
    ));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Albümler'));
    await t.pumpAndSettle();
  }

  Finder inRow(String album, String tip) => find.descendant(
      of: find.widgetWithText(ListTile, album), matching: find.byTooltip(tip));

  testWidgets('bos album silinir, Genel silinemez', (t) async {
    await open(t);
    expect(inRow('Genel', 'Albümü sil'), findsNothing);
    await t.tap(inRow('Boş', 'Albümü sil'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sil'));
    await t.pumpAndSettle();
    expect((await saved()).keys, ['Genel', 'Faturalar']);
  });

  testWidgets('dolu album: dosyalari Genel albume tasi', (t) async {
    await open(t);
    await t.tap(inRow('Faturalar', 'Albümü sil'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('albümüne taşı'));
    await t.pumpAndSettle();
    final s = await saved();
    expect(s.containsKey('Faturalar'), false);
    expect(s['Genel'], hasLength(2));
    expect(a.existsSync() && b.existsSync(), true);
  });

  testWidgets('dolu album: dosyalarla birlikte sil, acik albumden', (t) async {
    await open(t);
    await t.tap(find.text('Faturalar'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Albümü sil'));
    await t.pumpAndSettle();
    await t.tap(find.text('Dosyalarla birlikte sil'));
    // Dosya islemleri gercek zamanda biter; her adim icin bir pump gerekir.
    for (var i = 0; i < 20; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect((await saved()).keys, ['Genel', 'Boş']);
    expect(a.existsSync() || b.existsSync(), false);
    expect(find.text('Faturalar'), findsNothing);
  });

  testWidgets('album silme iptal edilince hicbir sey degismez', (t) async {
    await open(t);
    await t.tap(inRow('Faturalar', 'Albümü sil'));
    await t.pumpAndSettle();
    await t.tap(find.text('İptal'));
    await t.pumpAndSettle();
    expect((await saved())['Faturalar'], hasLength(2));
  });

  testWidgets('album yeniden adlandirilir, ayni ad kabul edilmez', (t) async {
    await open(t);
    await t.tap(inRow('Faturalar', 'Albümü yeniden adlandır'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Boş');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect((await saved()).keys, ['Genel', 'Boş', 'Faturalar']);
    await t.tap(find.byTooltip('Albümler'));
    await t.pumpAndSettle();
    await t.tap(inRow('Faturalar', 'Albümü yeniden adlandır'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Evrak');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect((await saved()).keys, ['Genel', 'Boş', 'Evrak']);
    expect((await saved())['Evrak'], hasLength(2));
  });
}
