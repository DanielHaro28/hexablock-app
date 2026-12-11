import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// The powers of Hexa Merge (HM-06): the Hammer, the Swap and the Broom
/// (RN-HM-90 to 94), with E-HM-8, their limit (RN-POD-10) and the rescue
/// (RN-POD-20).
void main() {
  HexaMergeTestApi<HexCoord> merge() =>
      HexaMergeTestApi.onHexagons().givenThePowers();

  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const west = HexCoord(-1, 0);

  group('E-HM-8', () {
    test('should_take_every_2_away_without_points_or_a_new_tile_when_the_'
        'broom_is_used', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm8());

      // Act
      game.whenThePlayerUses(const MergeBroomMove());

      // Assert
      game
        ..thenTheBoardIs({
          east: 8,
          const HexCoord(0, -1): 16,
          const HexCoord(0, 1): 4,
        })
        ..thenTheScoreIs(40)
        ..thenNoNewTileAppeared()
        ..thenThePowerEventsAre([
          TilesSwept([const HexCoord(1, -1), west, center]),
        ]);
    });
  });

  group('RN-HM-90', () {
    test('should_count_one_power_and_keep_the_generator_when_a_power_is_'
        'used', () {
      // Arrange
      final given = MergeStateMother.exampleHm7();
      final game = merge().givenTheGame(given);

      // Act
      game.whenThePlayerUses(const MergeHammerMove(east));

      // Assert
      game
        ..thenThePowersUsedAre(1)
        ..thenTheScoreIs(12)
        ..thenNoNewTileAppeared()
        ..thenTheGeneratorIsTheGivenOne();
    });

    test('should_not_announce_the_victory_again_when_a_power_follows_it', () {
      // Arrange: the 2048 was announced at the end of the last turn
      final game = merge().givenTheGame(MergeStateMother.alreadyWon());

      // Act
      game.whenThePlayerUses(const MergeHammerMove(HexCoord(-2, 0)));

      // Assert
      game.thenTheGameGoesOn();
    });

    test('should_offer_the_hammer_the_swap_and_the_broom_when_the_bar_is_'
        'built', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePowersAreListed();

      // Assert
      game.thenThePowersAre(MergePowers.all);
    });
  });

  group('RN-HM-91', () {
    test('should_empty_the_cell_when_the_hammer_hits_a_tile', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerUses(const MergeHammerMove(east));

      // Assert
      game
        ..thenTheBoardIs({const HexCoord(2, 0): 8})
        ..thenThePowerEventsAre([const CellHammered(east)]);
    });

    test('should_break_the_stone_when_the_hammer_hits_it', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm9());

      // Act
      game.whenThePlayerUses(const MergeHammerMove(center));

      // Assert
      game.thenTheStonesAre(const {});
    });

    test('should_take_the_tile_asleep_away_when_the_hammer_hits_it', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(tiles: {center: 4}, asleep: {center: 2}),
      );

      // Act
      game.whenThePlayerUses(const MergeHammerMove(center));

      // Assert
      game
        ..thenTheBoardIs(const {})
        ..thenTheTilesAsleepAre(const {});
    });

    test('should_not_be_a_move_when_the_hammer_hits_an_empty_cell', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerChecksThePower(const MergeHammerMove(center));

      // Assert
      game.thenThePowerIsNotAMove();
    });

    test('should_not_be_a_move_when_the_hammer_hits_a_cell_off_the_board', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerChecksThePower(const MergeHammerMove(HexCoord(5, 5)));

      // Assert
      game.thenThePowerIsNotAMove();
    });
  });

  group('RN-HM-92', () {
    test('should_swap_the_tiles_when_they_have_different_values', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerUses(const MergeSwapMove(east, HexCoord(2, 0)));

      // Assert
      game
        ..thenTheBoardIs({east: 8, const HexCoord(2, 0): 4})
        ..thenThePowerEventsAre([const TilesSwapped(east, HexCoord(2, 0))]);
    });

    test('should_not_be_a_move_when_both_tiles_have_the_same_value', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm1());

      // Act
      game.whenThePlayerChecksThePower(
        const MergeSwapMove(HexCoord(-2, 0), center),
      );

      // Assert
      game.thenThePowerIsNotAMove();
    });

    test('should_not_be_a_move_when_a_tile_is_asleep', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(tiles: {center: 2, east: 4}, asleep: {east: 1}),
      );

      // Act
      game.whenThePlayerChecksThePower(const MergeSwapMove(center, east));

      // Assert
      game.thenThePowerIsNotAMove();
    });

    test('should_not_be_a_move_when_a_cell_has_no_tile', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerChecksThePower(const MergeSwapMove(east, center));

      // Assert
      game.thenThePowerIsNotAMove();
    });

    test('should_not_be_a_move_when_a_cell_is_off_the_board', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerChecksThePower(
        const MergeSwapMove(east, HexCoord(5, 5)),
      );

      // Assert
      game.thenThePowerIsNotAMove();
    });
  });

  group('RN-HM-93', () {
    test('should_take_a_2_asleep_away_when_the_broom_is_used', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(
          tiles: {center: 2, east: 4},
          asleep: {center: 3},
        ),
      );

      // Act
      game.whenThePlayerUses(const MergeBroomMove());

      // Assert
      game
        ..thenTheBoardIs({east: 4})
        ..thenTheTilesAsleepAre(const {});
    });

    test('should_not_be_a_move_when_the_board_has_no_2', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenThePlayerChecksThePower(const MergeBroomMove());

      // Assert
      game.thenThePowerIsNotAMove();
    });
  });

  group('RN-HM-94', () {
    test('should_take_the_power_back_but_not_its_use_when_the_player_'
        'undoes_it', () {
      // Arrange
      final game = merge()
          .givenTheGameIsUnderway(MergeStateMother.exampleHm7())
          .givenTheEngineHasUsed(const MergeHammerMove(east));

      // Act
      game.whenThePlayerUndoes();

      // Assert
      game.thenTheGameIsTheGivenOneWithPowersUsed(1);
    });
  });

  group('RN-POD-10', () {
    test('should_not_be_a_move_when_the_game_used_all_its_powers', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(tiles: {center: 2}, powersUsed: 3),
      );

      // Act
      game.whenThePlayerChecksThePower(const MergeHammerMove(center));

      // Assert
      game.thenThePowerIsNotAMove();
    });

    test('should_not_be_a_move_when_the_game_has_no_powers', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm8(),
      );

      // Act
      game.whenThePlayerChecksThePower(const MergeBroomMove());

      // Assert
      game.thenThePowerIsNotAMove();
    });

    test('should_be_a_move_when_the_game_has_a_use_left', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(tiles: {center: 2}, powersUsed: 2),
      );

      // Act
      game.whenThePlayerChecksThePower(const MergeBroomMove());

      // Assert
      game.thenThePowerIsAMove();
    });

    test('should_reject_the_configuration_when_the_limit_is_negative', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenThePowers(-1);

      // Act
      game.whenTheVariantIsConfigured();

      // Assert
      game.thenTheConfigurationIsRejected();
    });
  });

  group('RN-POD-20', () {
    test('should_offer_the_three_powers_when_the_full_board_has_a_2', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm5());

      // Act
      game.whenTheRescuePowersAreListed();

      // Assert
      game.thenTheRescuePowersAre(MergePowers.all);
    });

    test('should_offer_no_broom_when_the_board_has_no_2', () {
      // Arrange
      final game = merge().givenTheGame(MergeStateMother.exampleHm7());

      // Act
      game.whenTheRescuePowersAreListed();

      // Assert
      game.thenTheRescuePowersAre([MergePowers.hammer, MergePowers.swap]);
    });

    test('should_offer_no_swap_when_the_tiles_awake_have_one_value', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(tiles: {center: 4, east: 8}, asleep: {east: 1}),
      );

      // Act
      game.whenTheRescuePowersAreListed();

      // Assert
      game.thenTheRescuePowersAre([MergePowers.hammer]);
    });

    test('should_offer_the_hammer_when_only_a_stone_is_left', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(stones: {center}),
      );

      // Act
      game.whenTheRescuePowersAreListed();

      // Assert
      game.thenTheRescuePowersAre([MergePowers.hammer]);
    });

    test('should_offer_nothing_when_the_game_used_all_its_powers', () {
      // Arrange
      final game = merge().givenTheGame(
        MergeStateMother.state(tiles: {center: 2, east: 4}, powersUsed: 3),
      );

      // Act
      game.whenTheRescuePowersAreListed();

      // Assert
      game.thenTheRescuePowersAre(const []);
    });

    test('should_wait_for_a_rescue_instead_of_losing_when_the_slide_leaves_'
        'no_slide_and_a_power_is_left', () {
      // Arrange
      final game = merge().givenTheGameIsUnderway(
        MergeStateMother.oneSlideFromDefeatOnHexagons(),
      );

      // Act
      game.whenTheEngineSlides(HexTopology.east);

      // Assert
      game.thenTheGameIsInRescue();
    });

    test('should_play_again_when_the_hammer_rescues_the_game', () {
      // Arrange
      final game = merge()
          .givenTheGameIsUnderway(
            MergeStateMother.oneSlideFromDefeatOnHexagons(),
          )
          .givenTheEngineHasSlid(HexTopology.east);

      // Act
      game.whenTheEngineUses(const MergeHammerMove(center));

      // Assert
      game.thenThePlayerIsPlaying();
    });

    test('should_lose_when_the_slide_leaves_no_slide_and_no_power', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGameIsUnderway(
        MergeStateMother.oneSlideFromDefeatOnHexagons(),
      );

      // Act
      game.whenTheEngineSlides(HexTopology.east);

      // Assert
      game.thenTheGameIsOver();
    });
  });

  group('RN-POD-41', () {
    test('should_build_the_hammer_on_the_cell_when_a_cell_is_tapped', () {
      // Arrange
      final game = merge();

      // Act
      game.whenThePowerMoveIsBuilt('merge-hammer', center);

      // Assert
      game.thenTheMoveIs(const MergeHammerMove(center));
    });

    test('should_build_the_swap_of_both_cells_when_two_cells_are_tapped', () {
      // Arrange
      final game = merge();

      // Act
      game.whenThePowerMoveIsBuilt('merge-swap', (center, east));

      // Assert
      game.thenTheMoveIs(const MergeSwapMove(center, east));
    });

    test('should_build_the_broom_when_it_is_chosen_without_a_target', () {
      // Arrange
      final game = merge();

      // Act
      game.whenThePowerMoveIsBuilt('merge-broom', null);

      // Assert
      game.thenTheMoveIs(const MergeBroomMove());
    });

    test(
      'should_build_nothing_when_the_target_is_not_what_the_power_needs',
      () {
        // Arrange
        final game = merge();

        // Act
        game.whenThePowerMoveIsBuilt('merge-hammer', (center, east));

        // Assert
        game.thenNoMoveIsBuilt();
      },
    );

    test('should_build_nothing_when_the_power_is_not_of_hexa_merge', () {
      // Arrange
      final game = merge();

      // Act
      game.whenThePowerMoveIsBuilt('sort-hammer', center);

      // Assert
      game.thenNoMoveIsBuilt();
    });
  });
}
