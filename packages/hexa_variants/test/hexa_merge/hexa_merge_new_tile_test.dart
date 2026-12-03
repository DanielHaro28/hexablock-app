import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// The new tile and the new game (HM-03): RN-HM-11, 20 to 22 and 61,
/// RN-COM-41 and 45, with the example E-HM-6 and the contract of the
/// factory (D-116).
void main() {
  group('D-116', () {
    checkVariantFamilyContract(
      HexaMergeTestApi.onHexagons().variant,
      NewGameOptions(seed: 42),
      usesChance: true,
      levelBased: false,
    );
  });

  group('E-HM-6', () {
    test('should_put_a_4_on_2_0_and_a_2_on_1_0_when_the_seed_is_12345', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons();

      // Act
      game.whenANewGameStarts(seed: 12345);

      // Assert
      game.thenTheBoardIs({const HexCoord(2, 0): 4, const HexCoord(1, 0): 2});
    });

    test('should_record_the_seed_when_the_game_starts', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons();

      // Act
      game.whenANewGameStarts(seed: 12345);

      // Assert: the game can be replayed from it (RN-COM-45)
      game
        ..thenTheSeedIs(12345)
        ..thenTheScoreIs(0);
    });
  });

  group('RN-HM-11', () {
    test('should_start_with_2_tiles_when_the_game_is_new', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons();

      // Act
      game.whenANewGameStarts();

      // Assert
      game.thenTheNumberOfTilesIs(2);
    });

    test('should_start_with_2_tiles_when_the_board_is_of_squares', () {
      // Arrange
      final game = HexaMergeTestApi.onSquares();

      // Act
      game.whenANewGameStarts();

      // Assert: the rule of the new tile works on any cell shape (RNF-04)
      game.thenTheNumberOfTilesIs(2);
    });
  });

  group('RN-HM-20', () {
    test('should_add_one_tile_on_an_empty_cell_when_the_slide_is_valid', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm1(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: 8 and 4 after the merges, plus the new tile
      game
        ..thenOneNewTileAppeared()
        ..thenTheNumberOfTilesIs(3);
    });

    test('should_draw_the_new_tile_from_the_game_generator_when_the_slide_is_valid', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm1(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheGeneratorMoved();
    });
  });

  group('RN-HM-21', () {
    test('should_add_a_2_when_a_4_never_comes', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheChanceOfAFour(0)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenOneNewTileAppeared(value: 2);
    });

    test('should_add_a_4_when_a_4_always_comes', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheChanceOfAFour(100)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenOneNewTileAppeared(value: 4);
    });

    test(
      'should_reject_the_configuration_when_the_chance_is_not_a_percentage',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons().givenTheChanceOfAFour(101);

        // Act
        game.whenTheVariantIsConfigured();

        // Assert
        game.thenTheConfigurationIsRejected();
      },
    );
  });

  group('RN-HM-22', () {
    test('should_start_the_same_game_when_the_seed_is_the_same', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons();

      // Act
      game.whenTwoGamesStartWithTheSeed(2026);

      // Assert
      game.thenBothGamesAreTheSame();
    });

    test('should_end_in_the_same_game_when_the_same_slides_are_played', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenANewGame(seed: 2026);

      // Act: every slide changes the board, whatever the two first tiles
      game.whenTheSameSlidesArePlayedTwice(const [
        HexTopology.west,
        HexTopology.east,
        HexTopology.west,
      ]);

      // Assert
      game.thenBothGamesAreTheSame();
    });
  });

  group('RN-HM-61', () {
    test('should_score_nothing_for_the_new_tile_when_the_tiles_only_move', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.row([2, null, 4, null, 8]),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game
        ..thenOneNewTileAppeared()
        ..thenTheScoreIs(0);
    });
  });

  group('RN-HM-10', () {
    test('should_reject_the_configuration_when_the_topology_does_not_know_the_board', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheBoard(
        ShapeSpec(FakeTopology.rectangle, [3, 3]),
      );

      // Act
      game.whenTheVariantIsConfigured();

      // Assert
      game.thenTheConfigurationIsRejected();
    });
  });

  group('RN-HM-11', () {
    test(
      'should_reject_the_configuration_when_the_board_has_no_room_for_2_tiles',
      () {
        // Arrange: a board of a single cell
        final game = HexaMergeTestApi.onSquares().givenTheBoard(
          ShapeSpec(FakeTopology.rectangle, [1, 1]),
        );

        // Act
        game.whenTheVariantIsConfigured();

        // Assert
        game.thenTheConfigurationIsRejected();
      },
    );
  });
}
