import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_how_to_play.dart';

import '../../../support/game_pause_driver.dart';
import '../../../support/hexa_merge_screen_driver.dart';
import '../../../support/how_to_play_driver.dart';

/// "How to play" (NAV-05, RF-08, D-257): the rules, how to win and how to
/// lose of each variant, from the game and from its pause.
void main() {
  /// Hexa Merge open on a game in progress, in [language].
  Future<(GamePauseDriver, HowToPlayDriver)> merge(
    WidgetTester tester,
    String language,
  ) async {
    final game = HexaMergeScreenDriver(tester)
        .givenTheGame(MergeStateMother.row([null, null, 2, 2, 4], score: 8))
        .givenTheLanguage(language);
    await game.givenTheScreenIsOpen();
    return (GamePauseDriver(tester), HowToPlayDriver(tester));
  }

  const headings = {
    'es': ['Cómo jugar', 'Reglas', 'Cómo ganas', 'Cómo pierdes'],
    'en': ['How to play', 'Rules', 'How you win', 'How you lose'],
  };
  const mergeRules = {'es': 'Desliza el tablero', 'en': 'Swipe the board'};

  group('NAV-05', () {
    for (final language in ['es', 'en']) {
      testWidgets('should_show_the_help_when_asked_in_a_game_in_$language', (
        tester,
      ) async {
        // Arrange
        final (_, help) = await merge(tester, language);

        // Act
        await help.whenThePlayerAsksForHelpInTheGame();

        // Assert
        help.thenTheHelpSays([...headings[language]!, mergeRules[language]!]);
      });

      testWidgets(
        'should_go_on_with_the_game_when_the_help_is_closed_in_$language',
        (tester) async {
          // Arrange
          final (pause, help) = await merge(tester, language);
          await help.givenTheHelpIsOpenFromTheGame();

          // Act
          await help.whenThePlayerClosesTheHelp();

          // Assert
          help.thenTheHelpIsClosed();
          pause
            ..thenNoSheetIsShown()
            ..thenThePlayerIsStillInTheGame();
        },
      );

      testWidgets('should_show_the_help_when_asked_in_the_pause_in_$language', (
        tester,
      ) async {
        // Arrange
        final (pause, help) = await merge(tester, language);
        await pause.givenTheGameIsPaused();

        // Act
        await help.whenThePlayerAsksForHelpInThePause();

        // Assert
        help.thenTheHelpSays([...headings[language]!, mergeRules[language]!]);
      });

      testWidgets(
        'should_return_to_the_pause_when_the_help_is_closed_in_$language',
        (tester) async {
          // Arrange
          final (pause, help) = await merge(tester, language);
          await pause.givenTheGameIsPaused();
          await help.givenTheHelpIsOpenFromThePause();

          // Act
          await help.whenThePlayerClosesTheHelp();

          // Assert
          help.thenTheHelpIsClosed();
          pause.thenThePauseSheetIsShown();
        },
      );
    }

    testWidgets('should_go_on_with_the_game_when_back_closes_the_help', (
      tester,
    ) async {
      // Arrange
      final (pause, help) = await merge(tester, 'es');
      await help.givenTheHelpIsOpenFromTheGame();

      // Act
      await pause.whenThePlayerPressesBack();

      // Assert
      help.thenTheHelpIsClosed();
      pause.thenNoSheetIsShown();
    });

    final variants = {
      'hexa_lines': (
        linesHowToPlay,
        es: ['Arrastra las piezas', 'No hay victoria', 'ninguna pieza'],
        en: ['Drag the pieces', 'There is no victory', 'no piece'],
      ),
      'hexa_fit': (
        fitHowToPlay,
        es: ['Cubre toda la figura', 'una estrella', 'No puedes perder'],
        en: ['Cover the whole shape', 'one star', "You can't lose"],
      ),
      'hexa_sort': (
        sortHowToPlay,
        es: ['10 o más fichas', 'todas las metas', 'el tablero se llena'],
        en: ['10 or more tiles', 'all the goals', 'the board fills up'],
      ),
      'hexa_merge': (
        mergeHowToPlay(target: 2048),
        es: ['Desliza el tablero', '2048', 'ningún deslizamiento'],
        en: ['Swipe the board', '2048', 'no swipe'],
      ),
    };

    for (final MapEntry(key: name, value: variant) in variants.entries) {
      for (final (language, says) in [('es', variant.es), ('en', variant.en)]) {
        testWidgets('should_explain_${name}_when_its_help_opens_in_$language', (
          tester,
        ) async {
          // Arrange
          final help = HowToPlayDriver(tester);

          // Act
          await help.whenTheHelpOpens(
            variant.$1,
            title: name,
            language: language,
          );

          // Assert
          help.thenTheHelpSays(says);
        });
      }
    }
  });
}
