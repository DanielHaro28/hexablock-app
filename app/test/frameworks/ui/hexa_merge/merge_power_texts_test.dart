import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_power_texts.dart';

/// The name and the instruction of each power of Hexa Merge, in es and en
/// (RN-POD-41, 42, RNF-50).
void main() {
  const expected = {
    'es': {
      'merge-hammer': ('Martillo', 'Toca una ficha o una piedra'),
      'merge-swap': ('Intercambio', 'Toca dos fichas de distinto valor'),
      'merge-broom': ('Escoba', 'Quita todas las fichas de 2'),
    },
    'en': {
      'merge-hammer': ('Hammer', 'Tap a tile or a stone'),
      'merge-swap': ('Swap', 'Tap two tiles of different value'),
      'merge-broom': ('Broom', 'Takes every 2 tile'),
    },
  };

  group('RN-POD-42', () {
    test(
      'should_have_texts_for_exactly_the_three_powers_when_the_bar_reads_them',
      () {
        // Act
        final ids = mergePowerTexts.keys;

        // Assert
        expect(ids, [for (final power in MergePowers.all) power.id]);
      },
    );

    for (final language in expected.keys) {
      test(
        'should_name_and_explain_each_power_when_the_language_is_$language',
        () {
          // Arrange
          final texts = lookupAppLocalizations(Locale(language));

          // Act
          final shown = {
            for (final MapEntry(key: id, value: power)
                in mergePowerTexts.entries)
              id: (power.name(texts), power.instruction(texts)),
          };

          // Assert
          for (final MapEntry(key: id, value: (name, instruction))
              in expected[language]!.entries) {
            expect(shown[id]!.$1, name);
            expect(shown[id]!.$2, startsWith(instruction));
          }
        },
      );
    }
  });
}
