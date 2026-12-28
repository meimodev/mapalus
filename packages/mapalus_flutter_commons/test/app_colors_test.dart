import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/shared/theme/app_colors.dart';

/// WCAG contrast of [ink] on [ground], from 1 to 21.
double _contrast(Color ink, Color ground) {
  final a = Color.alphaBlend(ink, ground).computeLuminance() + 0.05;
  final b = ground.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}

void main() {
  // Too weak, but from before the light palette. Anything new below 4.5 fails.
  const known = {
    'dark danger on canvas',
    'dark danger on its tint on canvas',
    'dark danger on surface',
    'dark danger on its tint on surface',
    'dark info on its tint on surface',
    'dark inkLo on surfaceAlt',
    'dark success on its tint on surfaceAlt',
    'dark danger on surfaceAlt',
    'dark danger on its tint on surfaceAlt',
    'dark info on its tint on surfaceAlt',
    'dark inkLo on sheet',
    'dark success on its tint on sheet',
    'dark danger on sheet',
    'dark danger on its tint on sheet',
    'dark info on its tint on sheet',
    'dark inkLo on surfaceHi',
    'dark inkLo on brandTile',
    'dark danger on brandTile',
    // Only a balance below zero in the chosen row of the console, and that has its minus sign.
    'light danger on brandTile',
  };

  test('text can be read on every ground and on its own tint', () {
    final weak = <String, String>{};
    for (final c in [AppColors.dark, AppColors.light]) {
      void check(String what, Color ink, Color ground) {
        final contrast = _contrast(ink, ground);
        if (contrast < 4.5) {
          weak['${c.brightness.name} $what'] = contrast.toStringAsFixed(2);
        }
      }

      final grounds = {
        'canvas': c.canvas,
        'surface': c.surface,
        'surfaceAlt': c.surfaceAlt,
        'sheet': c.sheet,
      };
      for (final MapEntry(key: name, value: ground) in grounds.entries) {
        for (final (ink, color, tint) in [
          ('inkHi', c.inkHi, null),
          ('ink', c.ink, null),
          ('inkLo', c.inkLo, null),
          ('brandInk', c.brandInk, null),
          ('success', c.success, c.successSoft),
          ('warning', c.warning, c.warningSoft),
          ('danger', c.danger, c.dangerSoft),
          ('info', c.info, c.infoSoft),
        ]) {
          check('$ink on $name', color, ground);
          if (tint != null) {
            check(
              '$ink on its tint on $name',
              color,
              Color.alphaBlend(tint, ground),
            );
          }
        }
      }
      // Colored text does not go on this one.
      check('inkHi on surfaceHi', c.inkHi, c.surfaceHi);
      check('ink on surfaceHi', c.ink, c.surfaceHi);
      check('inkLo on surfaceHi', c.inkLo, c.surfaceHi);
      check('onBrand on brand', c.onBrand, c.brand);
      // `OnBrandTile` draws in the dark colors in both modes.
      final tile = Color.alphaBlend(c.brandTile, c.surface);
      for (final (ink, color) in [
        ('brand', c.brand),
        ('inkHi', AppColors.dark.inkHi),
        ('ink', AppColors.dark.ink),
        ('inkLo', AppColors.dark.inkLo),
        ('danger', AppColors.dark.danger),
      ]) {
        check('$ink on brandTile', color, tile);
      }
      check('onPaper on paper', c.onPaper, c.paper);
    }
    expect(weak.keys.toSet(), known, reason: '$weak');
  });
}
