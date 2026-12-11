import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// The modifiers of Hexa Merge (HM-07): the stone, the tile asleep and the
/// flower ×2 (RN-HM-100 to 103, RN-MOD-03, 04), with E-HM-9 and E-HM-10.
void main() {
  HexaMergeTestApi<HexCoord> merge() =>
      HexaMergeTestApi.onHexagons().givenTheModifiers();

  group('E-HM-9', () {
    test('should_not_merge_across_the_stone_when_the_row_slides_east', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm9());

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: the stone splits the row into two stretches
      game
        ..thenTheTilesAre({const HexCoord(-1, 0): 2, const HexCoord(2, 0): 2})
        ..thenTheMergesAre(const []);
    });
  });

  group('E-HM-10', () {
    test('should_score_16_and_use_the_flower_when_the_merge_lands_on_it', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm10());

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game
        ..thenTheMergesAre(const [(HexCoord(2, 0), 8)])
        ..thenTheScoreIs(16)
        ..thenTheFlowerIs(null)
        ..thenTheModifierEventsAre([const FlowerUsed(HexCoord(2, 0))]);
    });
  });

  group('RN-HM-101', () {
    test('should_leave_no_slide_when_the_only_empty_cell_is_a_stone', () {
      // Arrange: E-HM-5 has no two equal neighbors; its center is a stone
      final full = MergeStateMother.exampleHm5();
      final game = merge().givenTheGame(
        MergeStateMother.state(
          tiles: {
            for (final MapEntry(:key, :value) in full.board.contents.entries)
              if (key != const HexCoord(0, 0)) key: value.value,
          },
          stones: {const HexCoord(0, 0)},
        ),
      );

      // Act
      game.whenTheValidMovesAreListed();

      // Assert: no tile enters the stone, so the game is lost (RN-HM-52)
      game.thenTheValidSlidesAre(const []);
    });

    test('should_place_a_stone_when_a_256_was_reached_and_the_chance_hits', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheModifiers(
            MergeStateMother.modifiers(stoneChance: 100, sleepChance: 0),
          )
          .givenTheGame(MergeStateMother.row([256, null, null, 2, 2]));

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenAStoneAppearedOnAFreeCell();
    });

    test('should_place_no_more_stones_when_the_board_has_the_most', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheModifiers(
            MergeStateMother.modifiers(stoneChance: 100, sleepChance: 0),
          )
          .givenTheGame(
            MergeStateMother.state(
              tiles: {const HexCoord(-2, 0): 256, const HexCoord(1, 0): 2},
              stones: {const HexCoord(0, -2), const HexCoord(0, 2)},
            ),
          );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game
        ..thenTheStonesAre({const HexCoord(0, -2), const HexCoord(0, 2)})
        ..thenTheModifierEventsAre(const []);
    });
  });

  group('RN-HM-102', () {
    test('should_keep_the_tile_asleep_still_when_the_row_slides', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(
          tiles: {const HexCoord(-2, 0): 2, const HexCoord(0, 0): 2},
          asleep: {const HexCoord(0, 0): 3},
        ),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: the tile asleep acts as a stone and does not merge
      game
        ..thenTheTilesAre({const HexCoord(-1, 0): 2, const HexCoord(0, 0): 2})
        ..thenTheTilesAsleepAre({const HexCoord(0, 0): 2});
    });

    test('should_wake_the_tile_up_when_its_last_slide_is_played', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(
          tiles: {const HexCoord(-2, 0): 2, const HexCoord(0, 0): 4},
          asleep: {const HexCoord(0, 0): 1},
        ),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game
        ..thenTheTilesAsleepAre(const {})
        ..thenTheModifierEventsAre([const TileWokeUp(HexCoord(0, 0))]);
    });

    test('should_let_the_new_tile_sleep_3_slides_when_a_128_was_reached', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheModifiers(MergeStateMother.modifiers(sleepChance: 100))
          .givenTheGame(MergeStateMother.row([128, null, null, 2, 2]));

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheNewTileSleeps(3);
    });
  });

  group('RN-HM-103', () {
    test('should_place_the_flower_when_the_score_reaches_2000', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.row([null, null, null, 2, 2], score: 1996),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert: 1996 + 4 reaches the threshold
      game.thenTheFlowerAppearedOnAFreeCell();
    });

    test('should_keep_the_flower_when_a_tile_only_slides_onto_it', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(
          tiles: {const HexCoord(0, 0): 2},
          flower: const HexCoord(2, 0),
        ),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game
        ..thenTheFlowerIs(const HexCoord(2, 0))
        ..thenTheScoreIs(0);
    });
  });

  group('RN-MOD-03', () {
    test('should_play_the_same_game_when_no_threshold_was_reached', () {
      // Arrange
      final game = merge().givenANewGame(seed: 42);

      // Act
      game.whenTheSlidesArePlayedWithAndWithoutModifiers([
        HexTopology.east,
        HexTopology.west,
        HexTopology.east,
      ]);

      // Assert
      game.thenBothGamesAreTheSame();
    });

    test('should_draw_nothing_for_a_stone_when_no_cell_is_free', () {
      // Arrange: the slide frees one cell and the new tile fills it
      final game = HexaMergeTestApi.onHexagons()
          .givenTheModifiers(
            MergeStateMother.modifiers(stoneChance: 100, sleepFromTile: 4096),
          )
          .givenTheGame(MergeStateMother.oneSlideFromDefeatOnHexagons());

      // Act
      game.whenTheSlidesArePlayedWithAndWithoutModifiers([HexTopology.east]);

      // Assert (D-276)
      game.thenBothGamesAreTheSame();
    });
  });

  group('RN-MOD-04', () {
    test('should_bring_the_flower_back_when_the_merge_on_it_is_undone', () {
      // Arrange
      final game = merge()
          .givenTheGameIsUnderway(MergeStateMother.exampleHm10())
          .givenTheEngineHasSlid(HexTopology.east);

      // Act
      game.whenThePlayerUndoes();

      // Assert
      game.thenTheGameIsTheGivenOne();
    });
  });

  group('RN-HM-100 · configuration', () {
    // `MergeModifiers` is a value object, so it is built directly (D-176).
    for (final (name, build) in <(String, MergeModifiers Function())>[
      (
        'a_chance_above_100',
        () => MergeStateMother.modifiers(stoneChance: 101),
      ),
      ('a_negative_chance', () => MergeStateMother.modifiers(sleepChance: -1)),
      ('a_threshold_of_0', () => MergeStateMother.modifiers(stoneFromTile: 0)),
      ('no_slide_asleep', () => MergeStateMother.modifiers(sleepSlides: 0)),
      ('negative_stones', () => MergeStateMother.modifiers(maxStones: -1)),
      (
        'a_flower_that_does_not_multiply',
        () => MergeStateMother.modifiers(flowerMultiplier: 1),
      ),
    ]) {
      test('should_refuse_the_modifiers_when_they_have_$name', () {
        // Arrange, Act
        MergeModifiers configure() => build();

        // Assert
        expect(configure, throwsArgumentError);
      });
    }
  });
}
