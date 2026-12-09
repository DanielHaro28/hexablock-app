import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const turn = HexTopology.clockwise;
  const first = PieceId(0);
  const second = PieceId(1);
  const domino = PieceId(2);

  HexaFitTestApi<HexCoord> openLevel() =>
      HexaFitTestApi.onHexagons().givenTheLevelIsOpen(FitLevelMother.level());
  HexaFitTestApi<HexCoord> openSingles() => HexaFitTestApi.onHexagons()
      .givenTheLevelIsOpen(FitLevelMother.twoSinglesAndADomino());

  group('E-HF-1', () {
    test(
      'should_return_the_piece_to_the_tray_when_the_placement_is_undone',
      () {
        // Arrange: step 1
        final fit = openLevel().givenThePlayerPlaced(a, const HexCoord(0, 0));

        // Act: step 2
        fit.whenThePlayerUndoes();

        // Assert: A is back in the tray and the move is still counted
        fit
          ..thenTheTrayHas([a, FitStateMother.pieceB])
          ..thenTheMovesAre(1)
          ..thenTheGameGoesOn();
      },
    );

    test('should_keep_the_moves_when_the_turn_after_the_undo_is_played', () {
      // Arrange: steps 1 and 2
      final fit = openLevel()
          .givenThePlayerPlaced(a, const HexCoord(0, 0))
          .givenThePlayerUndid();

      // Act: step 3
      fit.whenThePlayerRotates(a, turn);

      // Assert: the rotation adds none (RN-HF-61)
      fit.thenTheMovesAre(1);
    });
  });

  group('RN-HF-61', () {
    test('should_not_give_the_moves_back_when_every_action_is_undone', () {
      // Arrange: placing, moving and removing count 3 moves
      final fit = openSingles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerMoved(first, const HexCoord(1, 0))
          .givenThePlayerRemoved(first);

      // Act
      fit
        ..whenThePlayerUndoes()
        ..whenThePlayerUndoes()
        ..whenThePlayerUndoes();

      // Assert
      fit.thenTheGameIsAtTheStartWithMoves(3);
    });

    test('should_not_take_a_move_off_when_a_placement_is_redone', () {
      // Arrange
      final fit = openSingles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerUndid();

      // Act
      fit.whenThePlayerRedoes();

      // Assert: placed once, counted once
      fit
        ..thenThePieceIsOn(first, {const HexCoord(0, 0)})
        ..thenTheMovesAre(1);
    });
  });

  group('RN-HF-80', () {
    test('should_undo_every_action_back_to_the_start_when_none_is_left', () {
      // Arrange: place, move and remove a piece, and turn the domino
      final fit = openSingles()
          .givenThePlayerRotated(domino, turn)
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerMoved(first, const HexCoord(1, 0))
          .givenThePlayerRemoved(first);

      // Act
      fit
        ..whenThePlayerUndoes()
        ..whenThePlayerUndoes()
        ..whenThePlayerUndoes()
        ..whenThePlayerUndoes();

      // Assert (RN-HF-81)
      fit
        ..thenTheGameIsAtTheStartWithMoves(3)
        ..thenNothingCanBeUndone();
    });

    test('should_redo_in_the_same_order_when_the_turns_were_undone', () {
      // Arrange
      final fit = openSingles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerPlaced(second, const HexCoord(1, 0))
          .givenThePlayerUndid()
          .givenThePlayerUndid();

      // Act: the first redo brings back the first placement only
      fit.whenThePlayerRedoes();

      // Assert
      fit
        ..thenThePieceIsOn(first, {const HexCoord(0, 0)})
        ..thenTheTrayHas([second, domino])
        ..thenATurnCanBeRedone();
    });

    test('should_count_the_turns_that_can_be_undone_without_a_limit', () {
      // Arrange: more turns than any limit of Merge (RN-HM-80)
      final fit = openSingles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerRemoved(first)
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerRemoved(first);

      // Act
      fit.whenThePlayerUndoes();

      // Assert (DIS-16): the number counts the steps, it is no limit
      fit.thenTheUndoStepsAre(3);
    });
  });

  group('RN-HF-81', () {
    test('should_turn_the_piece_back_when_the_rotation_is_undone', () {
      // Arrange
      final fit = openLevel().givenThePlayerRotated(a, turn);

      // Act
      fit.whenThePlayerUndoes();

      // Assert
      fit.thenThePieceHasTheOrientation(a, FitLevelMother.arc.toSet());
    });
  });

  group('E-HF-3', () {
    test('should_discard_the_redo_when_a_piece_is_turned_after_an_undo', () {
      // Arrange: place one piece, place another, undo (it comes back)
      final fit = openSingles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerPlaced(second, const HexCoord(1, 0))
          .givenThePlayerUndid();

      // Act: turn the domino, a new turn
      fit.whenThePlayerRotates(domino, turn);

      // Assert (RN-HF-82, RN-COM-62)
      fit.thenNothingCanBeRedone();
    });
  });

  group('RN-COM-63', () {
    test('should_not_undo_when_the_figure_was_covered', () {
      // Arrange: A turned and placed (steps 3 and 4 of E-HF-1)
      final fit = openLevel()
          .givenThePlayerRotated(a, turn)
          .givenThePlayerPlaced(a, const HexCoord(2, -1));

      // Act: step 5, B covers the figure
      fit.whenThePlayerPlaces(FitStateMother.pieceB, const HexCoord(0, 0));

      // Assert
      fit
        ..thenTheGameIsWon()
        ..thenNothingCanBeUndone()
        ..thenTheUndoStepsAre(0);
    });
  });

  group('D-107', () {
    test('should_keep_the_history_when_the_saved_game_continues', () {
      // Arrange: two turns, one of them undone
      final fit = openSingles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerPlaced(second, const HexCoord(1, 0))
          .givenThePlayerUndid();

      // Act
      fit.whenTheGameIsSavedAndContinued();

      // Assert
      fit
        ..thenTheUndoStepsAre(1)
        ..thenATurnCanBeRedone();
    });
  });
}
