import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_presentation_models.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_move_timeline.dart';

void main() {
  BoardSurface<String, MergeTileVisual> surface(
    Map<String, MergeTileVisual?> entries,
  ) => BoardSurface.fromEntries(entries.keys, (k) => entries[k]);

  GameEventViewModel<MergeEventVisual> ev(MergeEventVisual event) =>
      VariantEventViewModel<MergeEventVisual>(event);

  group('T-26 · MergeMoveTimeline', () {
    test('should_return_null_when_no_tiles_slid_merged_or_spawned', () {
      // Arrange
      final board = surface({'[0,0]': null});

      // Act
      final timeline = MergeMoveTimeline.of(
        board,
        board,
        const <GameEventViewModel<MergeEventVisual>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_sequence_slide_merge_and_spawn_with_correct_hidden_cells', () {
      // Arrange
      const a = '[0,0]';
      const b = '[1,0]';
      const c = '[0,1]';
      final before = surface({
        a: const MergeTileVisual(2),
        b: const MergeTileVisual(2),
        c: null,
      });
      final after = surface({
        a: null,
        b: const MergeTileVisual(4),
        c: const MergeTileVisual(2),
      });
      final slid = ev(MergeTilesSlidVisual('E', {a: b}));
      final merged = ev(const MergeTilesMergedVisual(b, MergeTileVisual(4)));
      final spawned = ev(const MergeTileSpawnedVisual(c, MergeTileVisual(2)));

      // Act
      final timeline = MergeMoveTimeline.of(before, after, [
        slid,
        merged,
        spawned,
      ])!;

      // Assert
      expect(
        timeline.duration,
        AppMotion.transfer + AppMotion.mergePop + AppMotion.spawn,
      );
      expect(timeline.cues.map((c) => c.event), [slid, merged, spawned]);
      expect(timeline.hiddenCellsAt(timeline.slideEnd * 0.5), {a});
      expect(
        timeline.hiddenCellsAt((timeline.slideEnd + timeline.mergeEnd) / 2),
        {b, c},
      );
      expect(timeline.hiddenCellsAt((timeline.mergeEnd + 1) / 2), {c});
    });

    test('should_interpolate_sliding_tiles_and_pop_merged_tiles', () {
      // Arrange
      const a = '[0,0]';
      const b = '[1,0]';
      final before = surface({
        a: const MergeTileVisual(2),
        b: const MergeTileVisual(2),
      });
      final after = surface({a: null, b: const MergeTileVisual(4)});
      final slid = ev(MergeTilesSlidVisual('E', {a: b}));
      final merged = ev(const MergeTilesMergedVisual(b, MergeTileVisual(4)));

      final timeline = MergeMoveTimeline.of(before, after, [slid, merged])!;

      // Act
      final sliding = timeline.slidingTilesAt(timeline.slideEnd * 0.5);
      final popping = timeline.poppingTilesAt(
        (timeline.slideEnd + timeline.mergeEnd) / 2,
      );

      // Assert
      expect(sliding, hasLength(1));
      expect(sliding.first.from, a);
      expect(sliding.first.to, b);
      expect(sliding.first.tile, const MergeTileVisual(2));
      expect(sliding.first.progress, inExclusiveRange(0.0, 1.0));
      expect(popping, hasLength(1));
      expect(popping.first.cell, b);
      expect(popping.first.tile, const MergeTileVisual(4));
      expect(popping.first.scale, greaterThan(1));
    });

    test('should_fade_and_scale_spawned_tiles_when_only_spawn_occurs', () {
      // Arrange
      const cell = '[0,0]';
      final before = surface({cell: null});
      final after = surface({cell: const MergeTileVisual(2)});
      final spawned = ev(
        const MergeTileSpawnedVisual(cell, MergeTileVisual(2)),
      );

      // Act
      final timeline = MergeMoveTimeline.of(before, after, [spawned])!;
      final spawning = timeline.spawningTilesAt(0.5);

      // Assert
      expect(timeline.duration, AppMotion.spawn);
      expect(spawning, hasLength(1));
      expect(spawning.first.cell, cell);
      expect(spawning.first.scale, inExclusiveRange(0.0, 1.2));
      expect(spawning.first.opacity, inExclusiveRange(0.0, 1.0));
    });
  });

  group('RN-POD-42 · MergeMoveTimeline of a power', () {
    test('should_slide_both_tiles_to_each_other_when_swapped', () {
      // Arrange
      const a = '[0,0]';
      const b = '[1,0]';
      final before = surface({
        a: const MergeTileVisual(2),
        b: const MergeTileVisual(4),
      });
      final after = surface({
        a: const MergeTileVisual(4),
        b: const MergeTileVisual(2),
      });
      final swapped = ev(const MergeTilesSwappedVisual(a, b));

      // Act
      final timeline = MergeMoveTimeline.of(before, after, [swapped])!;
      final sliding = timeline.slidingTilesAt(0.5);

      // Assert
      expect(timeline.duration, AppMotion.transfer);
      expect(timeline.hiddenCellsAt(0.5), {a, b});
      expect(sliding, hasLength(2));
      expect(
        sliding.map((s) => (s.from, s.to, s.tile)),
        containsAll([
          (a, b, const MergeTileVisual(2)),
          (b, a, const MergeTileVisual(4)),
        ]),
      );
    });

    test('should_shrink_swept_tiles_when_broom_is_used', () {
      // Arrange
      const a = '[0,0]';
      const b = '[1,0]';
      final before = surface({
        a: const MergeTileVisual(2),
        b: const MergeTileVisual(4),
      });
      final after = surface({a: null, b: null});
      final swept = ev(MergeTilesSweptVisual(const [a, b]));

      // Act
      final timeline = MergeMoveTimeline.of(before, after, [swept])!;
      final vanishing = timeline.vanishingTilesAt(0.5);

      // Assert
      expect(timeline.duration, AppMotion.clear);
      expect(timeline.hiddenCellsAt(0.5), {a, b});
      expect(vanishing.map((v) => v.cell), [a, b]);
      expect(vanishing.first.scale, lessThan(1));
      expect(vanishing.first.opacity, lessThan(1));
    });

    test('should_shrink_hammered_tile_when_hammer_is_used', () {
      // Arrange
      const cell = '[0,0]';
      final before = surface({cell: const MergeTileVisual(8)});
      final after = surface({cell: null});
      final hammered = ev(const MergeCellHammeredVisual(cell));

      // Act
      final timeline = MergeMoveTimeline.of(before, after, [hammered])!;
      final vanishing = timeline.vanishingTilesAt(0.5);

      // Assert
      expect(timeline.duration, AppMotion.clear);
      expect(vanishing.single.cell, cell);
      expect(vanishing.single.tile, const MergeTileVisual(8));
    });
  });
}
