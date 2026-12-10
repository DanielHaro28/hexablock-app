import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/game_pause_driver.dart';
import '../../../support/hexa_merge_screen_driver.dart';
import '../../../support/hexa_sort_screen_driver.dart';

/// Pausing a game and leaving it on the game screen (NAV-04): the pause
/// sheet, the confirmation that keeps the record, the Back button and the
/// automatic pause (D-215, D-216, D-217).
void main() {
  /// Hexa Merge open on a game with [score] points and a record of
  /// [record], and the driver that pauses it.
  Future<(HexaMergeScreenDriver, GamePauseDriver)> merge(
    WidgetTester tester, {
    int score = 3420,
    int record = 12850,
    String language = 'es',
    bool recordFails = false,
    bool recordUnreadable = false,
    bool newGamesFail = false,
  }) async {
    final game = HexaMergeScreenDriver(tester)
        .givenTheGame(MergeStateMother.row([null, null, 2, 2, 4], score: score))
        .givenTheRecord(record)
        .givenTheLanguage(language);
    if (recordFails) game.givenTheRecordCannotBeSaved();
    if (recordUnreadable) game.givenTheRecordCannotBeRead();
    if (newGamesFail) game.givenNewGamesCannotStart();
    await game.givenTheScreenIsOpen();
    return (game, GamePauseDriver(tester));
  }

  /// Hexa Merge paused, with the sound effects and the music as given.
  Future<(HexaMergeScreenDriver, GamePauseDriver)> pausedWithSounds(
    WidgetTester tester, {
    bool effectsOn = true,
    bool musicOn = false,
    String language = 'es',
  }) async {
    final game = HexaMergeScreenDriver(tester)
        .givenTheGame(MergeStateMother.row([null, null, 2, 2, 4], score: 8))
        .givenTheSounds(effectsOn: effectsOn, musicOn: musicOn)
        .givenTheLanguage(language);
    await game.givenTheScreenIsOpen();
    final pause = await GamePauseDriver(tester).givenTheGameIsPaused();
    return (game, pause);
  }

  group('RN-COM-111 · D-215', () {
    testWidgets('should_show_what_sounds_are_on_when_the_game_is_paused', (
      tester,
    ) async {
      // Arrange
      final game = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.row([null, null, 2, 2, 4], score: 8))
          .givenTheSounds(effectsOn: true, musicOn: false)
          .givenTheLanguage('es');
      await game.givenTheScreenIsOpen();
      final pause = GamePauseDriver(tester);

      // Act
      await pause.whenThePlayerPauses();

      // Assert
      pause
        ..thenTheSoundSwitchesAre(sound: true, music: false)
        ..thenItShows(['Sonido', 'Música']);
    });

    testWidgets('should_turn_off_only_the_effects_when_sound_is_tapped', (
      tester,
    ) async {
      // Arrange
      final (game, pause) = await pausedWithSounds(tester, musicOn: true);

      // Act
      await pause.whenThePlayerTapsSound();

      // Assert
      game.thenTheKeptSoundsAre(effectsOn: false, musicOn: true);
      pause
        ..thenTheSoundSwitchesAre(sound: false, music: true)
        ..thenThePauseSheetIsShown();
    });

    testWidgets('should_turn_on_only_the_music_when_music_is_tapped', (
      tester,
    ) async {
      // Arrange
      final (game, pause) = await pausedWithSounds(tester);

      // Act
      await pause.whenThePlayerTapsMusic();

      // Assert
      game.thenTheKeptSoundsAre(effectsOn: true, musicOn: true);
      pause.thenTheSoundSwitchesAre(sound: true, music: true);
    });

    testWidgets('should_say_so_when_the_choice_cannot_be_saved', (
      tester,
    ) async {
      // Arrange
      final (game, pause) = await pausedWithSounds(tester);
      game.givenTheSettingsCannotBeSaved();

      // Act
      await pause.whenThePlayerTapsMusic();

      // Assert
      pause
        ..thenTheSoundSwitchesAre(sound: true, music: false)
        ..thenItShows(['No pudimos guardar el cambio. Prueba de nuevo.']);
    });

    testWidgets('should_name_the_switches_in_english_on_an_english_device', (
      tester,
    ) async {
      // Arrange and Act
      final (_, pause) = await pausedWithSounds(tester, language: 'en');

      // Assert
      pause.thenItShows(['Sound', 'Music']);
    });

    testWidgets('should_fit_when_the_screen_is_360_by_640', (tester) async {
      // Arrange
      final screen = GamePauseDriver(tester)
          .givenAScreenOf(const Size(360, 640));

      // Act
      await pausedWithSounds(tester);

      // Assert
      screen.thenNothingOverflows();
    });

    testWidgets('should_leave_them_out_of_the_confirmation_to_leave', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await pausedWithSounds(tester);

      // Act
      await pause.whenThePlayerGoesToTheMenu();

      // Assert
      pause
        ..thenItAsksToLeave()
        ..thenThereAreNoSoundSwitches();
    });
  });

  group('RN-COM-31', () {
    testWidgets('should_show_the_pause_sheet_when_the_player_pauses', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);

      // Act
      await pause.whenThePlayerPauses();

      // Assert
      pause
        ..thenThePauseSheetIsShown()
        ..thenItShows([
          'Partida en pausa',
          'Tómate tu tiempo, aquí te esperamos.',
          'Continuar',
          'Nueva partida',
          'Volver al menú',
        ]);
    });

    testWidgets(
      'should_show_the_texts_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final (_, pause) = await merge(tester, language: 'en');

        // Act
        await pause.whenThePlayerPauses();

        // Assert
        pause.thenItShows([
          'Game paused',
          "Take your time, we'll be right here.",
          'Continue',
          'New game',
          'Back to menu',
        ]);
      },
    );

    testWidgets('should_go_back_to_the_game_when_the_player_continues', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerContinues();

      // Assert
      pause.thenNoSheetIsShown();
    });

    testWidgets('should_continue_when_the_player_taps_outside_the_sheet', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerTapsOutsideTheSheet();

      // Assert
      pause.thenNoSheetIsShown();
    });

    testWidgets('should_start_another_game_when_the_player_restarts', (
      tester,
    ) async {
      // Arrange: a swipe changed the board of the game.
      final (game, pause) = await merge(tester);
      await game.givenThePlayerSwiped(degrees: 0);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerRestarts();

      // Assert: the board is the one the game starts with.
      pause.thenNoSheetIsShown();
      game.thenTheBoardIsUnchanged();
    });
  });

  group('D-215 · 360 dp', () {
    for (final language in ['es', 'en']) {
      testWidgets('should_fit_when_the_screen_is_360_wide_in_$language', (
        tester,
      ) async {
        // Arrange
        GamePauseDriver(tester).givenAScreenOf(const Size(360, 640));
        final (_, pause) = await merge(tester, language: language);
        await pause.givenTheGameIsPaused();

        // Act
        await pause.whenThePlayerGoesToTheMenu();

        // Assert
        pause
          ..thenItAsksToLeave()
          ..thenNothingOverflows();
      });
    }
  });

  group('RN-COM-30', () {
    testWidgets('should_offer_no_pause_when_the_game_is_won', (tester) async {
      // Arrange
      final game = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.aboutToWin());
      final pause = GamePauseDriver(tester);

      // Act
      await game.whenThePlayerSwipes(degrees: 0);

      // Assert
      pause.thenThereIsNoPauseButton();
    });
  });

  group('D-220', () {
    testWidgets(
      'should_keep_the_saved_game_and_the_record_when_back_is_pressed_on_the_victory',
      (tester) async {
        // Arrange
        final game = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.aboutToWin())
            .givenTheRecord(100)
            .givenTheGameIsSaved();
        await game.givenTheScreenIsOpen();
        await game.givenThePlayerSwiped(degrees: 0);
        final pause = GamePauseDriver(tester);

        // Act
        await pause.whenThePlayerPressesBack();

        // Assert
        pause.thenThePlayerIsAtTheMenu();
        game
          ..thenTheGameIsStillSaved()
          ..thenTheSavedRecordIs(100);
      },
    );
  });

  group('RN-COM-24', () {
    testWidgets('should_ignore_a_swipe_when_the_game_is_paused', (
      tester,
    ) async {
      // Arrange
      final (game, pause) = await merge(tester);
      await pause.givenTheGameIsPaused();

      // Act
      await game.whenThePlayerSwipes(degrees: 0);

      // Assert
      game.thenTheBoardIsUnchanged();
    });
  });

  group('RN-COM-32', () {
    testWidgets('should_pause_when_the_app_goes_to_the_background', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);

      // Act
      await pause.whenTheAppGoesToTheBackground();

      // Assert
      pause.thenThePauseSheetIsShown();
    });
  });

  group('D-217', () {
    testWidgets('should_pause_when_back_is_pressed_during_the_game', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);

      // Act
      await pause.whenThePlayerPressesBack();

      // Assert
      pause
        ..thenThePauseSheetIsShown()
        ..thenThePlayerIsStillInTheGame();
    });

    testWidgets('should_continue_when_back_is_pressed_in_pause', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerPressesBack();

      // Assert
      pause
        ..thenNoSheetIsShown()
        ..thenThePlayerIsStillInTheGame();
    });
  });

  group('RN-HM-70', () {
    testWidgets('should_say_the_record_stays_when_the_score_is_lower', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerGoesToTheMenu();

      // Assert
      pause
        ..thenItAsksToLeave()
        ..thenItShows([
          '¿Salir de la partida?',
          'La partida termina aquí. Tu puntaje (3\u00A0420) no supera tu '
              'récord (12\u00A0850).',
          'Seguir jugando',
          'Salir',
        ]);
    });

    testWidgets('should_announce_a_new_record_when_the_score_is_higher', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester, score: 5210, record: 4096);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerGoesToTheMenu();

      // Assert
      pause.thenItShows([
        'La partida termina aquí. ¡5\u00A0210 será tu nuevo récord!',
      ]);
    });

    testWidgets('should_save_the_record_and_leave_when_confirmed', (
      tester,
    ) async {
      // Arrange
      final (game, pause) = await merge(tester, score: 5210, record: 4096);
      await pause.givenThePlayerAskedForTheMenu();

      // Act
      await pause.whenThePlayerLeaves();

      // Assert
      pause.thenThePlayerIsAtTheMenu();
      game.thenTheSavedRecordIs(5210);
    });

    testWidgets('should_go_on_playing_when_the_player_chooses_to', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);
      await pause.givenThePlayerAskedForTheMenu();

      // Act
      await pause.whenThePlayerChoosesToKeepPlaying();

      // Assert
      pause
        ..thenNoSheetIsShown()
        ..thenThePlayerIsStillInTheGame();
    });
  });

  group('D-257', () {
    testWidgets('should_say_so_and_stay_when_the_game_cannot_restart', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester, newGamesFail: true);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerRestarts();

      // Assert
      pause
        ..thenThePauseSheetIsShown()
        ..thenItShows(['No pudimos empezar de nuevo. Sigues en esta partida.']);
    });
  });

  group('D-258', () {
    testWidgets('should_compare_nothing_when_the_record_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester, recordUnreadable: true);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerGoesToTheMenu();

      // Assert
      pause.thenItShows(['La partida termina aquí. Tu puntaje: 3\u00A0420.']);
    });

    testWidgets('should_hide_the_record_when_it_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final game = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.row([null, null, 2, 2, 4], score: 8))
          .givenTheRecord(4096)
          .givenTheRecordCannotBeRead();

      // Act
      await game.whenTheScreenOpens();

      // Assert
      game.thenThereIsNoRecordMarker();
    });
  });

  group('D-216', () {
    testWidgets('should_warn_and_stay_when_the_record_cannot_be_saved', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(
        tester,
        score: 5210,
        record: 4096,
        recordFails: true,
      );
      await pause.givenThePlayerAskedForTheMenu();

      // Act
      await pause.whenThePlayerLeaves();

      // Assert
      pause
        ..thenItAsksToLeave()
        ..thenItShows([
          'No pudimos guardar tu récord. Si sales de nuevo, se perderá.',
        ]);
    });

    testWidgets('should_leave_without_asking_when_the_game_has_levels', (
      tester,
    ) async {
      // Arrange
      final game = HexaSortScreenDriver(tester).givenTheLanguage('es');
      await game.givenTheLevelIsOpen('sort-hex-007');
      final pause = GamePauseDriver(tester);
      await pause.givenTheGameIsPaused();

      // Act
      await pause.whenThePlayerGoesToTheMenu();

      // Assert
      pause.thenThePlayerIsAtTheMenu();
    });
  });

  group('D-216 · again', () {
    testWidgets('should_leave_when_asked_again_after_the_warning', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(
        tester,
        score: 5210,
        record: 4096,
        recordFails: true,
      );
      await pause.givenThePlayerAskedForTheMenu();
      await pause.givenThePlayerWasWarned();

      // Act
      await pause.whenThePlayerLeaves();

      // Assert
      pause.thenThePlayerIsAtTheMenu();
    });
  });

  group('D-217 · confirmation', () {
    testWidgets('should_continue_when_back_is_pressed_in_the_confirmation', (
      tester,
    ) async {
      // Arrange
      final (_, pause) = await merge(tester);
      await pause.givenThePlayerAskedForTheMenu();

      // Act
      await pause.whenThePlayerPressesBack();

      // Assert
      pause
        ..thenNoSheetIsShown()
        ..thenThePlayerIsStillInTheGame();
    });
  });

  group('D-215', () {
    testWidgets('should_offer_to_restart_the_level_when_it_has_levels', (
      tester,
    ) async {
      // Arrange
      final game = HexaSortScreenDriver(tester).givenTheLanguage('es');
      await game.givenTheLevelIsOpen('sort-hex-007');
      final pause = GamePauseDriver(tester);

      // Act
      await pause.whenThePlayerPauses();

      // Assert
      pause.thenItShows(['Reiniciar nivel']);
    });
  });
}
