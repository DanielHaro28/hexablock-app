import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_presentation_models.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_move_timeline.dart';

void main() {
  BoardSurface<String, int> surface(Map<String, int?> entries) =>
      BoardSurface.fromEntries(entries.keys, (k) => entries[k]);

  group('T-26 · FitMoveTimeline', () {
    test('should_return_null_when_no_fit_piece_was_placed', () {
      // Arrange
      final board = surface({'[0,0]': null});

      // Act
      final timeline = FitMoveTimeline.of(
        board,
        const <GameEventViewModel<FitEventVisual>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_snap_placed_piece_cells_when_piece_placed', () {
      // Arrange
      const cells = {'[0,0]', '[1,0]'};
      final after = surface({'[0,0]': 0, '[1,0]': 0});
      final placed = VariantEventViewModel<FitEventVisual>(
        FitPiecePlacedVisual(0, cells),
      );

      // Act
      final timeline = FitMoveTimeline.of(after, [placed]);

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place);
      expect(timeline.hasVictoryWave, isFalse);
      expect(timeline.cues.map((c) => c.event), [placed]);
      expect(timeline.hiddenCellsAt(0.5), cells);
      final snapping = timeline.snappingCellsAt(0.5);
      expect(snapping, hasLength(cells.length));
      expect(snapping.first.scale, greaterThan(1));
    });

    test('should_append_victory_shimmer_wave_when_figure_is_completed', () {
      // Arrange
      const placedCells = {'[1,0]', '[2,0]'};
      final after = surface({'[0,0]': 0, '[1,0]': 1, '[2,0]': 1});
      final placed = VariantEventViewModel<FitEventVisual>(
        FitPiecePlacedVisual(1, placedCells),
      );
      const won = PhaseChangedViewModel<FitEventVisual>(
        PlayingViewModel(),
        VictoryViewModel(canContinue: false),
      );

      // Act
      final timeline = FitMoveTimeline.of(after, [placed, won]);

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
      const movedCells = {'[1,0]'};
      final after = surface({'[0,0]': 0, '[1,0]': 1});
      final moved = VariantEventViewModel<FitEventVisual>(
        FitPieceMovedVisual(1, const {}, movedCells),
      );
      const won = PhaseChangedViewModel<FitEventVisual>(
        PlayingViewModel(),
        VictoryViewModel(canContinue: false),
      );

      // Act
      final timeline = FitMoveTimeline.of(after, [moved, won]);

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place + AppMotion.victoryWave);
      expect(timeline.hasVictoryWave, isTrue);
      expect(timeline.cues.map((c) => c.event), [moved, won]);
      expect(timeline.hiddenCellsAt(0.2), movedCells);
    });
  });
}
