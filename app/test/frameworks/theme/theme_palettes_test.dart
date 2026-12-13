import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The palettes of the themes of the shop (RN-TND-20). The design system
/// only draws Crema, so the others must keep its contrast (RNF-51): 4,5:1
/// for every text color on every background it is used on.
void main() {
  double contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  group('RN-TND-20', () {
    for (final look in [null, 'lavanda', 'menta', 'noche']) {
      test('should_keep_text_readable_when_the_theme_is_$look', () {
        // Arrange
        final c = HexaColors.ofLook(look);
        final pastels = [
          c.rose,
          c.sky,
          c.butter,
          c.peach,
          c.mint,
          c.lilac,
          c.sage,
          c.coral,
        ];

        // Act
        final ratios = [
          for (final ground in [c.bg, c.surface, ...pastels])
            contrast(c.ink, ground),
          contrast(c.inkSoft, c.bg),
          contrast(c.inkSoft, c.surface),
        ];

        // Assert
        expect(ratios, everyElement(greaterThanOrEqualTo(4.5)));
      });
    }

    test('should_use_the_crema_tokens_when_the_look_is_unknown', () {
      // Arrange
      const look = 'unknown';

      // Act
      final colors = HexaColors.ofLook(look);

      // Assert
      expect(colors, HexaColors.crema);
    });

    test('should_be_a_dark_theme_when_the_look_is_noche', () {
      // Arrange
      const look = 'noche';

      // Act
      final theme = HexaTheme.of(look);

      // Assert
      expect(theme.brightness, Brightness.dark);
      expect(theme.extension<HexaColors>(), HexaColors.noche);
    });
  });
}
