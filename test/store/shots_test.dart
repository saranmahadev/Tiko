@Tags(['shots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/app/tiko_app.dart';
import 'package:tiko/domain/repeat.dart';

import '../support/harness.dart';

/// Draws the real app with made-up tasks, for the store and the site, to the
/// folder in SHOTS: 1080 x 1920 for the store, 780 x 1688 for the site.
void main() {
  final out = Platform.environment['SHOTS'] ?? 'build/shots';

  setUpAll(() async {
    Future<void> load(String family, List<String> paths) {
      final loader = FontLoader(family);
      for (final path in paths) {
        loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
      }
      return loader.load();
    }

    await load('Manrope', [
      for (final w in [500, 600, 700, 800]) 'assets/fonts/manrope-$w.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    await load('MaterialIcons', [
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  for (final (kind, size, ratio) in [
    ('store', const Size(405, 720), 1080 / 405),
    ('site', const Size(390, 844), 2.0),
  ]) {
    for (final theme in ['light', 'dark']) {
      testWidgets('$kind $theme', (t) async {
        debugDisableShadows = false;
        final h = Harness();
        const edge = Key('edge');
        t.view.physicalSize = size * ratio;
        t.view.devicePixelRatio = ratio;
        addTearDown(t.view.reset);
        h.store
          ..setSetting('onboarded', 'yes')
          ..setSetting('theme', theme)
          ..setSetting('digest', 'yes');
        final shopping = _fill(h);
        await t.pumpWidget(
          RepaintBoundary(
            key: edge,
            child: TikoApp(deps: h.deps),
          ),
        );
        await t.pumpAndSettle();

        Future<void> shot(String name) async {
          final box = t.renderObject<RenderRepaintBoundary>(find.byKey(edge));
          await t.runAsync(() async {
            final image = await box.toImage(pixelRatio: ratio);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$out/$kind/${name}_$theme.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          });
        }

        await shot('today');
        for (final tab in ['Plan', 'Lists']) {
          await tapAndSettle(t, key('tab-$tab'));
          await shot(tab.toLowerCase());
        }
        await tapAndSettle(t, text(shopping));
        await shot('list');
        await back(t);
        await tapAndSettle(t, key('tab-Today'));
        await tapAndSettle(t, text('Send the project report'));
        await shot('task');
        await back(t);
        await tapAndSettle(t, key('catch-up'));
        await shot('catch-up');
        await back(t);
        await tapAndSettle(t, key('add'));
        await t.enterText(key('title'), 'Book the train tickets');
        await t.pumpAndSettle();
        await shot('add');
        debugDisableShadows = true;
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}

/// A Monday's tasks; returns a list's name.
String _fill(Harness h) {
  final p = h.planner;
  DateTime day(int n) => h.today.add(Duration(days: n));
  final work = p.addList('Work', icon: 'bolt').id;
  final home = p.addList('Home', icon: 'flame').id;
  final shop = p.addList('Shopping', icon: 'bag').id;
  p.addList('Reading', icon: 'book');
  p
    ..add('Water the plants', date: day(0), listId: home, done: true)
    ..add('Reply to Meera', date: day(0), done: true)
    ..add('Renew the library card', date: day(-2), listId: home);
  final report = p.add(
    'Send the project report',
    date: day(0),
    listId: work,
    priority: 1,
    remindAt: 11 * 60,
    notes: 'Ask Arjun for the last two charts first.',
  );
  p
    ..add('Check the figures', parentId: report.id, done: true)
    ..add('Write the summary', parentId: report.id)
    ..add('Attach the charts', parentId: report.id)
    ..add('Call the dentist', date: day(0), remindAt: 16 * 60)
    ..add(
      'Evening walk',
      date: day(0),
      remindAt: 18 * 60 + 30,
      repeat: const Repeat(unit: RepeatUnit.day),
    )
    ..add('Team planning', date: day(1), listId: work, remindAt: 10 * 60)
    ..add('Pay the electricity bill', date: day(2), listId: home, priority: 2)
    ..add('Dinner with Asha', date: day(4), remindAt: 19 * 60)
    ..add('Rice and lentils', listId: shop, date: day(3))
    ..add('Coffee', listId: shop)
    ..add('Light bulbs', listId: shop)
    ..add('Birthday card', listId: shop, date: day(3))
    ..add('Learn to bake bread', someday: true);
  return 'Shopping';
}
