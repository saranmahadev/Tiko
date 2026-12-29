import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/domain/edit.dart';

import '../support/harness.dart';

void main() {
  late Harness h;
  setUp(() => h = Harness());

  List<(String?, String?)> heard() => h.device.cues;
  Cue? last() => Cue.values
      .where((c) => (c.sound, c.touch) == (heard().last.$1, heard().last.$2))
      .firstOrNull;

  File sound(Cue cue) => File('android/app/src/main/res/raw/${cue.sound}.wav');

  test('FBK-1 every cue has a touch pattern and a sound that exists', () {
    for (final cue in Cue.values) {
      expect(cue.touch, isNotEmpty);
      // Choosing is touch only.
      expect(cue.sound == null, cue == Cue.tap);
      if (cue.sound != null) expect(sound(cue).existsSync(), isTrue);
    }
    // No sound is shipped that nothing plays.
    expect(
      {
        for (final f in Directory('android/app/src/main/res/raw').listSync())
          f.uri.pathSegments.last,
      },
      {
        for (final c in Cue.values)
          if (c.sound != null) '${c.sound}.wav',
      },
    );
  });

  testWidgets('FBK-2 actions play their cue', (t) async {
    await h.start(t);
    final p = h.planner;
    final a = p.add('A', date: h.today);
    expect(last(), Cue.add);
    final b = p.add('B', date: h.today);
    p.complete(a.id);
    expect(last(), Cue.complete);
    p.complete(b.id);
    expect(last(), Cue.allDone);
    h.store.undo();
    expect(last(), Cue.undo);
    p.delete(b.id);
    expect(last(), Cue.delete);
    p.recover(b.id);
    expect(last(), Cue.add);
    p.move(a.id, null);
    expect(last(), Cue.snooze);
    p.deleteList(p.addList('L').id);
    expect(last(), Cue.delete);
    await t.pumpAndSettle();
    heard().clear();
    await tapAndSettle(t, key('tab-Plan'));
    expect(heard(), [(null, 'tick')]);
  });

  testWidgets('FBK-2 a swipe has its cue', (t) async {
    h.planner.add('Essay', date: h.today);
    await h.start(t);
    await t.drag(text('Essay'), const Offset(-800, 0));
    await t.pumpAndSettle();
    expect(heard().last, (Cue.drop.sound, Cue.drop.touch));
  });

  test('FBK-3 sound and haptics turn off separately', () {
    final cues = h.deps.cues;
    h.store.setSetting('sound', 'off');
    cues.play(Cue.add);
    h.store.setSetting('sound', 'on');
    h.store.setSetting('haptics', 'off');
    cues.play(Cue.add);
    cues.play(Cue.tap);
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
      final bytes = sound(cue).readAsBytesSync();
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
