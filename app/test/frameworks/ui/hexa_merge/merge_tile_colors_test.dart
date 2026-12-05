import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_cell_painter.dart';

/// The colors of the Hexa Merge tiles (design decision 6): pure functions
/// of the value and the theme, so they are called directly.
void main() {
  const colors = HexaColors.crema;

  group('RN-HM-01', () {
    final scale = {
      2: colors.merge2,
      4: colors.merge4,
      8: colors.merge8,
      16: colors.merge16,
      32: colors.merge32,
      64: colors.merge64,
      128: colors.merge128,
      256: colors.merge256,
    };
    for (final MapEntry(key: value, value: expected) in scale.entries) {
      test('should_take_the_merge_${value}_token_when_the_tile_is_$value', () {
        // Act
        final color = MergeCellPainter.tileColor(colors, value);

        // Assert
        expect(color, expected);
      });
    }

    test('should_start_the_colors_again_when_the_tile_is_512', () {
      // Act
      final color = MergeCellPainter.tileColor(colors, 512);

      // Assert: 512 has the color of 2
      expect(color, colors.merge2);
    });

    test('should_start_the_ring_at_512_where_the_colors_start_again', () {
      // Act
      final firstRing = MergeCellPainter.ringFrom;

      // Assert: the value after the last of the 8 colors of the scale
      expect(firstRing, 512);
    });

    test('should_draw_no_ring_when_the_tile_is_256', () {
      // Act
      final ring = MergeCellPainter.hasRing(256);

      // Assert
      expect(ring, isFalse);
    });

    test('should_draw_a_ring_when_the_tile_is_512_or_more', () {
      // Act
      final rings = [512, 1024, 2048].map(MergeCellPainter.hasRing);

      // Assert
      expect(rings, everyElement(isTrue));
    });
  });
}
