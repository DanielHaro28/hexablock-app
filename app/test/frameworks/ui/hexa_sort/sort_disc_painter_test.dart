import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/app_sizes.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_disc_painter.dart';

void main() {
  group('T-27 · SortDiscPainter', () {
    test(
      'should_darken_side_color_by_configured_amount_when_computing_side_color',
      () {
        // Arrange
        final base = HexaColors.crema.rose;

        // Act
        final side = SortDiscPainter.darken(base);

        // Assert
        final baseLightness = HSLColor.fromColor(base).lightness;
        final sideLightness = HSLColor.fromColor(side).lightness;
        expect(
          sideLightness,
          closeTo(
            (baseLightness - AppSizes.sortSideDarken).clamp(0.0, 1.0),
            0.01,
          ),
        );
      },
    );

    test('should_compress_layer_step_smoothly_when_stack_exceeds_compression_'
        'threshold', () {
      // Arrange
      const cellHeight = 100.0;
      final linearStep = cellHeight * AppSizes.sortLayerStepShare;

      // Act
      final offsetBelow = SortDiscPainter.layerOffset(3, cellHeight);
      final offsetAtStart = SortDiscPainter.layerOffset(
        AppSizes.sortCompressionStart,
        cellHeight,
      );
      final offsetAbove = SortDiscPainter.layerOffset(
        AppSizes.sortCompressionStart + 4,
        cellHeight,
      );

      // Assert
      expect(offsetBelow, closeTo(3 * linearStep, 1e-6));
      expect(
        offsetAtStart,
        closeTo(AppSizes.sortCompressionStart * linearStep, 1e-6),
      );
      expect(offsetAbove - offsetAtStart, lessThan(4 * linearStep));
      expect(offsetAbove, greaterThan(offsetAtStart));
    });

    test(
      'should_paint_3d_disc_for_any_ngon_without_assuming_six_sides',
      () async {
        // Arrange: triangle (3), square (4), hexagon (6)
        final polygons = <List<Offset>>[
          [const Offset(20, 10), const Offset(35, 35), const Offset(5, 35)],
          [
            const Offset(10, 10),
            const Offset(30, 10),
            const Offset(30, 30),
            const Offset(10, 30),
          ],
          [
            const Offset(20, 4),
            const Offset(34, 12),
            const Offset(34, 28),
            const Offset(20, 36),
            const Offset(6, 28),
            const Offset(6, 12),
          ],
        ];

        for (final polygon in polygons) {
          final recorder = PictureRecorder();
          final canvas = Canvas(recorder);

          // Act
          SortDiscPainter.paintDisc(
            canvas,
            polygon,
            HexaColors.crema.sky,
            HexaColors.crema,
            thickness: 6,
            drawShadow: true,
          );
          final picture = recorder.endRecording();
          final image = await picture.toImage(48, 48);

          // Assert: non-empty painted pixels on the 48x48 canvas.
          final bytes = await image.toByteData();
          expect(bytes, isNotNull);
          final data = bytes!.buffer.asUint32List();
          expect(data.any((pixel) => (pixel & 0x000000FF) != 0), isTrue);
          image.dispose();
          picture.dispose();
        }
      },
    );
  });
}
