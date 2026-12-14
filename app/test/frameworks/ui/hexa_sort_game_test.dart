import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_level_bubble.dart';

import '../../support/hexa_sort_screen_driver.dart';
import '../../support/level_json_mother.dart';

/// A Hexa Sort level opened the way the app opens it, with the app's own
/// dependencies and the levels it ships (HS-01), and played by tapping its
/// cells (HS-02).
///
/// The stacks of each level come from its seed; the ones below were
/// computed with `tools/reference-sim/levelkit.py` (`tray_sequence`).
void main() {
  group('RN-HS-105', () {
    testWidgets('should_hold_the_notice_until_after_the_goal_animation', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex901WithCoveredComb(),
          )
          .givenTheLevelIsOpen('sort-hex-901');

      // Act
      await app.whenThePlayerTapsAndAdvances(
        const HexCoord(1, -1),
        const Duration(milliseconds: 500),
      );

      // Assert: the goal is still clearing.
      app.thenItDoesNotShow('Panal abierto');
    });

    testWidgets('should_show_the_notice_when_the_goal_has_finished_clearing', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex901WithCoveredComb(),
          )
          .givenTheLevelIsOpen('sort-hex-901');

      // Act
      await app.whenThePlayerTapsAndAdvances(
        const HexCoord(1, -1),
        const Duration(milliseconds: 750),
      );

      // Assert
      app.thenItShows('Panal abierto');
    });

    testWidgets('should_keep_the_notice_readable_when_motion_is_reduced', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenReducedAnimations()
          .givenTheLanguage('en')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex901WithCoveredComb(),
          )
          .givenTheLevelIsOpen('sort-hex-901');

      // Act
      await app.whenThePlayerTapsAndAdvances(
        const HexCoord(1, -1),
        const Duration(milliseconds: 500),
      );

      // Assert
      app.thenItShows('Comb opened');
    });

    testWidgets(
      'should_show_covered_remaining_notice_when_covered_countdown_is_two',
      (tester) async {
        // Arrange
        final level = LevelJsonMother.sortHex901WithCoveredComb();
        (level['variant']! as Map<String, Object?>)['covered'] = [
          {
            'cell': [2, -1],
            'goals': 2,
          },
        ];
        final app = await HexaSortScreenDriver(tester)
            .givenReducedAnimations()
            .givenTheLanguage('en')
            .givenALevelDownloadedAfterTheAppStarted(level)
            .givenTheLevelIsOpen('sort-hex-901');

        // Act
        await app.whenThePlayerTapsAndAdvances(
          const HexCoord(1, -1),
          const Duration(milliseconds: 500),
        );

        // Assert
        app.thenItShows('Covered comb: 1 to go');
      },
    );

    for (final (goals, expected) in [
      (2, 'Wasp: 1 to go'),
      (1, 'The wasp flew away'),
    ]) {
      testWidgets(
        'should_show_wasp_notice_when_neighbor_goal_reduces_wasp_from_$goals',
        (tester) async {
          // Arrange
          final level = LevelJsonMother.sortHex901WithCoveredComb();
          final variant = level['variant']! as Map<String, Object?>;
          variant.remove('covered');
          final stacks = List<Object?>.from(
            variant['initialStacks']! as List<Object?>,
          );
          stacks.add({
            'cell': [2, -1],
            'stack': ['red'],
          });
          variant['initialStacks'] = stacks;
          variant['wasps'] = [
            {
              'cell': [2, -1],
              'goals': goals,
            },
          ];
          final app = await HexaSortScreenDriver(tester)
              .givenReducedAnimations()
              .givenTheLanguage('en')
              .givenALevelDownloadedAfterTheAppStarted(level)
              .givenTheLevelIsOpen('sort-hex-901');

          // Act
          await app.whenThePlayerTapsAndAdvances(
            const HexCoord(1, -1),
            const Duration(milliseconds: 500),
          );

          // Assert
          app.thenItShows(expected);
        },
      );
    }
  });

  group('PRG-01', () {
    testWidgets(
      'should_show_the_goals_the_moves_and_the_score_when_the_level_is_cleared',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenTheLanguage('es')
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex902OneGoal(),
            )
            .givenTheLevelIsOpen('sort-hex-902');

        // Act
        await app.whenThePlayerTaps(const HexCoord(1, -1));

        // Assert (RN-HS-61)
        app
          ..thenTheVictoryShows('Metas 1/1')
          ..thenTheVictoryShowsTheMovesAndTheScoreOfTheGame();
      },
    );

    testWidgets(
      'should_offer_the_next_level_and_to_repeat_it_when_the_level_is_cleared',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenTheLanguage('es')
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex902OneGoal(),
            )
            .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-902');

        // Act
        await app.whenThePlayerTaps(const HexCoord(1, -1));

        // Assert
        app
          ..thenTheVictoryOffers(['Siguiente nivel', 'Repetir nivel'])
          ..thenItShows('Volver al menú');
      },
    );

    testWidgets('should_offer_all_the_levels_when_the_levels_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelsCannotBeRead()
          .givenTheLevelIsOpenFromTheLevelSelection(
            'sort-hex-902',
            continueFromHome: true,
          );

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert: the next level is unknown (D-228)
      app.thenTheVictoryOffers(['Ver todos los niveles', 'Repetir nivel']);
    });

    testWidgets('should_open_the_next_level_when_the_player_taps_next_level', (
      tester,
    ) async {
      // Arrange: the level after sort-hex-902 (order 7) is sort-hex-008
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-902');
      await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

      // Act
      await app.whenThePlayerTapsNextLevel();

      // Assert: a new game of its 8 goals, straight away (D-228)
      app
        ..thenNoVictoryIsShown()
        ..thenTheGoalsRead('Metas 0/8')
        ..thenTheMovesRead(0);
    });

    testWidgets(
      'should_show_the_levels_up_to_date_when_the_player_comes_back_from_the_next_level',
      (tester) async {
        // Arrange: the last level, opened in place of the one before, and
        // won: its victory saved it while the level selection was below
        final app = await HexaSortScreenDriver(tester)
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex905BeforeTheLastOneGoal(),
            )
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex904LastOneGoal(),
            )
            .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-905');
        await app.givenThePlayerPlacedOn(const HexCoord(1, -1));
        await app.givenThePlayerTappedNextLevel();
        await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

        // Act
        await app.whenThePlayerTapsAllTheLevels();

        // Assert: the level selection read the levels again (D-197)
        app
          ..thenTheLevelSelectionIsShown()
          ..thenTheLevelIsListedAsCompleted('sort-hex-904');
      },
    );

    testWidgets(
      'should_offer_all_the_levels_instead_when_the_last_level_is_cleared',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenTheLanguage('es')
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex904LastOneGoal(),
            )
            .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-904');

        // Act
        await app.whenThePlayerTaps(const HexCoord(1, -1));

        // Assert
        app.thenTheVictoryOffers(['Ver todos los niveles', 'Repetir nivel']);
      },
    );

    testWidgets(
      'should_show_the_level_selection_when_the_player_taps_all_the_levels',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex904LastOneGoal(),
            )
            .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-904');
        await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

        // Act
        await app.whenThePlayerTapsAllTheLevels();

        // Assert
        app.thenTheLevelSelectionIsShown();
      },
    );

    testWidgets('should_start_the_level_again_when_the_player_repeats_it', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-902');
      await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

      // Act
      await app.whenThePlayerRepeatsTheLevel();

      // Assert
      app
        ..thenNoVictoryIsShown()
        ..thenTheGoalsRead('Metas 0/1')
        ..thenTheMovesRead(0);
    });

    testWidgets('should_show_the_home_when_the_player_goes_back_to_the_menu', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-902');
      await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

      // Act
      await app.whenThePlayerGoesBackToTheMenu();

      // Assert
      app.thenTheHomeIsShown();
    });

    testWidgets('should_say_the_actions_in_english_when_the_device_is', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('en')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-902');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert (RNF-50)
      app
        ..thenTheVictoryOffers(['Next level', 'Replay level'])
        ..thenItShows('Back to menu');
    });
  });

  group('RN-HS-71', () {
    testWidgets('should_show_the_saved_best_of_the_level_when_it_is_better', (
      tester,
    ) async {
      // Arrange: the same moves with more points (RN-HS-71)
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelWasCompletedIn('sort-hex-902', moves: 1, score: 12850)
          .givenTheLevelIsOpen('sort-hex-902');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert
      app.thenTheVictoryShows('Récord del nivel: 1 mov. · 12\u00A0850');
    });

    testWidgets(
      'should_show_this_game_as_the_best_when_the_level_is_first_completed',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenTheLanguage('en')
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex902OneGoal(),
            )
            .givenTheLevelIsOpen('sort-hex-902');

        // Act
        await app.whenThePlayerTaps(const HexCoord(1, -1));

        // Assert: the attempt just saved is the level's best.
        app.thenTheVictoryShows('Level best: 1 move · 104');
      },
    );
  });

  group('HS-01', () {
    testWidgets('should_show_the_goals_of_the_level_when_it_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester).givenTheLanguage('es');

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app.thenTheGoalsRead('Metas 0/8');
    });

    testWidgets('should_show_the_initial_stacks_when_the_level_has_them', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester);

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app
        ..thenTheCellHolds(const HexCoord(2, -2), ColorStackMother.of('GGYY'))
        ..thenTheCellHolds(const HexCoord(-1, -1), ColorStackMother.of('BBB'))
        ..thenTheNumberOfEmptyCellsIs(17);
    });

    testWidgets('should_offer_a_stack_of_the_palette_when_the_level_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester);

      // Act
      await app.whenThePlayerOpensTheLevel('sort-any-001');

      // Assert
      app.thenTheTrayOffersAStackOf([
        ColorStackMother.red,
        ColorStackMother.green,
        ColorStackMother.blue,
      ]);
    });

    testWidgets(
      'should_show_the_texts_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final app = HexaSortScreenDriver(tester).givenTheLanguage('en');

        // Act
        await app.whenThePlayerOpensTheLevel('sort-any-001');

        // Assert
        app
          ..thenItShows('Hexa Sort')
          ..thenItShows('SCORE')
          ..thenTheGoalsRead('Goals 0/1');
      },
    );
  });

  group('RN-HS-10', () {
    testWidgets(
      'should_show_an_empty_board_of_19_cells_when_the_level_has_no_board',
      (tester) async {
        // Arrange
        final app = HexaSortScreenDriver(tester);

        // Act
        await app.whenThePlayerOpensTheLevel('sort-any-001');

        // Assert
        app
          ..thenTheBoardHasCells(19)
          ..thenTheNumberOfEmptyCellsIs(19);
      },
    );
  });

  group('D-167', () {
    testWidgets(
      'should_say_the_level_is_no_longer_available_when_it_is_not_there',
      (tester) async {
        // Arrange: the app's Sort module checks the level in its repository
        // before the factory sees it.
        final app = HexaSortScreenDriver(tester).givenTheLanguage('es');

        // Act
        await app.whenThePlayerOpensTheLevel('sort-hex-999');

        // Assert
        app
          ..thenTheGameDidNotStart()
          ..thenItShows('Este nivel ya no está disponible.');
      },
    );
  });

  group('D-188', () {
    testWidgets(
      'should_play_a_level_downloaded_after_the_app_started_when_it_opens',
      (tester) async {
        // Arrange
        final app = HexaSortScreenDriver(tester)
            .givenTheLanguage('es')
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortAny001With('id', 'sort-any-901'),
            );

        // Act
        await app.whenThePlayerOpensTheLevel('sort-any-901');

        // Assert
        app
          ..thenTheBoardHasCells(19)
          ..thenTheGoalsRead('Metas 0/1');
      },
    );
  });

  group('RN-HS-30', () {
    testWidgets('should_place_the_stack_of_the_tray_when_a_cell_is_tapped', (
      tester,
    ) async {
      // Arrange: sort-any-001 offers BR first and BGR next.
      final app = await HexaSortScreenDriver(tester)
          .givenTheLevelIsOpen('sort-any-001');

      // Act
      await app.whenThePlayerTaps(const HexCoord(0, 0));

      // Assert
      app
        ..thenTheCellHolds(const HexCoord(0, 0), ColorStackMother.of('BR'))
        ..thenTheNumberOfEmptyCellsIs(18)
        ..thenTheTrayOffers(ColorStackMother.of('BGR'));
    });
  });

  group('E-HS-6', () {
    testWidgets('should_change_nothing_when_an_occupied_cell_is_tapped', (
      tester,
    ) async {
      // Arrange: sort-hex-007 has GGYY on (2,-2) and offers GGGYYY first.
      final app = await HexaSortScreenDriver(tester)
          .givenTheLevelIsOpen('sort-hex-007');

      // Act
      await app.whenThePlayerTaps(const HexCoord(2, -2));

      // Assert
      app
        ..thenTheCellHolds(const HexCoord(2, -2), ColorStackMother.of('GGYY'))
        ..thenTheNumberOfEmptyCellsIs(17)
        ..thenTheTrayOffers(ColorStackMother.of('GGGYYY'));
    });
  });

  group('RN-HS-45', () {
    testWidgets(
      'should_move_the_block_tile_by_tile_when_the_placed_stack_takes_it',
      (tester) async {
        // Arrange: sort-hex-007 has GGYY on (2,-2) and offers GGGYYY first;
        // on (1,-1) it takes the YY of (2,-2) (RN-HS-43).
        final app = await HexaSortScreenDriver(tester)
            .givenTheLevelIsOpen('sort-hex-007');

        // Act
        await app.whenThePlayerTapsAndWatchesTheCascade(const HexCoord(1, -1));

        // Assert
        app.thenTheBoardShowedInOrder([
          {const HexCoord(1, -1): null, const HexCoord(2, -2): _of('GGYY')},
          {
            const HexCoord(1, -1): _of('GGGYYY'),
            const HexCoord(2, -2): _of('GGYY'),
          },
          {
            const HexCoord(1, -1): _of('GGGYYY'),
            const HexCoord(2, -2): _of('GGY'),
          },
          {
            const HexCoord(1, -1): _of('GGGYYY'),
            const HexCoord(2, -2): _of('GG'),
          },
          {
            const HexCoord(1, -1): _of('GGGYYYY'),
            const HexCoord(2, -2): _of('GG'),
          },
          {
            const HexCoord(1, -1): _of('GGGYYYYY'),
            const HexCoord(2, -2): _of('GG'),
          },
        ]);
      },
    );

    testWidgets('should_show_the_placed_stack_at_once_when_no_block_moves', (
      tester,
    ) async {
      // Arrange: sort-any-001 offers BR first, on an empty board.
      final app = await HexaSortScreenDriver(tester)
          .givenTheLevelIsOpen('sort-any-001');

      // Act
      await app.whenThePlayerTapsAndWatchesTheCascade(const HexCoord(0, 0));

      // Assert
      app.thenTheBoardShowedInOrder([
        {const HexCoord(0, 0): null},
        {const HexCoord(0, 0): _of('BR')},
      ]);
    });

    testWidgets('should_show_each_transfer_in_order_when_the_cascade_has_two', (
      tester,
    ) async {
      // Arrange: after GGGYYY on (1,-1), sort-hex-007 offers BBYY; on (0,-1)
      // its YY goes to (1,-1) and then its BB to the BBB of (-1,-1).
      final opened = await HexaSortScreenDriver(tester)
          .givenTheLevelIsOpen('sort-hex-007');
      final app = await opened.givenThePlayerPlacedOn(const HexCoord(1, -1));

      // Act
      await app.whenThePlayerTapsAndWatchesTheCascade(const HexCoord(0, -1));

      // Assert
      app.thenTheBoardShowedInOrder([
        _frame(null, 'GGGYYYYY', 'BBB'),
        _frame('BBYY', 'GGGYYYYY', 'BBB'),
        _frame('BBY', 'GGGYYYYY', 'BBB'),
        _frame('BB', 'GGGYYYYY', 'BBB'),
        _frame('BB', 'GGGYYYYYY', 'BBB'),
        _frame('B', 'GGGYYYYYYY', 'BBB'),
        _frame(null, 'GGGYYYYYYY', 'BBB'),
        _frame(null, 'GGGYYYYYYY', 'BBBB'),
        _frame(null, 'GGGYYYYYYY', 'BBBBB'),
      ]);
    });

    testWidgets('should_ignore_a_tap_when_the_cascade_is_still_playing', (
      tester,
    ) async {
      // Arrange: sort-hex-007 offers GGGYYY first and BBYY next.
      final app = await HexaSortScreenDriver(tester)
          .givenTheLevelIsOpen('sort-hex-007');

      // Act
      await app.whenThePlayerTapsAgainDuringTheCascade(
        const HexCoord(1, -1),
        const HexCoord(0, 0),
      );

      // Assert
      app
        ..thenTheCellIsEmpty(const HexCoord(0, 0))
        ..thenTheTrayOffers(_of('BBYY'));
    });
  });

  group('RN-HS-50', () {
    testWidgets(
      'should_remove_the_block_after_its_last_tile_when_it_reaches_10',
      (tester) async {
        // Arrange: sort-hex-007 offers GGGYYY first; on (1,-1) its YYY go
        // to the 7 yellows of (2,-2), the 10 leave the board and the green
        // left on (2,-2) joins (1,-1) (RN-HS-51).
        final app = await HexaSortScreenDriver(tester)
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex901SevenYellows(),
            )
            .givenTheLevelIsOpen('sort-hex-901');

        // Act
        await app.whenThePlayerTapsAndWatchesTheCascade(const HexCoord(1, -1));

        // Assert
        app.thenTheBoardShowedInOrder([
          _goalFrame(null, 'GYYYYYYY'),
          _goalFrame('GGGYYY', 'GYYYYYYY'),
          _goalFrame('GGGYY', 'GYYYYYYY'),
          _goalFrame('GGGY', 'GYYYYYYY'),
          _goalFrame('GGG', 'GYYYYYYY'),
          _goalFrame('GGG', 'GYYYYYYYY'),
          _goalFrame('GGG', 'GYYYYYYYYY'),
          _goalFrame('GGG', 'G'),
          _goalFrame('GGG', null),
          _goalFrame('GGGG', null),
        ]);
      },
    );

    testWidgets('should_count_the_goal_when_the_block_leaves_the_board', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex901SevenYellows(),
          )
          .givenTheLevelIsOpen('sort-hex-901');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert
      app.thenTheGoalsRead('Metas 1/8');
    });
  });

  group('RN-HS-60', () {
    testWidgets('should_show_the_points_of_the_cascade_when_it_ends', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex901SevenYellows(),
          )
          .givenTheLevelIsOpen('sort-hex-901');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert: 3 yellows and 1 green transferred + 100 for the goal, with
      // the values of `hexa-sort.json` (RNF-11, D-193).
      app.thenTheScoreReads(104);
    });
  });

  group('DIS-09', () {
    testWidgets('should_show_no_moves_when_the_level_opens', (tester) async {
      // Arrange
      final app = HexaSortScreenDriver(tester);

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app.thenTheMovesRead(0);
    });

    testWidgets('should_count_one_move_when_a_stack_is_placed', (tester) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLevelIsOpen('sort-hex-007');

      // Act
      await app.whenThePlayerTaps(const HexCoord(0, -1));

      // Assert
      app.thenTheMovesRead(1);
    });

    testWidgets('should_label_the_moves_when_the_device_is_in_spanish', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester).givenTheLanguage('es');

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app.thenItShows('MOVIMIENTOS');
    });

    testWidgets('should_label_the_moves_when_the_device_is_in_english', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester).givenTheLanguage('en');

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app.thenItShows('MOVES');
    });
  });

  group('RN-HS-52', () {
    testWidgets('should_say_the_level_is_cleared_when_its_goals_are_met', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpen('sort-hex-902');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert
      app.thenTheLevelIsCleared();
    });

    testWidgets('should_wait_for_the_cascade_when_it_wins_the_level', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpen('sort-hex-902');

      // Act
      await app.whenThePlayerTapsAndTheCascadeStillPlays(const HexCoord(1, -1));

      // Assert: the move is already counted, its end is not said yet.
      app
        ..thenTheMovesRead(1)
        ..thenTheEndIsNotShownYet();
    });

    testWidgets('should_say_level_cleared_when_the_device_is_in_spanish', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpen('sort-hex-902');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert
      app.thenItShows('¡Nivel superado!');
    });

    testWidgets('should_say_level_cleared_when_the_device_is_in_english', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('en')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpen('sort-hex-902');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, -1));

      // Assert
      app.thenItShows('Level cleared!');
    });
  });

  group('RN-HS-53', () {
    testWidgets('should_say_the_game_is_over_when_the_board_fills', (
      tester,
    ) async {
      // Arrange: sort-hex-903 offers GGGYYY first, and its red on (0,0)
      // takes nothing from it.
      final app = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex903OneEmptyCell(),
          )
          .givenTheLevelIsOpen('sort-hex-903');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, 0));
      await app.whenThePlayerDeclinesTheRescue();

      // Assert
      app.thenTheGameIsOver();
    });
  });

  group('PRG-02', () {
    testWidgets('should_show_the_moves_and_the_score_when_the_board_fills', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex903OneEmptyCell(),
          )
          .givenTheLevelIsOpen('sort-hex-903');

      // Act
      await app.whenThePlayerTaps(const HexCoord(1, 0));
      await app.whenThePlayerDeclinesTheRescue();

      // Assert: Hexa Sort shows no record on its defeat (DIS-09).
      app
        ..thenAbiHoldsACup()
        ..thenTheDefeatSays('Tablero lleno')
        ..thenTheDefeatSays(
          'Lograste 0 de 8 metas. Un respiro y lo vuelves a intentar.',
        )
        ..thenTheDefeatSays('MOVIMIENTOS')
        ..thenTheDefeatSays('PUNTAJE')
        ..thenTheDefeatShowsNoRecord()
        ..thenTheDefeatSays('Reintentar');
    });

    testWidgets('should_start_the_same_level_again_when_the_player_retries', (
      tester,
    ) async {
      // Arrange
      final opened = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex903OneEmptyCell(),
          )
          .givenTheLevelIsOpen('sort-hex-903');
      final app = await opened.givenThePlayerPlacedOn(const HexCoord(1, 0));
      await app.whenThePlayerDeclinesTheRescue();

      // Act
      await app.whenThePlayerRetries();

      // Assert: the board of sort-hex-903 again, with its empty cell.
      app
        ..thenNoDefeatIsShown()
        ..thenTheMovesRead(0)
        ..thenTheBoardHasCells(2)
        ..thenTheCellIsEmpty(const HexCoord(1, 0));
    });

    testWidgets('should_go_back_home_when_the_player_picks_the_menu', (
      tester,
    ) async {
      // Arrange
      final opened = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex903OneEmptyCell(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection('sort-hex-903');
      final app = await opened.givenThePlayerPlacedOn(const HexCoord(1, 0));
      await app.whenThePlayerDeclinesTheRescue();

      // Act
      await app.whenThePlayerGoesBackToTheMenu();

      // Assert
      app.thenTheHomeIsShown();
    });
  });

  group('HS-05', () {
    testWidgets('should_change_nothing_when_a_cell_is_tapped_after_winning', (
      tester,
    ) async {
      // Arrange
      final opened = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpen('sort-hex-902');
      final app = await opened.givenThePlayerPlacedOn(const HexCoord(1, -1));

      // Act
      await app.whenThePlayerTaps(const HexCoord(0, -1));

      // Assert
      app
        ..thenTheCellIsEmpty(const HexCoord(0, -1))
        ..thenTheMovesRead(1)
        ..thenTheScoreReads(104)
        ..thenTheLevelIsCleared()
        ..thenTheBoardIgnoresTaps();
    });
  });

  group('RN-COM-73', () {
    testWidgets(
      'should_show_the_level_completed_and_open_the_next_one_when_the_player_'
      'wins_it',
      (tester) async {
        // Arrange: sort-hex-902 has the order of sort-hex-007, so it opens
        // after the first seven and sort-hex-008 comes after it.
        final app = await HexaSortScreenDriver(tester)
            .givenTheFirstLevelsAreCompleted(7)
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex902OneGoal(),
            )
            .givenTheLevelIsOpenFromTheSelection('sort-hex-902');
        await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

        // Act
        await app.whenThePlayerGoesBackToTheLevels();

        // Assert
        app
          ..thenTheLevelIsShownAs('sort-hex-902', HexaLevelBubbleState.done)
          ..thenTheLevelIsShownAs(
            'sort-hex-008',
            HexaLevelBubbleState.available,
          );
      },
    );
  });

  group('T-27', () {
    testWidgets('should_use_inclined_board_when_sort_level_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester);

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app.thenTheBoardIsInclined();
    });

    testWidgets(
      'should_keep_overlay_active_mid_transfer_when_cascade_is_playing',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenTheLevelIsOpen('sort-hex-007');

        // Act
        await app.whenThePlayerTapsAndAdvances(
          const HexCoord(1, -1),
          AppMotion.place + const Duration(milliseconds: 50),
        );

        // Assert
        app.thenAnOverlayAnimationIsActive();
      },
    );

    testWidgets(
      'should_shorten_cascade_to_reduced_fade_when_animations_are_disabled',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenReducedAnimations()
            .givenTheLevelIsOpen('sort-hex-007');

        // Act
        await app.whenThePlayerTapsAndAdvances(
          const HexCoord(1, -1),
          AppMotion.reducedFade + const Duration(milliseconds: 20),
        );

        // Assert
        app.thenNoOverlayAnimationIsActive();
      },
    );
  });

  group('RN-COM-117', () {
    testWidgets('should_draw_no_symbol_when_the_player_hid_them', (
      tester,
    ) async {
      // Arrange
      final game = HexaSortScreenDriver(tester)..givenTheSymbolsAreHidden();

      // Act
      await game.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      game.thenNoTileShowsASymbol();
    });
  });
}

ColorStack _of(String tiles) => ColorStackMother.of(tiles);

/// What (1,-1) and (2,-2) of `sort-hex-901` hold, `null` if empty.
Map<HexCoord, ColorStack?> _goalFrame(String? placed, String? yellows) => {
  const HexCoord(1, -1): placed == null ? null : _of(placed),
  const HexCoord(2, -2): yellows == null ? null : _of(yellows),
};

/// What (0,-1), (1,-1) and (-1,-1) of sort-hex-007 hold, `null` if empty.
Map<HexCoord, ColorStack?> _frame(String? placed, String yellow, String blue) =>
    {
      const HexCoord(0, -1): placed == null ? null : _of(placed),
      const HexCoord(1, -1): _of(yellow),
      const HexCoord(-1, -1): _of(blue),
    };
