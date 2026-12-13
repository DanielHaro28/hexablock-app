import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_move_timeline.dart';

void main() {
  const red = LinesColorVisual('red');
  const blue = LinesColorVisual('blue');

  BoardSurface<String, LinesColorVisual> surface(
    Map<String, LinesColorVisual?> entries,
  ) => BoardSurface.fromEntries(entries.keys, (k) => entries[k]);

  group('T-26 · LinesMoveTimeline', () {
    test('should_return_null_when_no_lines_events_occurred', () {
      // Arrange
      final board = surface({'[0,0]': null});

      // Act
      final timeline = LinesMoveTimeline.of(
        board,
        board,
        const <GameEventViewModel<LinesEventVisual>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_animate_piece_pop_when_only_piece_placed', () {
      // Arrange
      const placedCell = '[0,0]';
      final before = surface({placedCell: null});
      final after = surface({placedCell: red});
      final placed = VariantEventViewModel<LinesEventVisual>(
        LinesPiecePlacedVisual(0, {placedCell}),
      );

      // Act
      final timeline = LinesMoveTimeline.of(before, after, [placed]);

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
      const placedCell = '[3,-4]';
      const line = ['[0,-4]', '[1,-4]', '[2,-4]', placedCell];
      final before = surface({
        for (final c in line) c: c == placedCell ? null : blue,
      });
      final after = surface({for (final c in line) c: null});
      final placed = VariantEventViewModel<LinesEventVisual>(
        LinesPiecePlacedVisual(0, {placedCell}),
      );
      final cleared = VariantEventViewModel<LinesEventVisual>(
        LinesLinesClearedVisual([line], line.toSet(), streak: 2),
      );

      // Act
      final timeline = LinesMoveTimeline.of(before, after, [placed, cleared])!;
      final earlyClear = timeline.placeEnd + (1 - timeline.placeEnd) * 0.25;
      final clearing = timeline.clearingCellsAt(earlyClear);

      // Assert
      expect(timeline.duration, AppMotion.place + AppMotion.clear);
      expect(timeline.cues.map((c) => c.event), [placed, cleared]);
      expect(timeline.streak, 2);
      expect(timeline.hasStreakHighlight, isTrue);
      expect(clearing, hasLength(line.length));
      expect(clearing.first.scale, lessThan(clearing.last.scale));
      expect(clearing.first.opacity, lessThan(clearing.last.opacity));
    });

    test('should_animate_only_cells_that_empty_when_ice_breaks', () {
      // Arrange
      const ice = '[1,-4]';
      const wax = '[2,-4]';
      const placed = '[3,-4]';
      final before = surface({ice: red, wax: null, placed: null});
      final after = surface({ice: red, wax: null, placed: null});
      final cleared = VariantEventViewModel<LinesEventVisual>(
        LinesLinesClearedVisual(
          const [
            [ice, wax, placed],
          ],
          {wax, placed},
          streak: 1,
        ),
      );

      // Act
      final timeline = LinesMoveTimeline.of(before, after, [
        VariantEventViewModel<LinesEventVisual>(
          LinesPiecePlacedVisual(0, {placed}),
        ),
        cleared,
      ])!;
      final clearing = timeline.clearingCellsAt(timeline.placeEnd + 0.01);

      // Assert
      expect(clearing.map((c) => c.cell), [wax, placed]);
      expect(clearing.map((c) => c.cell), isNot(contains(ice)));
    });

    test('should_keep_placed_cell_color_when_piece_is_immediately_cleared', () {
      // Arrange
      const placedCell = '[0,0]';
      const line = [placedCell, '[1,0]'];
      final before = surface({placedCell: null, '[1,0]': blue});
      final after = surface({placedCell: null, '[1,0]': null});
      final previousExtra = LinesExtraVisual(
        tray: [
          LinesPieceVisual(cells: const ['[0,0]'], color: red),
          null,
          null,
        ],
        flowers: const {},
        wax: const {},
        ice: const {},
      );

      // Act
      final timeline = LinesMoveTimeline.of(before, after, [
        VariantEventViewModel<LinesEventVisual>(
          LinesPiecePlacedVisual(0, {placedCell}),
        ),
        VariantEventViewModel<LinesEventVisual>(
          LinesLinesClearedVisual([line], line.toSet(), streak: 1),
        ),
      ], previousExtra: previousExtra)!;
      final popping = timeline.placingCellsAt(timeline.placeEnd * 0.5);

      // Assert
      expect(popping.single.color, red);
    });
  });
}
