import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/design/theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  test('UI-2 text pairs reach 4.5:1 in every theme', () {
    for (final b in Brightness.values) {
      for (final high in [false, true]) {
        final s = tikoTheme(b, highContrast: high).colorScheme;
        for (final fg in [s.onSurface, s.onSurfaceVariant]) {
          expect(contrast(fg, s.surface), greaterThanOrEqualTo(4.5));
          expect(
            contrast(fg, s.surfaceContainerLow),
            greaterThanOrEqualTo(4.5),
          );
        }
        expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('UI-2 the dark theme layers page, card and hero', () {
    final theme = tikoTheme(Brightness.dark);
    final tone = theme.extension<Tone>()!;
    final page = theme.colorScheme.surface.computeLuminance();
    final card = tone.card.computeLuminance();
    final hero = tone.hero.computeLuminance();
    expect(page, lessThan(card));
    expect(card, lessThan(hero));
    for (final bg in [tone.card, tone.hero, tone.nav]) {
      for (final fg in [tone.onHero, tone.heroMuted]) {
        expect(contrast(fg, bg), greaterThan(4.5));
      }
    }
  });
}
