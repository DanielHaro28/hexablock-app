import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';

void main() {
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final line = LinesPieceMother.lineOf3();
  final triangle = LinesPieceMother.triangle();
  const center = LinesStateMother.exampleHl4LastCell;
  final empty = LinesStateMother.exampleHl4Empty;
  final blocked = LinesStateMother.fullBut(
    empty,
    tray: [domino, line, triangle],
  ).copyWith(score: 200, streak: 2);

  group('E-HL-5', () {
    test('should_enter_rescue_when_no_piece_fits', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(
            LinesStateMother.beforeExampleHl4(tray: [mono, null, null]),
          )
          .givenTheNextTrayIs([domino, line, triangle]);

      // Act
      game.whenTheEnginePlays(0, at: center);

      // Assert
      game.thenTheGameIsInRescue();
    });

    test('should_clear_the_bomb_area_when_rescuing_the_game', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(blocked)
          .givenTheGameIsInRescue();

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game
        ..thenTheEmptyCellsAre({
          ...empty,
          center,
          const HexCoord(0, -1),
          const HexCoord(1, -1),
          const HexCoord(1, 0),
          const HexCoord(0, 1),
          const HexCoord(-1, 1),
          const HexCoord(-1, 0),
        })
        ..thenTheNumberOfOccupiedCellsIs(45)
        ..thenTheScoreIs(200)
        ..thenTheStreakIs(2)
        ..thenTheGameIsPlaying();
    });

    test('should_clear_occupied_neighbor_when_bomb_targets_an_empty_cell', () {
      // Arrange
      const occupied = HexCoord(1, 0);
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state(occupied: const [occupied]));

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game
        ..thenTheBoardIsEmpty()
        ..thenTheScoreIs(0);
    });

    test('should_reject_the_bomb_when_the_cell_is_outside_the_board', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(blocked);

      // Act
      game.whenTheEngineUsesBomb(const HexCoord(10, 0));

      // Assert
      game.thenTheEngineRejectedThePower(uses: 0);
    });

    test('should_stay_in_rescue_when_bomb_does_not_free_a_fit_and_uses_remain', () {
      // Arrange: a 1-cell board? On radius-4, leave only corner (4, -4) and
      // its neighbors occupied while a 3-cell line cannot fit in 2 cells.
      // Simpler: board full except one isolated corner; bomb the far corner
      // where only 1 cell is occupied? No, bomb clears cell + neighbors (4 cells
      // on a corner). Use a 4-cell piece? Even simpler: fill the board except
      // (0,0) and put a 3-cell line in tray, then bomb a cell whose neighborhood
      // has only 2 cells? On a corner (4, -4) there are 4 cells so a line of 3
      // fits! Instead, test with a piece larger than 7 cells? No, use a 2-cell
      // custom board!
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(2)
          .givenTheGame(
            LinesStateMother.fullBut(
              const {},
              tray: [triangle, null, null],
            ).copyWith(
              board: Board<HexCoord, PieceColor>(const HexTopology(), const [
                HexCoord(0, 0),
                HexCoord(1, 0),
              ]).withCells({const HexCoord(0, 0): mono.color}),
            ),
          )
          .givenTheGameIsInRescue();

      // Act
      game.whenTheEngineUsesBomb(const HexCoord(0, 0));

      // Assert: triangle needs 3 cells, board only has 2 -> still in rescue.
      game.thenTheGameIsInRescue();
    });

    test('should_end_the_game_when_last_rescue_bomb_still_leaves_no_fit', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(1)
          .givenTheGame(
            LinesStateMother.fullBut(
              const {},
              tray: [triangle, null, null],
            ).copyWith(
              board: Board<HexCoord, PieceColor>(const HexTopology(), const [
                HexCoord(0, 0),
                HexCoord(1, 0),
              ]).withCells({const HexCoord(0, 0): mono.color}),
            ),
          )
          .givenTheGameIsInRescue();

      // Act
      game.whenTheEngineUsesBomb(const HexCoord(0, 0));

      // Assert
      game.thenTheGameIsOver();
    });
  });

  group('E-HL-6', () {
    test('should_resume_with_an_extra_mono_when_using_the_drop', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(blocked)
          .givenTheGameIsInRescue();

      // Act
      game.whenTheEngineUsesDrop();

      // Assert
      game
        ..thenTheTrayHasPieces(4)
        ..thenTheLastPieceIsAMono()
        ..thenTheScoreIs(200)
        ..thenTheStreakIs(2)
        ..thenTheGameIsPlaying();
    });

    test('should_keep_the_tray_when_only_the_drop_is_played', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state(tray: [domino, line, triangle]))
          .givenTheEngineHasUsedDrop();

      // Act
      game.whenTheEnginePlays(3, at: center);

      // Assert
      game
        ..thenNoTrayIsDrawn()
        ..thenTheTrayIs([domino, line, triangle, null])
        ..thenTheScoreIs(1);
    });

    test('should_refill_when_the_drop_is_the_last_piece_played', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state(tray: [mono, mono, mono]))
          .givenTheNextTrayIs([domino, line, triangle])
          .givenTheEngineHasUsedDrop()
          .givenTheEngineHasPlayed(0, at: const HexCoord(-1, 0))
          .givenTheEngineHasPlayed(1, at: const HexCoord(1, 0))
          .givenTheEngineHasPlayed(2, at: const HexCoord(0, 1));

      // Act
      game.whenTheEnginePlays(3, at: center);

      // Assert
      game.thenTheTrayIs([domino, line, triangle]);
    });

    test(
      'should_reuse_the_extra_slot_when_drop_is_used_again_before_refill',
      () {
        // Arrange
        final game = HexaLinesTestApi.onHexagons()
            .givenThePowerLimit(3)
            .givenTheGame(
              LinesStateMother.state(tray: [domino, line, triangle]),
            )
            .givenTheEngineHasUsedDrop()
            .givenTheEngineHasPlayed(3, at: center);

        // Act
        game.whenTheEngineUsesDrop();

        // Assert
        game
          ..thenTheTrayHasPieces(4)
          ..thenTheLastPieceIsAMono();
      },
    );

    test('should_reject_drop_and_new_tray_when_the_board_is_full', () {
      // Arrange
      final full = LinesStateMother.fullBut(
        const {},
        tray: [domino, line, triangle],
      );
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(full);

      // Act / Assert
      game
        ..whenTheEngineUsesDrop()
        ..thenTheEngineRejectedThePower(uses: 0)
        ..whenTheEngineUsesNewTray()
        ..thenTheEngineRejectedThePower(uses: 0);
    });

    test(
      'should_fit_drop_on_both_orientations_when_played_on_two_cell_types',
      () {
        // Arrange
        final topology = SortLevelMother.twoCellTypes;
        const up = FakeCoord(0, 0);
        const down = FakeCoord(1, 0);
        final drop = LinesPiece.drop(const CellShape(up), mono.color);

        // Act / Assert
        expect(drop.cellsAt(topology, up), {up});
        expect(drop.cellsAt(topology, down), {down});
      },
    );
  });

  group('RN-POD-04 and RN-POD-10', () {
    test('should_keep_the_use_when_the_bomb_would_clear_nothing', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state());

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game.thenTheEngineRejectedThePower(uses: 0);
    });

    test('should_reject_a_second_drop_when_one_remains_in_the_tray', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state())
          .givenTheEngineHasUsedDrop();

      // Act
      game.whenTheEngineUsesDrop();

      // Assert
      game.thenTheEngineRejectedThePower(uses: 1);
    });

    test('should_reject_a_power_when_the_configured_limit_is_reached', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(1)
          .givenTheGame(blocked)
          .givenTheEngineHasUsedDrop();

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game.thenTheEngineRejectedThePower(uses: 1);
    });

    test('should_map_and_compare_lines_power_moves_and_events', () {
      // Arrange / Act / Assert
      expect(
        linesPowerMoveOf<HexCoord>('lines-bomb', center),
        const LinesBomb(center),
      );
      expect(
        linesPowerMoveOf<HexCoord>('lines-tray', null),
        const LinesNewTray<HexCoord>(),
      );
      expect(
        linesPowerMoveOf<HexCoord>('lines-drop', null),
        const LinesDrop<HexCoord>(),
      );
      expect(linesPowerMoveOf<HexCoord>('unknown', null), isNull);
      expect(linesPowerMoveOf<HexCoord>('lines-bomb', null), isNull);
      expect(linesPowerMoveOf<HexCoord>('lines-tray', center), isNull);
      expect(linesPowerMoveOf<HexCoord>('lines-drop', center), isNull);
      expect(
        LinesPowerApplied<HexCoord>(LinesBomb.spec, clearedCells: [center]),
        LinesPowerApplied<HexCoord>(LinesBomb.spec, clearedCells: [center]),
      );
    });
  });

  group('Power values', () {
    test('should_retain_the_power_and_target_when_compared_as_moves', () {
      // Arrange
      const otherCell = HexCoord(1, 0);
      const bomb = LinesBomb(center);
      const newTray = LinesNewTray<HexCoord>();
      const drop = LinesDrop<HexCoord>();

      // Act
      final matchingBomb = linesPowerMoveOf<HexCoord>('lines-bomb', center)!;
      final matchingTray = linesPowerMoveOf<HexCoord>('lines-tray', null)!;
      final matchingDrop = linesPowerMoveOf<HexCoord>('lines-drop', null)!;

      // Assert
      expect(bomb, matchingBomb);
      expect(bomb, isNot(const LinesBomb(otherCell)));
      expect(bomb.hashCode, matchingBomb.hashCode);
      expect(newTray.hashCode, matchingTray.hashCode);
      expect(drop.hashCode, matchingDrop.hashCode);
      expect(newTray, isNot(drop));
      expect(bomb.toString(), 'LinesBomb($center)');
      expect(newTray.toString(), 'LinesNewTray()');
      expect(drop.toString(), 'LinesDrop()');
    });

    test('should_compare_bomb_events_even_when_cell_order_differs', () {
      // Arrange
      const neighbor = HexCoord(1, 0);
      const otherCell = HexCoord(0, 1);
      final event = LinesPowerApplied<HexCoord>(
        LinesBomb.spec,
        clearedCells: [center, neighbor],
      );

      // Act
      final matching = LinesPowerApplied<HexCoord>(
        LinesBomb.spec,
        clearedCells: [neighbor, center],
      );

      // Assert
      expect(event, matching);
      expect(event.hashCode, matching.hashCode);
      expect(
        event,
        isNot(
          LinesPowerApplied(LinesBomb.spec, clearedCells: [center, otherCell]),
        ),
      );
      expect(event.toString(), contains('clearedCells:'));
      expect(event.toString(), contains(neighbor.toString()));
    });

    test('should_list_the_powers_but_offer_no_rescue_at_the_limit', () {
      // Arrange
      final rules = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(1)
          .variant()
          .createRules();
      final state = LinesStateMother.state(occupied: const [HexCoord(0, 0)])
          .copyWith(powersUsed: 1);

      // Act
      final powers = rules.availablePowers(state);
      final rescue = rules.rescuePowers(state);

      // Assert
      expect(powers, [LinesBomb.spec, LinesNewTray.spec, LinesDrop.spec]);
      expect(rules.maxPowers(state), 1);
      expect(rules.powersUsed(state), 1);
      expect(rescue, isEmpty);
    });

    test('should_reject_a_saved_tray_with_two_extra_drop_pieces', () {
      // Arrange
      final state = LinesStateMother.withDrop();
      final tray = [...state.tray, state.tray.last];

      // Act and assert
      expect(
        () => state.copyWith(tray: tray, powersUsed: 2),
        throwsArgumentError,
      );
    });
  });

  group('RN-HL-92', () {
    test(
      'should_keep_the_piece_count_and_make_a_move_possible_when_rerolling',
      () {
        // Arrange
        final game = HexaLinesTestApi.onHexagons()
            .givenThePowerLimit(3)
            .givenTheGame(blocked.copyWith(tray: [domino, null, triangle]))
            .givenTheNextTrayIs([for (var i = 0; i < 20; i++) domino])
            .givenTheGameIsInRescue();

        // Act
        game.whenTheEngineUsesNewTray();

        // Assert
        game
          ..thenTheTrayHasPieces(2)
          ..thenTheLastPieceIsAMono()
          ..thenTheGeneratorMoved()
          ..thenTheScoreIs(200)
          ..thenTheStreakIs(2)
          ..thenTheGameIsPlaying();
      },
    );

    test(
      'should_preserve_empty_slot_positions_when_first_draw_already_fits',
      () {
        // Arrange
        final game = HexaLinesTestApi.onHexagons()
            .givenThePowerLimit(3)
            .givenTheGame(
              LinesStateMother.state(tray: [domino, null, triangle]),
            )
            .givenTheNextTrayIs([mono, domino]);

        // Act
        game.whenTheEngineUsesNewTray();

        // Assert
        game.thenTheTrayIs([mono, null, domino]);
      },
    );
  });
}
