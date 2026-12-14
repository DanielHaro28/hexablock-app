import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_fit_screen_driver.dart';

/// Choosing a level of Hexa Fit, seeing it before playing (HF-01) and
/// dragging its pieces onto the figure (HF-02), rotating them (HF-03) and
/// winning the level with its stars (HF-06).
void main() {
  group('RN-HF-72', () {
    testWidgets('should_show_the_stars_won_out_of_all_when_levels_are_won', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith([3, 2]);

      // Act
      await fit.whenThePlayerOpensHexaFit();

      // Assert
      fit.thenTheSelectionChipsSay(['Nivel 2 de 18', 'Estrellas 5/54']);
    });
  });

  group('RN-HF-20', () {
    testWidgets(
      'should_show_the_empty_figure_and_every_piece_when_a_level_starts',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);

        // Act
        await fit.whenThePlayerPlaysTheLevelOffered();

        // Assert
        fit
          ..thenTheTitleIs('Hexa Fit · Nivel 1')
          ..thenTheFiguresSay(['0:00', '0 mov.', '≤ 3 mov.', '≤ 0:40'])
          ..thenTheFigureIsEmptyWith(6)
          ..thenTheTrayShows(2)
          ..thenThereIsNoScoreNorUndo();
      },
    );

    testWidgets(
      'should_show_the_figures_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester)..givenTheDeviceLanguageIs('en');

        // Act
        await fit.whenThePlayerPlaysTheLevelOffered();

        // Assert
        fit
          ..thenTheTitleIs('Hexa Fit · Level 1')
          ..thenTheFiguresSay(['0:00', '0 moves', '≤ 3 moves', '≤ 0:40']);
      },
    );
  });

  group('DIS-14', () {
    testWidgets('should_keep_all_seven_pieces_when_the_screen_is_small', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenAScreenOf(const Size(360, 640))
        ..givenTheFirstLevelsWereWonWith([for (var i = 0; i < 13; i++) 3]);

      // Act
      await fit.whenThePlayerPlaysTheLevelOffered();

      // Assert
      fit
        ..thenTheTrayShows(7)
        ..thenNothingOverflows();
    });
  });

  group('RN-HF-30', () {
    testWidgets(
      'should_cover_the_cells_when_a_piece_is_dropped_where_it_fits',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);

        // Act
        await fit.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

        // Assert
        fit
          ..thenThePieceCovers(FitStateMother.pieceA, {
            const HexCoord(0, 0),
            const HexCoord(1, 0),
            const HexCoord(1, 1),
          })
          ..thenTheTrayShows(1)
          ..thenThereIsNoPreview();
      },
    );

    testWidgets('should_preview_a_valid_move_when_the_piece_is_over_a_fit', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerDrags(0, over: const HexCoord(0, 0));

      // Assert
      fit.thenThePreviewFits({
        const HexCoord(0, 0),
        const HexCoord(1, 0),
        const HexCoord(1, 1),
      });
    });
  });

  group('RN-HF-61', () {
    testWidgets('should_count_one_move_when_a_piece_is_placed', (tester) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert
      fit.thenTheFiguresSay(['0:00', '1 mov.', '≤ 3 mov.', '≤ 0:40']);
    });
  });

  group('E-HF-2', () {
    testWidgets('should_send_the_piece_back_when_it_needs_a_covered_cell', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.givenThePlayerPlaced(0, at: const HexCoord(0, 0));

      // Act
      await fit.whenThePlayerPlaces(1, at: const HexCoord(1, 0));

      // Assert
      fit
        ..thenTheCoveredCellsAre(3)
        ..thenTheTrayShows(1)
        ..thenTheFiguresSay(['0:00', '1 mov.', '≤ 3 mov.', '≤ 0:40']);
    });

    testWidgets(
      'should_preview_a_move_that_does_not_fit_when_a_cell_is_taken',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);
        await fit.givenThePlayerPlaced(0, at: const HexCoord(0, 0));

        // Act
        await fit.whenThePlayerDrags(1, over: const HexCoord(1, 0));

        // Assert
        fit.thenThePreviewDoesNotFit({
          const HexCoord(1, 0),
          const HexCoord(2, 0),
          const HexCoord(1, 1),
        });
      },
    );

    testWidgets(
      'should_send_the_piece_back_when_a_cell_is_outside_the_figure',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);
        await fit.givenThePlayerPlaced(0, at: const HexCoord(0, 0));

        // Act
        await fit.whenThePlayerPlaces(1, at: const HexCoord(-1, 0));

        // Assert
        fit
          ..thenTheCoveredCellsAre(3)
          ..thenTheTrayShows(1);
      },
    );
  });

  group('RN-HF-34', () {
    testWidgets('should_do_nothing_when_a_piece_is_dropped_off_the_figure', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerDropsOutsideTheFigure(0);

      // Assert
      fit
        ..thenTheFigureIsEmptyWith(6)
        ..thenTheTrayShows(2)
        ..thenTheFiguresSay(['0:00', '0 mov.', '≤ 3 mov.', '≤ 0:40'])
        ..thenThereIsNoPreview();
    });
  });

  group('RN-HF-32', () {
    testWidgets('should_return_the_piece_to_the_tray_when_it_is_dropped_off', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.givenThePlayerPlaced(0, at: const HexCoord(0, 0));

      // Act
      await fit.whenThePlayerDropsThePlacedPieceOutsideTheFigure(
        0,
        from: const HexCoord(1, 0),
      );

      // Assert
      fit
        ..thenTheFigureIsEmptyWith(6)
        ..thenTheTrayShows(2)
        ..thenThePieceOfTheTrayHas(0, FitLevelMother.arc.toSet())
        ..thenThereIsNoPreview();
    });
  });

  group('RN-HF-33', () {
    final triangleAtOrigin = {
      const HexCoord(0, 0),
      const HexCoord(1, 0),
      const HexCoord(0, 1),
    };
    final triangleOnTheRight = {
      const HexCoord(1, 0),
      const HexCoord(2, 0),
      const HexCoord(1, 1),
    };

    testWidgets('should_move_the_piece_when_it_is_dropped_on_a_valid_place', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.givenThePlayerPlaced(1, at: const HexCoord(0, 0));

      // Act: the new cells share (1,0) with the old ones (§12).
      await fit.whenThePlayerMovesThePlacedPiece(
        1,
        from: const HexCoord(0, 1),
        to: const HexCoord(1, 0),
      );

      // Assert
      fit
        ..thenThePieceCovers(FitStateMother.pieceB, triangleOnTheRight)
        ..thenTheCoveredCellsAre(3)
        ..thenTheTrayShows(1)
        ..thenThereIsNoPreview();
    });

    testWidgets(
      'should_preview_the_move_when_the_piece_is_over_a_valid_place',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);
        await fit.givenThePlayerPlaced(1, at: const HexCoord(0, 0));

        // Act
        await fit.whenThePlayerDragsThePlacedPiece(
          1,
          from: const HexCoord(0, 1),
          over: const HexCoord(1, 0),
        );

        // Assert
        fit.thenThePreviewFits(triangleOnTheRight);
      },
    );

    testWidgets('should_keep_the_piece_when_the_new_place_does_not_fit', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.givenThePlayerPlaced(1, at: const HexCoord(0, 0));

      // Act: (2,0) is on the figure but the piece does not fit from there.
      await fit.whenThePlayerMovesThePlacedPiece(
        1,
        from: const HexCoord(0, 1),
        to: const HexCoord(2, 0),
      );

      // Assert
      fit
        ..thenThePieceCovers(FitStateMother.pieceB, triangleAtOrigin)
        ..thenTheFiguresSay(['0:00', '1 mov.', '≤ 3 mov.', '≤ 0:40'])
        ..thenThereIsNoPreview();
    });

    testWidgets(
      'should_preview_a_move_that_does_not_fit_when_it_leaves_cells',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);
        await fit.givenThePlayerPlaced(1, at: const HexCoord(0, 0));

        // Act
        await fit.whenThePlayerDragsThePlacedPiece(
          1,
          from: const HexCoord(0, 1),
          over: const HexCoord(2, 0),
        );

        // Assert
        fit.thenThePreviewDoesNotFit({const HexCoord(2, 0)});
      },
    );
  });

  group('RN-HF-61 removing and moving', () {
    testWidgets('should_count_one_move_when_a_piece_is_removed', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.givenThePlayerPlaced(0, at: const HexCoord(0, 0));

      // Act
      await fit.whenThePlayerDropsThePlacedPieceOutsideTheFigure(
        0,
        from: const HexCoord(0, 0),
      );

      // Assert
      fit.thenTheFiguresSay(['0:00', '2 mov.', '≤ 3 mov.', '≤ 0:40']);
    });

    testWidgets('should_count_one_move_when_a_piece_is_moved', (tester) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.givenThePlayerPlaced(1, at: const HexCoord(0, 0));

      // Act
      await fit.whenThePlayerMovesThePlacedPiece(
        1,
        from: const HexCoord(0, 1),
        to: const HexCoord(1, 0),
      );

      // Assert
      fit.thenTheFiguresSay(['0:00', '2 mov.', '≤ 3 mov.', '≤ 0:40']);
    });
  });

  group('RN-HF-31', () {
    testWidgets('should_select_the_piece_when_the_player_taps_it', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerTapsThePiece(1);

      // Assert
      fit
        ..thenOnlyThePieceIsSelected(1)
        ..thenRotateIsEnabled();
    });

    testWidgets('should_disable_rotate_when_no_piece_was_touched', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerOpensTheFirstLevel();

      // Assert
      fit
        ..thenNoPieceIsSelected()
        ..thenRotateIsDisabled();
    });

    testWidgets('should_move_the_selection_when_another_piece_is_tapped', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.whenThePlayerTapsThePiece(0);

      // Act
      await fit.whenThePlayerTapsThePiece(1);

      // Assert
      fit.thenOnlyThePieceIsSelected(1);
    });

    testWidgets('should_disable_rotate_when_the_selected_piece_is_placed', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.whenThePlayerTapsThePiece(0);

      // Act
      await fit.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert
      fit.thenRotateIsDisabled();
    });

    testWidgets('should_call_the_button_rotate_when_the_language_is_english', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)..givenTheDeviceLanguageIs('en');

      // Act
      await fit.whenThePlayerTapsThePiece(0);

      // Assert
      fit.thenRotateIsCalled('Rotate');
    });
  });

  group('E-HF-1', () {
    testWidgets('should_turn_the_arc_one_step_when_the_player_rotates_it', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerRotatesThePiece(0);

      // Assert
      fit.thenThePieceOfTheTrayHas(0, {
        const HexCoord(0, 0),
        const HexCoord(0, 1),
        const HexCoord(-1, 2),
      });
    });
  });

  group('E-HEX-1', () {
    testWidgets('should_show_the_original_piece_when_it_is_turned_six_times', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.whenThePlayerRotatesThePiece(0);
      for (var turn = 1; turn < 5; turn++) {
        await fit.whenThePlayerRotatesAgain();
      }

      // Act
      await fit.whenThePlayerRotatesAgain();

      // Assert
      fit.thenThePieceOfTheTrayHas(0, {
        const HexCoord(0, 0),
        const HexCoord(1, 0),
        const HexCoord(1, 1),
      });
    });
  });

  group('RN-HF-61 rotating', () {
    testWidgets('should_not_count_a_move_when_a_piece_is_rotated', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerRotatesThePiece(0);

      // Assert
      fit.thenTheFiguresSay(['0:00', '0 mov.', '≤ 3 mov.', '≤ 0:40']);
    });
  });

  group('E-HF-1 undo', () {
    testWidgets('should_return_the_piece_to_the_tray_when_the_player_undoes', (
      tester,
    ) async {
      // Arrange: step 1
      final fit = await HexaFitScreenDriver(tester)
          .givenThePlayerPlaced(0, at: const HexCoord(0, 0));

      // Act: step 2
      await fit.whenThePlayerUndoes();

      // Assert: A is in the tray again and the move still counts
      fit
        ..thenTheCoveredCellsAre(0)
        ..thenTheFiguresSay(['0:00', '1 mov.', '≤ 3 mov.', '≤ 0:40']);
    });
  });

  group('RN-HF-80', () {
    testWidgets('should_disable_both_buttons_when_nothing_was_played', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerOpensTheFirstLevel();

      // Assert
      fit
        ..thenUndoIsDisabled()
        ..thenRedoIsDisabled()
        ..thenThereIsNoUndoBadge();
    });

    testWidgets(
      'should_enable_undo_and_count_the_steps_when_a_piece_is_placed',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);

        // Act
        await fit.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

        // Assert (DIS-16): the badge counts the steps, it is no limit
        fit
          ..thenUndoIsEnabled()
          ..thenRedoIsDisabled()
          ..thenTheUndoBadgeCounts(1, label: '1 paso para deshacer');
      },
    );

    testWidgets(
      'should_enable_redo_and_disable_undo_when_the_only_turn_is_undone',
      (tester) async {
        // Arrange
        final fit = await HexaFitScreenDriver(tester)
            .givenThePlayerPlaced(0, at: const HexCoord(0, 0));

        // Act
        await fit.whenThePlayerUndoes();

        // Assert
        fit
          ..thenUndoIsDisabled()
          ..thenThereIsNoUndoBadge()
          ..thenRedoIsEnabled();
      },
    );

    testWidgets('should_place_the_piece_again_when_the_player_redoes', (
      tester,
    ) async {
      // Arrange
      final fit = await (await HexaFitScreenDriver(tester).givenThePlayerPlaced(
        0,
        at: const HexCoord(0, 0),
      )).givenThePlayerUndid();

      // Act
      await fit.whenThePlayerRedoes();

      // Assert: placed once, counted once (RN-HF-61)
      fit
        ..thenThePieceCovers(FitStateMother.pieceA, {
          const HexCoord(0, 0),
          const HexCoord(1, 0),
          const HexCoord(1, 1),
        })
        ..thenTheFiguresSay(['0:00', '1 mov.', '≤ 3 mov.', '≤ 0:40'])
        ..thenRedoIsDisabled();
    });

    testWidgets(
      'should_name_the_buttons_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester)..givenTheDeviceLanguageIs('en');

        // Act
        await fit.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

        // Assert
        fit
          ..thenTheHistoryButtonsAreCalled('Undo', 'Redo')
          ..thenTheUndoBadgeCounts(1, label: '1 step to undo');
      },
    );
  });

  group('RN-HF-82', () {
    testWidgets('should_disable_redo_when_a_piece_is_turned_after_an_undo', (
      tester,
    ) async {
      // Arrange: E-HF-1 steps 1 and 2
      final fit = await (await HexaFitScreenDriver(tester).givenThePlayerPlaced(
        0,
        at: const HexCoord(0, 0),
      )).givenThePlayerUndid();

      // Act: step 3
      await fit.whenThePlayerRotatesThePiece(0);

      // Assert
      fit.thenRedoIsDisabled();
    });
  });

  group('Movimiento', () {
    testWidgets('should_spin_the_piece_when_it_is_rotated', (tester) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerStartsToRotateThePiece(0);

      // Assert
      fit.thenThePieceSpins(0);
    });

    testWidgets('should_only_fade_the_piece_when_motion_is_reduced', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)..givenReducedMotion();

      // Act
      await fit.whenThePlayerStartsToRotateThePiece(0);

      // Assert
      fit.thenThePieceFadesWithoutSpinning(0);
    });
  });

  group('E-HF-1', () {
    testWidgets('should_say_that_the_time_star_is_missing_when_it_takes_45_'
        'seconds', (tester) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(seconds: 45),
      );

      // Assert
      fit
        ..thenTheVictorySays('¡Nivel superado!')
        ..thenTheStarsAre([true, true, false])
        ..thenItSaysWhatIsMissing(
          'Te faltó la de tiempo: termina en 0:40 o menos.',
        )
        ..thenTheVictoryFiguresAre('0:45', '3')
        ..thenTheBestAttemptIs('Tu mejor intento: 2★ · 0:45 · 3 mov.')
        ..thenTheNextLevelIsOffered();
    });

    testWidgets('should_earn_the_three_stars_when_it_takes_40_seconds', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(seconds: 40),
      );

      // Assert
      fit
        ..thenTheStarsAre([true, true, true])
        ..thenNoStarIsMissing();
    });
  });

  group('RN-HF-64', () {
    testWidgets('should_round_the_time_up_when_it_passes_the_limit_by_less_'
        'than_a_second', (tester) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(milliseconds: 40500),
      );

      // Assert: 0:40 would look as if it was within the limit
      fit
        ..thenTheStarsAre([true, true, false])
        ..thenTheVictoryFiguresAre('0:41', '3')
        ..thenTheBestAttemptIs('Tu mejor intento: 2★ · 0:41 · 3 mov.');
    });
  });

  group('RN-HF-70', () {
    testWidgets('should_save_the_attempt_when_the_level_is_won', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(seconds: 45),
      );

      // Assert
      await fit.thenTheFirstLevelIsSavedWith(
        stars: 2,
        time: const Duration(seconds: 45),
        moves: 3,
      );
    });

    testWidgets('should_show_and_save_three_stars_when_it_takes_the_limit', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act: t = 40 s
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(seconds: 40),
      );

      // Assert: the sheet and the progress read the same attempt (T-39)
      fit.thenTheStarsAre([true, true, true]);
      await fit.thenTheFirstLevelIsSavedWith(
        stars: 3,
        time: const Duration(seconds: 40),
        moves: 3,
      );
    });

    testWidgets('should_show_and_save_two_stars_when_it_takes_1_ms_more', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(seconds: 40, milliseconds: 1),
      );

      // Assert
      fit.thenTheStarsAre([true, true, false]);
      await fit.thenTheFirstLevelIsSavedWith(
        stars: 2,
        time: const Duration(seconds: 40, milliseconds: 1),
        moves: 3,
      );
    });

    testWidgets('should_keep_the_attempt_before_when_it_was_better', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelWasWonIn(
          stars: 3,
          time: const Duration(seconds: 30),
          moves: 2,
        );

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(
        taking: const Duration(seconds: 45),
      );

      // Assert
      fit.thenTheBestAttemptIs('Tu mejor intento: 3★ · 0:30 · 2 mov.');
    });
  });

  group('RN-HF-52', () {
    testWidgets('should_show_the_time_going_by_when_the_level_is_played', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);

      // Act
      await fit.whenTimePasses(const Duration(seconds: 12));

      // Assert
      fit.thenTheTimeSays('0:12');
    });

    testWidgets('should_not_count_the_pause_when_the_player_resumes', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester);
      await fit.whenThePlayerPauses();
      await fit.whenTimePasses(const Duration(minutes: 1));

      // Act
      await fit.whenThePlayerResumes();

      // Assert
      fit.thenTheTimeSays('0:00');
    });
  });

  group('RN-HF-64', () {
    testWidgets('should_say_that_every_level_is_done_when_the_last_one_is_'
        'won', (tester) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith(List.filled(17, 3));

      // Act
      await fit.whenThePlayerSolvesTheLastLevel();

      // Assert
      fit
        ..thenTheVictorySays('¡Completaste los 18 niveles!')
        ..thenThereIsNoNextLevel();
    });
  });

  group('RN-HF-100', () {
    testWidgets('should_mark_the_anchored_piece_when_level_16_starts', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith(List.filled(15, 3));

      // Act
      await fit.whenThePlayerPlaysTheLevelOffered();

      // Assert
      fit
        ..thenThePieceIsAnchored(0)
        ..thenTheCoveredCellsAre(5)
        ..thenTheNoticeSays(
          FitModifier.anchored,
          'Las piezas con ancla ya están puestas y no se mueven',
        );
    });

    testWidgets('should_leave_the_anchored_piece_when_it_is_dragged_away', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith(List.filled(15, 3));
      await fit.whenThePlayerPlaysTheLevelOffered();

      // Act
      await fit.whenThePlayerSwipesTheFigure(
        from: const HexCoord(2, -1),
        to: const HexCoord(-1, 0),
      );

      // Assert
      fit
        ..thenTheCoveredCellsAre(5)
        ..thenThePieceIsAnchored(0);
    });
  });

  group('RN-HF-101', () {
    testWidgets('should_say_that_a_piece_is_extra_when_level_17_starts', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith(List.filled(16, 3));

      // Act
      await fit.whenThePlayerPlaysTheLevelOffered();

      // Assert
      fit.thenTheNoticeSays(
        FitModifier.spare,
        'Sobran piezas: no las necesitas todas',
      );
    });
  });

  group('RN-HF-102', () {
    testWidgets('should_disable_rotate_when_the_locked_piece_is_picked', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith(List.filled(17, 3));
      await fit.whenThePlayerPlaysTheLevelOffered();

      // Act
      await fit.whenThePlayerPicksThePiece(2);

      // Assert
      fit
        ..thenThePieceIsLocked(2)
        ..thenRotateIsDisabled()
        ..thenTheNoticeSays(
          FitModifier.noRotate,
          'Las piezas con candado no giran',
        );
    });
  });

  group('RN-COM-117', () {
    testWidgets('should_draw_no_symbol_when_the_player_hid_them', (
      tester,
    ) async {
      // Arrange
      final game = HexaFitScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenTheSymbolsAreHidden();

      // Act
      await game.whenThePlayerOpensTheFirstLevel();

      // Assert
      game.thenNoTileShowsASymbol();
    });
  });
}
