import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/app_colors.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_cell_painter.dart';

/// The colors of the Hexa Merge tiles (design decision 6): pure functions
/// of the value, so they are called directly.
void main() {
  group('RN-HM-01', () {
    for (final (index, value) in [2, 4, 8, 16, 32, 64, 128, 256].indexed) {
      test(
        'should_take_color_${index + 1}_of_the_scale_when_the_tile_is_$value',
        () {
          // Act
          final color = AppColors.mergeTile(value);

          // Assert
          expect(color, AppColors.mergeTiles[index]);
        },
      );
    }

    test('should_start_the_colors_again_when_the_tile_is_512', () {
      // Act
      final color = AppColors.mergeTile(512);

      // Assert: 512 has the color of 2
      expect(color, AppColors.mergeTile(2));
    });

    test('should_start_the_ring_where_the_colors_start_again', () {
      // Act
      final firstRing = AppColors.mergeRingFrom;

      // Assert: the value after the last color of the scale
      expect(firstRing, 1 << (AppColors.mergeTiles.length + 1));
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
