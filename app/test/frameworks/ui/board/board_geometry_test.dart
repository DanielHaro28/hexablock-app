import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';

/// `BoardGeometry` fits the cells of a layout in the screen: pure geometry,
/// so it is called directly (D-176).
void main() {
  final radius4 = const HexTopology().cellsOf(
    ShapeSpec(HexTopology.hexagon, const [4]),
  );
  const size = Size(360, 400);

  group('ARQ-A-06', () {
    test('should_fit_every_cell_inside_the_size_when_the_board_is_fitted', () {
      // Arrange
      final geometry = BoardGeometry.fit(const HexLayout(), radius4, size);

      // Act
      final bounds = geometry.bounds;

      // Assert
      final area = Offset.zero & size;
      expect(area.inflate(1e-6).contains(bounds.topLeft), isTrue);
      expect(area.inflate(1e-6).contains(bounds.bottomRight), isTrue);
      expect(
        bounds.width == size.width || bounds.height == size.height,
        isTrue,
        reason: 'the board fills one side',
      );
    });

    test('should_center_the_board_in_the_size_when_it_is_fitted', () {
      // Arrange
      final geometry = BoardGeometry.fit(const HexLayout(), radius4, size);

      // Act
      final center = geometry.centerOf(const HexCoord(0, 0));

      // Assert
      expect(center.dx, closeTo(size.width / 2, 1e-6));
      expect(center.dy, closeTo(size.height / 2, 1e-6));
    });
  });

  group('ARQ-02 §3.2', () {
    test('should_return_the_cell_under_the_point_when_it_is_on_the_board', () {
      // Arrange
      final geometry = BoardGeometry.fit(const HexLayout(), radius4, size);
      const cell = HexCoord(3, -2);

      // Act
      final read = geometry.cellAt(geometry.centerOf(cell));

      // Assert
      expect(read, cell);
    });

    test('should_return_null_when_the_point_is_off_the_board', () {
      // Arrange
      final geometry = BoardGeometry.fit(const HexLayout(), radius4, size);

      // Act
      final read = geometry.cellAt(const Offset(2, 2));

      // Assert
      expect(read, isNull);
    });
  });

  group('HL-02', () {
    test(
      'should_start_the_cells_at_the_top_left_corner_when_laid_at_a_scale',
      () {
        // Arrange
        final cells = {const HexCoord(0, 0), const HexCoord(1, 0)};

        // Act
        final geometry = BoardGeometry.atScale(const HexLayout(), cells, 20);

        // Assert
        expect(geometry.scale, 20);
        expect(geometry.bounds.topLeft.dx, closeTo(0, 1e-6));
        expect(geometry.bounds.topLeft.dy, closeTo(0, 1e-6));
        expect(
          geometry.cellAt(geometry.centerOf(const HexCoord(1, 0))),
          const HexCoord(1, 0),
        );
      },
    );

    test('should_draw_a_cell_as_large_as_the_board_when_given_its_scale', () {
      // Arrange
      final board = BoardGeometry.fit(const HexLayout(), radius4, size);
      final piece = {const HexCoord(0, 0)};

      // Act
      final geometry = BoardGeometry.atScale(
        const HexLayout(),
        piece,
        board.scale,
      );

      // Assert
      final onBoard = board.outlineOf(const HexCoord(0, 0)).getBounds();
      // A Path keeps its points in single precision.
      expect(geometry.bounds.width, closeTo(onBoard.width, 1e-3));
      expect(geometry.bounds.height, closeTo(onBoard.height, 1e-3));
    });
  });

  group('T-26 · generic geometry capabilities', () {
    test(
      'should_return_all_polygon_vertices_shrunk_by_gap_when_calling_polygonOf',
      () {
        // Arrange
        final geometry = BoardGeometry.fit(const HexLayout(), radius4, size);
        const cell = HexCoord(1, -1);

        // Act
        final full = geometry.polygonOf(cell);
        final shrunk = geometry.polygonOf(cell, gap: 0.2);

        // Assert
        expect(full, hasLength(6));
        expect(shrunk, hasLength(6));
        final center = geometry.centerOf(cell);
        for (var i = 0; i < full.length; i++) {
          final expected = center + (full[i] - center) * 0.8;
          expect(shrunk[i].dx, closeTo(expected.dx, 1e-6));
          expect(shrunk[i].dy, closeTo(expected.dy, 1e-6));
        }
      },
    );

    test(
      'should_keep_cellAt_synchronized_with_drawing_when_verticalScale_is_set',
      () {
        // Arrange
        const verticalScale = 0.75;
        final flat = BoardGeometry.fit(const HexLayout(), radius4, size);
        final tilted = BoardGeometry.fit(
          const HexLayout(),
          radius4,
          size,
          verticalScale: verticalScale,
        );
        const cell = HexCoord(2, -1);

        // Act
        final point = tilted.centerOf(cell);
        final hit = tilted.cellAt(point);

        // Assert
        expect(hit, cell);
        expect(
          tilted.bounds.height / tilted.bounds.width,
          closeTo(
            (flat.bounds.height / flat.bounds.width) * verticalScale,
            1e-6,
          ),
        );
      },
    );

    test(
      'should_sort_cells_by_ascending_center_dy_when_calling_sortedByDepth',
      () {
        // Arrange
        final geometry = BoardGeometry.fit(const HexLayout(), radius4, size);
        final unsorted = [
          const HexCoord(0, 2),
          const HexCoord(0, -2),
          const HexCoord(0, 0),
        ];

        // Act
        final ordered = geometry.sortedByDepth(unsorted);

        // Assert
        for (var i = 1; i < ordered.length; i++) {
          expect(
            geometry.centerOf(ordered[i - 1]).dy,
            lessThanOrEqualTo(geometry.centerOf(ordered[i]).dy),
          );
        }
      },
    );
  });
}
