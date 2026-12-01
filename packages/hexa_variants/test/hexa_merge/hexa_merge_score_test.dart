import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// Fusing equal tiles and scoring them (HM-02): RN-HM-41, 42, 60 and 61,
/// with the example E-HM-2 and the points of E-HM-1 and E-HM-3.
void main() {
  /// The row `r = 0` after sliding east, from west to east.
  HexaMergeTestApi<HexCoord> row(List<int?> values) =>
      HexaMergeTestApi.onHexagons().givenTheGame(MergeStateMother.row(values));

  group('E-HM-2', () {
    test('should_fuse_the_two_at_the_front_when_three_equal_tiles_slide', () {
      // Arrange: . 2 2 2 .
      final game = row([null, 2, 2, 2, null]);

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: . . . 2 4
      game
        ..thenTheTilesAre({const HexCoord(1, 0): 2, const HexCoord(2, 0): 4})
        ..thenTheScoreIs(4);
    });

    test('should_fuse_two_pairs_apart_when_four_equal_tiles_slide', () {
      // Arrange: 2 2 2 2 .
      final game = row([2, 2, 2, 2, null]);

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: . . . 4 4, and the two 4s do not fuse again (RN-HM-42)
      game
        ..thenTheTilesAre({const HexCoord(1, 0): 4, const HexCoord(2, 0): 4})
        ..thenTheScoreIs(8);
    });

    test(
      'should_not_fuse_the_produced_4_with_the_4_ahead_when_the_row_slides',
      () {
        // Arrange: . 4 2 2 .
        final game = row([null, 4, 2, 2, null]);

        // Act
        game.whenThePlayerSlides(HexTopology.east);

        // Assert: . . . 4 4
        game
          ..thenTheTilesAre({const HexCoord(1, 0): 4, const HexCoord(2, 0): 4})
          ..thenTheScoreIs(4);
      },
    );
  });

  group('E-HM-1', () {
    test('should_score_12_when_8_and_4_are_produced', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm1(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: 8 + 4 (RN-HM-60)
      game.thenTheScoreIs(12);
    });
  });

  group('E-HM-3', () {
    test('should_score_4_when_only_the_two_2s_fuse', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm3(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.northEast);

      // Assert
      game.thenTheScoreIs(4);
    });
  });

  group('RN-HM-60', () {
    test('should_add_the_points_to_the_score_when_the_game_had_points', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.row([null, null, null, 16, 16], score: 100),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.west);

      // Assert: 100 + the 32 produced
      game.thenTheScoreIs(132);
    });

    test('should_keep_the_score_when_the_tiles_only_move', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.row([2, null, 4, null, 8]),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheScoreIs(0);
    });
  });
}
