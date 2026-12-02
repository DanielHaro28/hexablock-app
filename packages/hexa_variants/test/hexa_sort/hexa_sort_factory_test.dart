import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

void main() {
  final center = const HexCoord(0, 0);
  final grr = ColorStackMother.of('GRR');

  group('D-116', () {
    // A seed other than the level's: the game is replayed from the one it
    // records (D-187).
    checkVariantFamilyContract(
      HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]).variant,
      NewGameOptions(seed: 77, levelId: SortLevelMother.id),
      usesChance: true,
      levelBased: true,
    );
  });

  group('D-116, RNF-04', () {
    checkVariantFamilyContract(
      HexaSortTestApi.onTwoCellTypes().givenTheCatalog([
        SortLevelMother.onTwoCellTypes(),
      ]).variant,
      NewGameOptions(seed: 77, levelId: SortLevelMother.id),
      usesChance: true,
      levelBased: true,
    );
  });

  group('RN-HS-72', () {
    test('should_show_the_goals_of_the_level_when_it_opens', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(goals: 5),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game.thenTheGoalsAre(met: 0, of: 5);
    });

    test('should_show_the_board_of_the_level_when_it_opens', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(initialStacks: {center: grr}),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game
        ..thenTheBoardHasCells(19)
        ..thenTheBoardHasTheStack(center, grr)
        ..thenTheNumberOfEmptyCellsIs(18);
    });

    test('should_offer_the_first_stack_of_the_level_when_it_opens', () {
      // Arrange: the seed of E-HS-GEN gives red, red, blue, green.
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game.thenTheTrayOffers(ColorStackMother.of('RRBG'));
    });

    test('should_start_with_a_score_of_0_when_the_level_opens', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game.thenTheScoreIs(0);
    });

    test('should_start_with_no_moves_when_the_level_opens', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert: RN-HS-61, 71.
      game.thenTheMovesAre(0);
    });
  });

  group('RNF-04', () {
    test('should_open_the_level_when_the_cells_have_two_types', () {
      // Arrange: a level of topology `any` on another cell shape (D-25).
      final game = HexaSortTestApi.onTwoCellTypes().givenTheCatalog([
        SortLevelMother.onTwoCellTypes(goals: 3),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game
        ..thenTheBoardHasCells(16)
        ..thenTheGoalsAre(met: 0, of: 3)
        ..thenTheTrayOffers(ColorStackMother.of('RRBG'));
    });
  });

  group('RN-HS-21', () {
    test(
      'should_draw_from_the_seed_of_the_level_when_the_game_has_another',
      () {
        // Arrange: the level's seed decides the stacks, whatever seed the
        // game is started with.
        final game = HexaSortTestApi.onHexagons().givenTheCatalog([
          SortLevelMother.level(),
        ]);

        // Act
        game.whenTheLevelOpens(SortLevelMother.id, seed: 77);

        // Assert
        game
          ..thenTheTrayOffers(ColorStackMother.of('RRBG'))
          ..thenTheRecordedSeedIs(SortLevelMother.seed);
      },
    );
  });

  group('D-125', () {
    test('should_record_the_level_when_the_game_starts', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
        SortLevelMother.level(id: 'sort-any-002', goals: 2),
      ]);

      // Act
      game.whenTheLevelOpens('sort-any-002');

      // Assert
      game
        ..thenThePlayedLevelIs('sort-any-002')
        ..thenTheGoalsAre(met: 0, of: 2);
    });

    test('should_refuse_to_start_when_the_level_is_not_in_the_catalog', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenTheLevelOpens('sort-any-099');

      // Assert
      game.thenTheGameIsRefused();
    });

    test('should_reject_the_catalog_when_a_key_is_not_the_id_of_its_level', () {
      // Arrange: the progress would be kept under another id (RN-COM-74).
      final game = HexaSortTestApi.onHexagons().givenTheCatalogFilesALevelUnder(
        'sort-any-002',
        SortLevelMother.level(),
      );

      // Act
      game.whenTheVariantIsConfigured();

      // Assert
      game.thenTheConfigurationIsRejected();
    });

    test('should_refuse_to_start_when_no_level_is_given', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenAGameStartsWithoutALevel();

      // Assert
      game.thenTheGameIsRefused();
    });
  });

  group('D-165', () {
    test('should_continue_with_the_saved_level_when_the_catalog_changed', () {
      // Arrange: the level was saved with 1 goal and the catalog now has
      // a version with 4 (RN-COM-115).
      final game = HexaSortTestApi.onHexagons()
          .givenTheCatalog([SortLevelMother.level()])
          .givenASavedGameOfTheLevel(SortLevelMother.id)
          .givenTheCatalog([SortLevelMother.level(goals: 4)]);

      // Act
      game.whenTheSavedGameContinues();

      // Assert
      game
        ..thenTheGameIsPaused()
        ..thenTheGoalsAre(met: 0, of: 1);
    });
  });

  group('D-33', () {
    test('should_measure_no_time_when_the_level_opens', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game.thenTheGameIsNotTimed();
    });
  });

  group('RN-HS-80', () {
    test('should_have_no_undo_when_the_level_opens', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game.thenTheGameCannotBeUndone();
    });
  });
}
