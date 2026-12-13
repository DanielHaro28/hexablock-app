import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/game_cubit_bridge.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_move_timeline.dart';

void main() {
  group('T-26 · LinesMoveTimeline', () {
    test('should_return_null_when_no_lines_events_occurred', () {
      // Arrange
      final state = LinesStateMother.state();

      // Act
      final timeline = LinesMoveTimeline.of(
        boardSurfaceOfBoard(state.board),
        state,
        const <GameEvent<HexCoord>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_animate_piece_pop_when_only_piece_placed', () {
      // Arrange
      final before = LinesStateMother.state();
      const placedCell = HexCoord(0, 0);
      final after = LinesStateMother.state(occupied: const [placedCell]);
      final placed = PiecePlaced<HexCoord>(0, {placedCell});

      // Act
      final timeline = LinesMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed],
      );

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place);
      expect(timeline.cues.map((c) => c.event), [placed]);
      expect(timeline.hiddenCellsAt(0.5), {placedCell});
      final popping = timeline.placingCellsAt(0.5);
      expect(popping, hasLength(1));
      expect(popping.first.cell, placedCell);
      expect(popping.first.scale, greaterThan(1));
    });

    test('should_stagger_cleared_cells_and_flag_streak_when_lines_cleared', () {
      // Arrange
      final before = LinesStateMother.exampleHl1(streak: 1);
      final after = LinesStateMother.state(streak: 2);
      const placedCell = HexCoord(3, -4);
      final line = const [
        HexCoord(0, -4),
        HexCoord(1, -4),
        HexCoord(2, -4),
        placedCell,
      ];
      final placed = PiecePlaced<HexCoord>(0, {placedCell});
      final cleared = LinesCleared<HexCoord>([line], line.toSet(), streak: 2);

      // Act
      final timeline = LinesMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed, cleared],
      )!;
      final earlyClear = timeline.placeEnd + (1 - timeline.placeEnd) * 0.25;
      final clearing = timeline.clearingCellsAt(earlyClear);

      // Assert
      expect(timeline.duration, AppMotion.place + AppMotion.clear);
      expect(timeline.cues.map((c) => c.event), [placed, cleared]);
      expect(timeline.streak, 2);
      expect(timeline.hasStreakHighlight, isTrue);
      expect(clearing, hasLength(line.length));
      // Wave order: first cell shrinks/fades earlier than last cell.
      expect(clearing.first.scale, lessThan(clearing.last.scale));
      expect(clearing.first.opacity, lessThan(clearing.last.opacity));
    });

    test('should_animate_only_cells_that_empty_when_ice_breaks', () {
      // Arrange
      const ice = HexCoord(1, -4);
      const wax = HexCoord(2, -4);
      const placed = HexCoord(3, -4);
      final before = LinesStateMother.state(occupied: const [ice])
          .copyWith(ice: {ice}, wax: {wax});
      final after = LinesStateMother.state(occupied: const [ice]);
      final line = LinesCleared<HexCoord>(
        const [
          [ice, wax, placed],
        ],
        {wax, placed},
        streak: 1,
      );

      // Act
      final timeline = LinesMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [
          PiecePlaced<HexCoord>(0, {placed}),
          line,
        ],
        previousState: before,
      )!;

      // Assert
      expect(
        timeline.clearingCellsAt(0.8).map((cell) => (cell.cell, cell.color)),
        [(wax, null), (placed, before.tray[0]!.color)],
      );
    });

    test(
      'should_recover_placed_piece_color_from_previousState_when_fully_cleared',
      () {
        // Arrange
        final before = LinesStateMother.exampleHl1(streak: 1);
        final after = LinesStateMother.state(streak: 2);
        const placedCell = HexCoord(3, -4);
        final line = const [
          HexCoord(0, -4),
          HexCoord(1, -4),
          HexCoord(2, -4),
          placedCell,
        ];
        final placed = PiecePlaced<HexCoord>(0, {placedCell});
        final cleared = LinesCleared<HexCoord>([line], line.toSet(), streak: 2);
        final expectedColor = before.tray[0]!.color;

        // Act
        final timeline = LinesMoveTimeline.of(
          boardSurfaceOfBoard(before.board),
          after,
          [placed, cleared],
          previousState: before,
        )!;

        // Assert
        expect(timeline.placingCellsAt(0.2).first.color, expectedColor);
        expect(timeline.clearingCellsAt(0.8).last.color, expectedColor);
      },
    );
  });
}
