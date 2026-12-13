import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/game_cubit_bridge.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_move_timeline.dart';

void main() {
  group('T-26 · FitMoveTimeline', () {
    test('should_return_null_when_no_fit_piece_was_placed', () {
      // Arrange
      final state = FitStateMother.start();

      // Act
      final timeline = FitMoveTimeline.of(
        boardSurfaceOfBoard(state.board),
        state,
        const <GameEvent<HexCoord>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_snap_placed_piece_cells_when_piece_placed', () {
      // Arrange
      final before = FitStateMother.start();
      final after = FitStateMother.afterStep4();
      final placed = FitPiecePlaced<HexCoord>(
        FitStateMother.pieceA,
        FitLevelMother.solutionOfA.toSet(),
      );

      // Act
      final timeline = FitMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed],
      );

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place);
      expect(timeline.hasVictoryWave, isFalse);
      expect(timeline.cues.map((c) => c.event), [placed]);
      expect(timeline.hiddenCellsAt(0.5), FitLevelMother.solutionOfA.toSet());
      final snapping = timeline.snappingCellsAt(0.5);
      expect(snapping, hasLength(FitLevelMother.solutionOfA.length));
      expect(snapping.first.scale, greaterThan(1));
    });

    test('should_append_victory_shimmer_wave_when_figure_is_completed', () {
      // Arrange
      final before = FitStateMother.afterStep4();
      final after = before.copyWith(
        board: before.board.withCells({
          for (final cell in before.board.cells)
            if (before.board.cell(cell) == null) cell: FitStateMother.pieceB,
        }),
      );
      final placedCells = {
        for (final cell in before.board.cells)
          if (before.board.cell(cell) == null) cell,
      };
      final placed = FitPiecePlaced<HexCoord>(
        FitStateMother.pieceB,
        placedCells,
      );
      const won = PhaseChanged<HexCoord>(
        PlayingPhase(),
        VictoryPhase(canContinue: false),
      );

      // Act
      final timeline = FitMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed, won],
      );

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place + AppMotion.victoryWave);
      expect(timeline.hasVictoryWave, isTrue);
      final midWave = (timeline.placeEnd + 1) / 2;
      expect(timeline.victoryWaveProgressAt(midWave), closeTo(0.5, 1e-6));
      expect(timeline.victoryWaveProgressAt(1), isNull);
      expect(timeline.hiddenCellsAt(midWave), isEmpty);
    });

    test('should_animate_snap_and_wave_when_piece_is_moved', () {
      // Arrange
      final before = FitStateMother.afterStep4();
      final after = before.copyWith(
        board: before.board.withCells({
          for (final cell in before.board.cells)
            if (before.board.cell(cell) == null) cell: FitStateMother.pieceB,
        }),
      );
      final movedCells = {
        for (final cell in before.board.cells)
          if (before.board.cell(cell) == null) cell,
      };
      final moved = FitPieceMoved<HexCoord>(
        FitStateMother.pieceB,
        const {},
        movedCells,
      );
      const won = PhaseChanged<HexCoord>(
        PlayingPhase(),
        VictoryPhase(canContinue: false),
      );

      // Act
      final timeline = FitMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [moved, won],
      );

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.hasVictoryWave, isTrue);
      expect(timeline.snappingCellsAt(0.1), isNotEmpty);
      expect(timeline.victoryWaveProgressAt(1), isNull);
    });
  });
}
