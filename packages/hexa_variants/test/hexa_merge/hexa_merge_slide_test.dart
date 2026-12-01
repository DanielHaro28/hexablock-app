import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// Sliding the board in the six directions (HM-01): RN-HM-30, 31, 40 and
/// 41, with the examples E-HM-1, E-HM-3 and E-HM-4.
void main() {
  group('E-HM-1', () {
    HexaMergeTestApi<HexCoord> example() => HexaMergeTestApi.onHexagons()
        .givenTheGame(MergeStateMother.exampleHm1());

    test(
      'should_leave_4_and_8_against_the_east_border_when_the_row_slides_east',
      () {
        // Arrange
        final game = example();

        // Act
        game.whenThePlayerSlides(HexTopology.east);

        // Assert
        game.thenTheTilesAre({
          const HexCoord(1, 0): 4,
          const HexCoord(2, 0): 8,
        });
      },
    );

    test('should_fuse_from_the_front_first_when_the_row_has_two_pairs', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: the pair at the front fuses first (RN-HM-40, 41)
      game.thenTheMergesAre(const [(HexCoord(2, 0), 8), (HexCoord(1, 0), 4)]);
    });

    test(
      'should_announce_the_slide_and_then_each_merge_when_the_row_slides',
      () {
        // Arrange
        final game = example();

        // Act
        game.whenThePlayerSlides(HexTopology.east);

        // Assert: the 4 on (2, 0) does not move, so it is not in the slide
        game.thenTheEventsAre([
          TilesSlid(HexTopology.east, {
            const HexCoord(1, 0): const HexCoord(2, 0),
            const HexCoord(0, 0): const HexCoord(1, 0),
            const HexCoord(-2, 0): const HexCoord(1, 0),
          }),
          TilesMerged(const HexCoord(2, 0), Tile(8)),
          TilesMerged(const HexCoord(1, 0), Tile(4)),
        ]);
      },
    );

    test('should_draw_nothing_when_the_row_slides', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheGeneratorAndTheScoreAreKept();
    });
  });

  group('E-HM-3', () {
    HexaMergeTestApi<HexCoord> example() => HexaMergeTestApi.onHexagons()
        .givenTheGame(MergeStateMother.exampleHm3());

    test('should_leave_4_4_and_8_from_the_front_when_the_diagonal_slides_northeast', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerSlides(HexTopology.northEast);

      // Assert
      game.thenTheTilesAre({
        const HexCoord(2, -2): 4,
        const HexCoord(1, -1): 4,
        const HexCoord(0, 0): 8,
      });
    });

    test('should_not_fuse_the_produced_4_with_the_4_at_the_front_when_the_diagonal_slides', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerSlides(HexTopology.northEast);

      // Assert: only the two 2s fuse (RN-HM-42)
      game.thenTheMergesAre(const [(HexCoord(1, -1), 4)]);
    });
  });

  group('E-HM-4', () {
    HexaMergeTestApi<HexCoord> example() => HexaMergeTestApi.onHexagons()
        .givenTheGame(MergeStateMother.exampleHm4());

    test(
      'should_not_be_a_move_when_every_tile_is_already_against_the_east_border',
      () {
        // Arrange
        final game = example();

        // Act
        game.whenThePlayerChecks(HexTopology.east);

        // Assert
        game.thenTheSlideIsNotAMove();
      },
    );

    test('should_change_nothing_when_the_slide_east_is_played_anyway', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: no tile, no points, nothing (RN-HM-31)
      game
        ..thenTheSlideIsRejected()
        ..thenNothingChanged();
    });

    test('should_be_a_move_when_the_board_slides_west', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerChecks(HexTopology.west);

      // Assert
      game.thenTheSlideIsAMove();
    });
  });

  group('RN-HM-30', () {
    test(
      'should_list_the_six_directions_in_order_when_one_tile_is_in_the_middle',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons().givenTheGame(
          MergeStateMother.state(tiles: {const HexCoord(0, 0): 2}),
        );

        // Act
        game.whenTheValidMovesAreListed();

        // Assert
        game.thenTheValidSlidesAre(MergeStateMother.topology.directions);
      },
    );

    test('should_list_no_slide_when_the_board_is_empty', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.state(),
      );

      // Act
      game.whenTheValidMovesAreListed();

      // Assert
      game.thenTheValidSlidesAre(const []);
    });

    test(
      'should_not_be_a_move_when_the_direction_belongs_to_another_cell_shape',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons().givenTheGame(
          MergeStateMother.exampleHm1(),
        );

        // Act
        game.whenThePlayerChecks(FakeTopology.south);

        // Assert
        game.thenTheSlideIsNotAMove();
      },
    );
  });

  group('RN-HM-41', () {
    test(
      'should_keep_the_order_of_the_tiles_when_no_two_neighbors_are_equal',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons().givenTheGame(
          MergeStateMother.row([2, null, 4, null, 8]),
        );

        // Act
        game.whenThePlayerSlides(HexTopology.west);

        // Assert
        game.thenTheTilesAre({
          const HexCoord(-2, 0): 2,
          const HexCoord(-1, 0): 4,
          const HexCoord(0, 0): 8,
        });
      },
    );
  });

  group('RN-HM-52', () {
    test('should_go_on_when_the_slide_leaves_a_move', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm1(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheGameGoesOn();
    });
  });
}
