import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_level_bubble.dart';

import '../../../support/level_json_mother.dart';
import '../../../support/level_select_screen_driver.dart';

const _done = HexaLevelBubbleState.done;
const _available = HexaLevelBubbleState.available;
const _locked = HexaLevelBubbleState.locked;

void main() {
  group('RN-HF-72', () {
    testWidgets(
      'should_show_the_stars_under_a_level_when_its_attempt_has_them',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsWereWonWith([2, 3]);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheStarsUnder(1, [true, true, false])
          ..thenTheStarsUnder(2, [true, true, true])
          ..thenThereAreNoStarsUnder(3)
          ..thenTheLevelIsReadAs(1, 'Nivel 1, completado, 2 de 3 estrellas');
      },
    );

    testWidgets('should_show_no_stars_when_the_game_gives_none', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheFirstLevelsAreCompleted(2);

      // Act
      await levels.whenThePlayerOpensHexaSort();

      // Assert
      levels.thenThereAreNoStarsUnder(1);
    });
  });

  group('HS-01', () {
    testWidgets(
      'should_show_fifteen_levels_with_only_the_first_open_when_nothing_was_played',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheLevelsAre([_available, for (var i = 0; i < 14; i++) _locked])
          ..thenTheLevelToPlayIs(1)
          ..thenTheChipsSay(['Nivel 0 de 15', 'Metas 1'])
          ..thenThePlayButtonSays('Jugar nivel 1')
          ..thenAbiDoesNotCelebrate();
      },
    );

    testWidgets(
      'should_show_the_goals_of_the_level_when_another_one_is_chosen',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(4);

        // Act
        await levels.whenThePlayerTapsTheLevel(2);

        // Assert
        levels
          ..thenTheLevelToPlayIs(2)
          ..thenTheChipsSay(['Nivel 4 de 15', 'Metas 2'])
          ..thenThePlayButtonSays('Jugar nivel 2');
      },
    );

    testWidgets('should_open_the_chosen_level_when_play_is_tapped', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheFirstLevelsAreCompleted(4)
        ..givenThePlayerTappedTheLevel(2);

      // Act
      await levels.whenThePlayerTapsPlay();

      // Assert
      levels.thenAGameIsOpenWithGoals('Metas 0/2');
    });

    testWidgets('should_open_one_game_when_play_is_tapped_twice_in_a_row', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester);

      // Act
      await levels.whenThePlayerTapsPlayTwiceInARow();

      // Assert
      levels.thenAGameIsOpenWithGoals('Metas 0/1');
    });

    testWidgets('should_go_back_home_when_back_is_tapped', (tester) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester);

      // Act
      await levels.whenThePlayerGoesBackHome();

      // Assert
      levels
        ..thenNoLevelIsShown()
        ..thenTheHomeIsShown();
    });

    testWidgets(
      'should_open_on_the_level_to_play_when_it_is_high_on_the_path',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(8);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheLevelToPlayIs(9)
          ..thenTheLevelIsInView(9);
      },
    );

    testWidgets(
      'should_open_at_the_bottom_when_the_first_level_is_the_one_to_play',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels.thenTheLevelIsInView(1);
      },
    );
  });

  group('RN-HS-72', () {
    testWidgets(
      'should_show_completed_available_and_locked_levels_when_some_are_completed',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(2);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheLevelsAre([
            _done,
            _done,
            _available,
            for (var i = 0; i < 12; i++) _locked,
          ])
          ..thenTheChipsSay(['Nivel 2 de 15', 'Metas 3'])
          ..thenThePlayButtonSays('Jugar nivel 3');
      },
    );

    testWidgets(
      'should_say_the_status_of_each_level_when_a_screen_reader_is_on',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(1);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheLevelIsReadAs(1, 'Nivel 1, completado')
          ..thenTheLevelIsReadAs(2, 'Nivel 2, disponible')
          ..thenTheLevelIsReadAs(3, 'Nivel 3, bloqueado');
      },
    );

    testWidgets('should_celebrate_when_every_level_is_completed', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheFirstLevelsAreCompleted(15);

      // Act
      await levels.whenThePlayerOpensHexaSort();

      // Assert
      levels
        ..thenTheLevelsAre([for (var i = 0; i < 15; i++) _done])
        ..thenTheChipsSay(['¡Todo completado!', 'Metas 16'])
        ..thenAbiCelebrates();
    });

    testWidgets('should_offer_to_play_again_when_every_level_is_completed', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheFirstLevelsAreCompleted(15);

      // Act
      await levels.whenThePlayerOpensHexaSort();

      // Assert
      levels.thenThePlayButtonSays('Volver a jugar');
    });
  });

  group('RN-COM-73', () {
    testWidgets(
      'should_say_which_level_opens_it_when_a_locked_level_is_tapped',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(2);

        // Act
        await levels.whenThePlayerTapsTheLevel(5);

        // Assert
        levels
          ..thenTheNoticeSays('Supera el nivel 4 para abrir este')
          ..thenTheLevelToPlayIs(3);
      },
    );

    testWidgets(
      'should_unlock_the_next_level_when_the_player_comes_back_from_a_won_one',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenThePlayerTappedPlay()
          ..givenTheLevelWasCompletedMeanwhile(1);

        // Act
        await levels.whenThePlayerLeavesTheGame();

        // Assert
        levels
          ..thenTheLevelToPlayIs(2)
          ..thenTheChipsSay(['Nivel 1 de 15', 'Metas 2']);
      },
    );
  });

  group('D-198', () {
    testWidgets(
      'should_still_show_the_notice_when_less_than_three_seconds_went_by',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenThePlayerTappedTheLevel(3);

        // Act
        await levels.whenTimeGoesBy(const Duration(seconds: 2));

        // Assert
        levels.thenTheNoticeSays('Supera el nivel 2 para abrir este');
      },
    );

    testWidgets('should_hide_the_notice_when_three_seconds_went_by', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenThePlayerTappedTheLevel(3);

      // Act
      await levels.whenTimeGoesBy(const Duration(seconds: 3));

      // Assert
      levels.thenThereIsNoNotice();
    });

    testWidgets('should_hide_the_notice_when_another_level_is_chosen', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheFirstLevelsAreCompleted(2)
        ..givenThePlayerTappedTheLevel(5);

      // Act
      await levels.whenThePlayerTapsTheLevel(1);

      // Assert
      levels
        ..thenThereIsNoNotice()
        ..thenTheLevelToPlayIs(1);
    });
  });

  group('D-197', () {
    testWidgets(
      'should_offer_to_go_back_when_the_chosen_level_is_no_longer_there',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(2)
          ..givenTheLevelIsWithdrawn(3);

        // Act
        await levels.whenThePlayerTapsPlay();

        // Assert
        levels.thenTheGameDidNotStartAndOffers('Volver a los niveles');
      },
    );

    testWidgets(
      'should_not_list_the_withdrawn_level_when_the_player_comes_back',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheFirstLevelsAreCompleted(2)
          ..givenTheLevelIsWithdrawn(3)
          ..givenThePlayerTappedPlay();

        // Act
        await levels.whenThePlayerGoesBackToTheLevels();

        // Assert
        levels.thenTheLevelIsNotListed(3);
      },
    );
  });

  group('LVL-01', () {
    testWidgets(
      'should_show_the_new_level_when_the_server_published_one_since_the_last_download',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheServerPublishes([LevelJsonMother.sortHex016()]);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheLevelsAre([_available, for (var i = 0; i < 14; i++) _locked])
          ..thenTheLevelIsListedAs('sort-hex-016', number: 16, state: _locked)
          ..thenTheChipsSay(['Nivel 0 de 16', 'Metas 1']);
      },
    );

    testWidgets('should_show_the_levels_it_has_when_there_is_no_connection', (
      tester,
    ) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheFirstLevelsAreCompleted(2);

      // Act
      await levels.whenThePlayerOpensHexaSort();

      // Assert
      levels
        ..thenTheLevelsAre([
          _done,
          _done,
          _available,
          for (var i = 0; i < 12; i++) _locked,
        ])
        ..thenTheChipsSay(['Nivel 2 de 15', 'Metas 3']);
    });

    testWidgets(
      'should_keep_only_the_levels_it_had_when_the_server_published_a_broken_one',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheServerPublishes([
            LevelJsonMother.sortHex016WithAStackOutsideTheBoard(),
          ]);

        // Act
        await levels.whenThePlayerOpensHexaSort();

        // Assert
        levels
          ..thenTheLevelIsNotThere('sort-hex-016')
          ..thenTheChipsSay(['Nivel 0 de 15', 'Metas 1']);
      },
    );
  });

  group('RNF-35', () {
    testWidgets('should_say_so_when_the_levels_cannot_be_read', (tester) async {
      // Arrange
      final levels = LevelSelectScreenDriver(tester)
        ..givenTheLevelsCannotBeRead();

      // Act
      await levels.whenThePlayerOpensHexaSort();

      // Assert
      levels
        ..thenTheMessageSays('No se pudieron cargar los niveles.')
        ..thenNoLevelIsShown();
    });

    testWidgets(
      'should_show_the_levels_when_the_player_retries_and_they_can_be_read',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheLevelsCannotBeRead()
          ..givenTheLevelsCanBeReadAgain();

        // Act
        await levels.whenThePlayerRetries();

        // Assert
        levels.thenTheLevelToPlayIs(1);
      },
    );
  });

  group('RNF-50', () {
    testWidgets(
      'should_show_the_texts_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final levels = LevelSelectScreenDriver(tester)
          ..givenTheDeviceLanguageIs('en');

        // Act
        await levels.whenThePlayerTapsTheLevel(2);

        // Assert
        levels
          ..thenTheChipsSay(['Level 0 of 15', 'Goals 1'])
          ..thenThePlayButtonSays('Play level 1')
          ..thenTheNoticeSays('Clear level 1 to open this one')
          ..thenTheLevelIsReadAs(2, 'Level 2, locked');
      },
    );
  });

  group('HS-01 · 360 dp', () {
    for (final code in const ['es', 'en']) {
      testWidgets(
        'should_fit_without_overflow_when_the_screen_is_360_wide_in_$code',
        (tester) async {
          // Arrange
          final levels = LevelSelectScreenDriver(tester)
            ..givenTheDeviceLanguageIs(code)
            ..givenAScreenOf(const Size(360, 640))
            ..givenTheFirstLevelsAreCompleted(15);

          // Act
          await levels.whenThePlayerOpensHexaSort();

          // Assert
          levels.thenEveryLevelFitsTheWidth();
        },
      );
    }
  });
}
