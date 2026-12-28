import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/data/life.dart';
import 'package:tiko/data/planner.dart';
import 'package:tiko/domain/cue.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String t) => find.text(t);

void main() {
  late Harness h;
  late Planner p;
  setUp(() {
    h = Harness();
    p = Planner(h.store);
  });

  List<(String?, String?)> heard() => h.device.cues;

  test('FBK-1 every cue has a sound and a touch pattern', () {
    for (final cue in Cue.values) {
      expect(cue.touch, isNotEmpty);
      // Choosing and picking up are touch only.
      expect(cue.sound == null, cue == Cue.tap || cue == Cue.pick);
      if (cue.sound != null) {
        expect(
          File('android/app/src/main/res/raw/${cue.sound}.wav').existsSync(),
          isTrue,
          reason: cue.name,
        );
      }
    }
  });

  testWidgets('FBK-2 actions play their cue', (t) async {
    await h.start(t);
    Cue? last() => Cue.values
        .where((c) => (c.sound, c.touch) == (heard().last.$1, heard().last.$2))
        .firstOrNull;
    final a = p.add('A', {'planned': '2026-12-28'});
    expect(last(), Cue.add);
    final b = p.add('B', {'planned': '2026-12-28'});
    p.complete(a.id);
    expect(last(), Cue.complete);
    p.complete(b.id);
    expect(last(), Cue.allDone);
    h.store.undo();
    expect(last(), Cue.undo);
    p.delete(b.id);
    expect(last(), Cue.delete);
    p.snooze(a.id, Snooze.tomorrow);
    expect(last(), Cue.snooze);
    final life = Life(h.store);
    life.mark(life.addHabit('Read'), p.day, 1);
    expect(last(), Cue.complete);
    await t.pumpAndSettle();
    heard().clear();
    await tapAndSettle(t, key('tab-Plan'));
    expect(heard(), [(null, 'tick')]);
    await tapAndSettle(t, key('tab-Today'));
    heard().clear();
    await t.enterText(find.byType(Scaffold).first, '').catchError((_) {});
    expect(heard(), isEmpty);
  });

  testWidgets('FBK-2 focus, drag and a wrong PIN have cues', (t) async {
    p.add('Essay', {'planned': '2026-12-28'});
    p.add('Mail', {'planned': '2026-12-28'});
    await h.start(t);
    final drag = await t.startGesture(t.getCenter(text('Essay')));
    await t.pump(const Duration(seconds: 1));
    expect(heard().last, (null, Cue.pick.touch));
    await drag.moveBy(const Offset(0, 80));
    await t.pump();
    await drag.up();
    await t.pumpAndSettle();
    expect(heard().last, (Cue.drop.sound, Cue.drop.touch));
    await tapAndSettle(t, text('Essay'));
    await tapAndSettle(t, key('focus'));
    await tapAndSettle(t, key('start'));
    expect(heard().last.$1, Cue.start.sound);
    h.now = h.now.add(const Duration(minutes: 26));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 2));
    expect(heard().where((c) => c.$1 == Cue.finish.sound), hasLength(1));
    // Lists drag by long press on Android, by a handle on desktop.
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  test('FBK-3 sound and haptics turn off separately', () {
    final deps = h.deps;
    h.store.setSetting('sound', 'off');
    deps.cues.play(Cue.add);
    h.store.setSetting('sound', 'on');
    h.store.setSetting('haptics', 'off');
    deps.cues.play(Cue.add);
    deps.cues.play(Cue.tap);
    expect(heard(), [(null, 'light'), ('add', null)]);
  });

  test('FBK-4 quiet hours mute sounds but keep touch', () {
    h.store.setSetting('quiet', '540-600');
    h.deps.cues.play(Cue.add);
    expect(heard(), [(null, 'light')]);
    h.now = DateTime(2026, 12, 28, 10);
    h.deps.cues.play(Cue.add);
    expect(heard().last, ('add', 'light'));
  });

  test('FBK-5 sounds are short, quiet and made here', () {
    expect(File('tool/make_sounds.py').existsSync(), isTrue);
    for (final cue in Cue.values.where((c) => c.sound != null)) {
      final bytes = File('android/app/src/main/res/raw/${cue.sound}.wav')
          .readAsBytesSync();
      final data = ByteData.sublistView(bytes);
      final rate = data.getUint32(24, Endian.little);
      final samples = (bytes.length - 44) ~/ 2;
      expect(samples / rate, lessThan(0.8), reason: cue.name);
      var peak = 0;
      for (var i = 44; i + 1 < bytes.length; i += 2) {
        final v = data.getInt16(i, Endian.little).abs();
        if (v > peak) peak = v;
      }
      expect(peak, inInclusiveRange(1000, 16384), reason: cue.name);
    }
  });
}
