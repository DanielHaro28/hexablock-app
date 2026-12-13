import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-124', () {
    test(
      'should_create_a_session_with_the_options_when_starting_anew',
      () async {
        // Arrange: the options name a level, so the game shows they arrived
        final game = GameUseCasesTestApi().givenTheLevels({
          'lvl-001': 3,
          'lvl-002': 5,
        });

        // Act
        await game.whenANewGameStarts(level: 'lvl-002');

        // Assert
        game
          ..thenTheGameIsAtLevel('lvl-002')
          ..thenTheGameIsBeingPlayed();
      },
    );
  });

  group('D-167', () {
    test(
      'should_return_level_not_found_when_the_level_is_no_longer_there',
      () async {
        // Arrange: the server withdrew the level after the list was shown.
        final game = GameUseCasesTestApi()
            .givenTheLevels({'lvl-001': 3, 'lvl-002': 5})
            .givenTheLevelIsNoLongerAvailable('lvl-002');

        // Act
        await game.whenANewGameStarts(level: 'lvl-002');

        // Assert
        game.thenTheLevelIsNotFound();
      },
    );

    test(
      'should_keep_the_saved_game_when_the_level_is_no_longer_there',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenTheLevels({'lvl-001': 3, 'lvl-002': 5})
            .givenTheCellIsTaken(0)
            .givenAnEarlierSavedGame()
            .givenTheLevelIsNoLongerAvailable('lvl-002');

        // Act
        await game.whenANewGameStarts(level: 'lvl-002');

        // Assert
        game.thenTheSavedGameIsTheEarlierOne();
      },
    );

    test('should_start_the_level_when_it_was_only_downloaded', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheLevels({'lvl-001': 3, 'lvl-002': 5})
          .givenTheLevelWasDownloaded('lvl-002');

      // Act
      await game.whenANewGameStarts(level: 'lvl-002');

      // Assert
      game.thenTheGameIsAtLevel('lvl-002');
    });
  });

  group('RN-COM-35', () {
    test('should_delete_the_saved_game_when_a_new_game_starts', () async {
      // Arrange: a game one move in was saved
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenAnEarlierSavedGame();

      // Act
      await game.whenANewGameStarts();

      // Assert
      game.thenThereIsNoSavedGame();
    });

    test(
      'should_keep_the_saved_game_when_the_new_game_cannot_be_created',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenTheCellIsTaken(0)
            .givenAnEarlierSavedGame()
            .givenNewGamesCannotBeCreated();

        // Act
        await game.whenANewGameStarts();

        // Assert
        game
          ..thenStartingFails()
          ..thenTheSavedGameIsTheEarlierOne();
      },
    );
  });

  group('RN-COM-34', () {
    test(
      'should_continue_the_saved_game_paused_when_asked_to_continue',
      () async {
        // Arrange: a game one move in was saved
        final game = GameUseCasesTestApi()
            .givenTheCellIsTaken(0)
            .givenAnEarlierSavedGame();

        // Act
        await game.whenTheSavedGameIsContinued();

        // Assert
        game
          ..thenTheGameGoesOnFromTheSavedOne()
          ..thenTheGameIsPaused();
      },
    );

    test(
      'should_return_a_rule_failure_when_there_is_no_game_to_continue',
      () async {
        // Arrange
        final game = GameUseCasesTestApi();

        // Act
        await game.whenTheSavedGameIsContinued();

        // Assert
        game.thenThereIsNoGameToContinue();
      },
    );
  });

  group('D-243', () {
    test(
      'should_find_no_game_to_continue_when_only_the_guest_saved_one',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenAnEarlierSavedGame()
            .givenAnAccountSignsIn();

        // Act
        await game.whenTheSavedGameIsContinued();

        // Assert
        game.thenThereIsNoGameToContinue();
      },
    );

    test(
      'should_find_no_game_to_continue_when_only_the_account_saved_one',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenAnAccountSignsIn()
            .givenAnEarlierSavedGame()
            .givenTheAccountSignsOut();

        // Act
        await game.whenTheSavedGameIsContinued();

        // Assert
        game.thenThereIsNoGameToContinue();
      },
    );

    test(
      'should_keep_the_game_of_the_guest_when_an_account_starts_a_new_one',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenAnEarlierSavedGame()
            .givenAnAccountSignsIn();

        // Act
        await game.whenANewGameStarts();

        // Assert
        game.thenTheGuestStillHasItsSavedGame();
      },
    );
  });

  group('T-32 · session lifecycle', () {
    test(
      'should_close_replaced_session_once_when_starting_a_new_game',
      () async {
        // Arrange
        final game = await GameUseCasesTestApi().givenANewGameStarted();

        // Act
        await game.whenANewGameStarts();

        // Assert
        game.thenThePreviousSessionWasClosedOnce();
      },
    );

    test(
      'should_close_late_session_once_when_disposed_before_start_finishes',
      () async {
        // Arrange
        final game = GameUseCasesTestApi().givenTheSessionDisposesMidStart();

        // Act
        await game.whenANewGameStarts();

        // Assert
        game.thenTheStartedSessionWasRejectedAndClosedOnce();
      },
    );

    test('should_keep_previous_session_and_owner_when_restart_fails', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenTheLevels({'lvl-001': 3, 'lvl-002': 5})
          .givenANewGameStarted(level: 'lvl-001');
      game.givenTheLevelIsNoLongerAvailable('lvl-002');

      // Act
      await game.whenANewGameStarts(level: 'lvl-002');

      // Assert
      game
        ..thenTheLevelIsNotFound()
        ..thenThePreviousSessionRemainsActive();
    });

    test('should_keep_earlier_saved_game_when_disposed_mid_start', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenAnEarlierSavedGame()
          .givenTheSessionDisposesMidStart();

      // Act
      await game.whenANewGameStarts();

      // Assert
      game
        ..thenTheStartedSessionWasRejectedAndClosedOnce()
        ..thenTheSavedGameIsTheEarlierOne();
    });

    test(
      'should_keep_earlier_saved_game_when_owner_changes_mid_start',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenTheLevels({'lvl-001': 3})
            .givenTheCellIsTaken(0)
            .givenAnEarlierSavedGame()
            .givenTheOwnerChangesMidStart();

        // Act
        await game.whenANewGameStarts(level: 'lvl-001');

        // Assert
        game.thenStartingFailedWithOwnerChanged();
      },
    );

    test('should_close_candidate_once_and_keep_previous_session_when_awaiting_payment_throws', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenAwaitingPaymentThrows()
          .givenANewGameStarted();

      // Act
      await game.whenANewGameStarts();

      // Assert
      game
        ..thenStartingThrewAndClosedDetachedSessionOnce()
        ..thenThePreviousSessionRemainsActive();
    });
  });

  group('RN-COM-75', () {
    test(
      'should_build_the_game_with_only_its_levels_when_the_device_keeps_others',
      () async {
        // Arrange: levels of the game's shape and of any shape, plus levels
        // of another shape and of another game (#369)
        final api = LevelStartGameTestApi()
            .givenTheBundledLevels([
              LevelMother.level(id: 'lvl-001', order: 1),
              LevelMother.level(id: 'sq-001', order: 1, shape: 'other-shape'),
            ])
            .givenTheDownloadedLevels([
              LevelMother.level(
                id: 'lvl-002',
                order: 2,
                shape: LevelDefinition.anyTopology,
              ),
              LevelMother.level(id: 'other-001', order: 1, game: 'other-game'),
            ]);
        addTearDown(api.dispose);

        // Act
        await api.whenStartingLevel('lvl-001');

        // Assert
        api
          ..thenTheFamilyReceivedOnly({'lvl-001', 'lvl-002'})
          ..thenCatalogWasHandedOffWithCount(2);
      },
    );
  });

  group('T-37 · RN-COM-72 · RN-COM-115', () {
    test('should_read_catalog_once_and_pass_same_version_to_family_when_starting_level', () async {
      // Arrange
      final api = LevelStartGameTestApi()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 1),
          ])
          .givenTheDownloadedLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 3),
          ]);
      addTearDown(api.dispose);

      // Act
      await api.whenStartingLevel('lvl-001');

      // Assert
      api
        ..thenEachSourceWasRead(1)
        ..thenTheFamilyReceivedLevel('lvl-001', version: 3)
        ..thenTheGameStartedOn('lvl-001');
    });

    test(
      'should_not_mix_catalogs_when_levels_update_between_read_and_start',
      () async {
        // Arrange
        final api = LevelStartGameTestApi()
            .givenTheBundledLevels([
              LevelMother.level(id: 'lvl-001', order: 1, version: 1),
            ])
            .givenTheDownloadedLevels([
              LevelMother.level(id: 'lvl-001', order: 1, version: 2),
            ])
            .givenAnUpdateAfterCatalogRead([
              LevelMother.level(id: 'lvl-001', order: 1, version: 9),
            ]);
        addTearDown(api.dispose);

        // Act
        await api.whenStartingLevel('lvl-001');

        // Assert
        api
          ..thenEachSourceWasRead(1)
          ..thenTheFamilyReceivedLevel('lvl-001', version: 2);
      },
    );

    test('should_preserve_saved_level_version_and_skip_catalog_read_when_continuing_saved_game', () async {
      // Arrange: catalog fails and uses width 3, yet saved game keeps width 4.
      final api = LevelStartGameTestApi()
          .givenASavedGameForLevel('lvl-001', width: 4)
          .givenTheCatalogFails();
      addTearDown(api.dispose);

      // Act
      await api.whenContinuingSavedGame();

      // Assert
      api
        ..thenEachSourceWasRead(0)
        ..thenTheGameStartedOn('lvl-001')
        ..thenTheBoardWidthIs(4);
    });

    test(
      'should_hand_off_loaded_catalog_once_when_starting_new_level_game',
      () async {
        // Arrange
        final api = LevelStartGameTestApi().givenTheBundledLevels([
          LevelMother.level(id: 'lvl-001', order: 1, version: 1),
          LevelMother.level(id: 'lvl-002', order: 2, version: 1),
        ]);
        addTearDown(api.dispose);

        // Act
        await api.whenStartingLevel('lvl-001');

        // Assert
        api
          ..thenEachSourceWasRead(1)
          ..thenCatalogWasHandedOffWithCount(2);
      },
    );

    test('should_clear_catalog_handoff_when_continuing_saved_game', () async {
      // Arrange
      final api = LevelStartGameTestApi().givenASavedGameForLevel(
        'lvl-001',
        width: 4,
      );
      addTearDown(api.dispose);

      // Act
      await api.whenContinuingSavedGame();

      // Assert
      api
        ..thenEachSourceWasRead(0)
        ..thenCatalogHandoffWasCleared();
    });

    test('should_keep_aop_aspects_when_starting_level_game', () async {
      // Arrange
      final api = LevelStartGameTestApi()
          .givenWrappedInAspects()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 1),
          ]);
      addTearDown(api.dispose);

      // Act
      await api.whenStartingLevel('lvl-001');

      // Assert
      api
        ..thenTheGameStartedOn('lvl-001')
        ..thenMetricsRecordedStart();
    });

    test(
      'should_convert_exception_and_log_under_aspects_when_catalog_fails',
      () async {
        // Arrange
        final api = LevelStartGameTestApi()
            .givenWrappedInAspects()
            .givenTheCatalogFails();
        addTearDown(api.dispose);

        // Act
        await api.whenStartingLevel('lvl-001');

        // Assert
        api.thenStartingFailedUnderAspects();
      },
    );
  });
}
