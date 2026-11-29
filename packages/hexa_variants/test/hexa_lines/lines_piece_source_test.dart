import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// The piece source is a pure function of the generator (RN-HL-24,
/// RN-COM-41), so it is called directly, with the catalog of
/// [LinesPieceMother] (D-176: no Testing API for pure functions).
void main() {
  group('RN-HL-23', () {
    test('should_list_the_orientations_of_the_table_when_built_from_the_'
        'base_shapes', () {
      // Arrange
      final expected = [
        for (final family in LinesPieceMother.orientationTable)
          [for (final cells in family) LinesPieceMother.shapeOf(cells)],
      ];

      // Act
      final orientations = LinesPieceMother.source().piecesByFamily;

      // Assert
      expect([
        for (final family in orientations)
          [for (final piece in family) piece.shape],
      ], expected);
    });

    test('should_have_24_pieces_when_the_catalog_is_the_hex_one', () {
      // Arrange
      final source = LinesPieceMother.source();

      // Act
      final count = source.piecesByFamily.fold(0, (sum, f) => sum + f.length);

      // Assert
      expect(count, 24);
    });

    test(
      'should_give_every_orientation_the_color_of_its_family_when_built',
      () {
        // Arrange
        final source = LinesPieceMother.source();

        // Act
        final colors = [
          for (final family in source.piecesByFamily)
            {for (final piece in family) piece.color},
        ];

        // Assert
        expect(colors, [
          for (final family in LinesPieceMother.catalog) {family.color},
        ]);
      },
    );
  });

  group('RN-HL-24', () {
    // Expected values computed outside the code under test, with an
    // independent xorshift32 (seed 42: 11355432 mod 100 = 32 → arc of 3,
    // 2836018348 mod 6 = 4; 476557059 mod 100 = 59 → triangle of 3,
    // 3648046016 mod 2 = 0; 3759983556 mod 100 = 56 → triangle of 3,
    // 1441438134 mod 2 = 0).
    test('should_pick_the_family_by_weight_and_then_the_orientation_when_'
        'drawing', () {
      // Arrange
      final random = Xorshift32(42);

      // Act
      final (pieces, _) = drawTray(LinesPieceMother.source(), random, 3);

      // Assert
      expect(pieces, [
        LinesPieceMother.table(3, 4),
        LinesPieceMother.table(4, 0),
        LinesPieceMother.table(4, 0),
      ]);
    });

    test('should_use_two_draws_per_piece_when_drawing', () {
      // Arrange
      final random = Xorshift32(42);

      // Act
      final (_, after) = LinesPieceMother.source().next(random);

      // Assert
      expect(after, Xorshift32(2836018348));
    });

    test('should_pick_the_last_family_when_the_roll_falls_in_its_weight', () {
      // Arrange: seed 0 draws 1359758873 (73), 3761132862, then 2075758394,
      // whose roll 94 falls in the last 10 of the weights (line of 5).
      final source = LinesPieceMother.source();
      final (_, afterFirst) = source.next(Xorshift32(0));

      // Act
      final (piece, _) = source.next(afterFirst);

      // Assert: 25405621 mod 3 = 1.
      expect(piece, LinesPieceMother.table(7, 1));
    });
  });

  group('RN-COM-41', () {
    test('should_draw_the_same_pieces_when_the_seed_is_the_same', () {
      // Arrange
      final source = LinesPieceMother.source();

      // Act
      final (first, _) = drawTray(source, Xorshift32(1), 12);
      final (second, _) = drawTray(source, Xorshift32(1), 12);

      // Assert
      expect(second, first);
    });

    test('should_draw_other_pieces_when_the_seed_differs', () {
      // Arrange
      final source = LinesPieceMother.source();
      final (first, _) = drawTray(source, Xorshift32(1), 12);

      // Act
      final (other, _) = drawTray(source, Xorshift32(2), 12);

      // Assert
      expect(other, isNot(first));
    });
  });

  group('RN-COM-04', () {
    test('should_throw_when_the_weights_do_not_add_up_to_100', () {
      // Arrange: without the mono, the weights add up to 95.
      final catalog = [...LinesPieceMother.catalog]..removeAt(0);

      // Act
      LinesPieceSource<HexCoord> build() =>
          LinesPieceSource(LinesStateMother.topology, catalog);

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_throw_when_a_weight_is_not_positive', () {
      // Act
      LinesFamily<HexCoord> build() => LinesFamily(
        shape: LinesPieceMother.shapeOf([(0, 0)]),
        weight: 0,
        color: const PieceColor('red'),
      );

      // Assert
      expect(build, throwsArgumentError);
    });
  });

  group('RN-HL-22', () {
    test('should_throw_when_a_piece_has_more_than_5_cells', () {
      // Act
      LinesFamily<HexCoord> build() => LinesFamily(
        shape: LinesPieceMother.shapeOf([
          (0, 0),
          (1, 0),
          (2, 0),
          (3, 0),
          (4, 0),
          (5, 0),
        ]),
        weight: 5,
        color: const PieceColor('red'),
      );

      // Assert
      expect(build, throwsArgumentError);
    });
  });
}
