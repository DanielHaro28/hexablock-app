import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/theme/app_sizes.dart';
import 'package:hexablock_app/frameworks/ui/game_cubit_bridge.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_move_timeline.dart';

void main() {
  group('T-26 · MergeMoveTimeline', () {
    test('should_return_null_when_no_merge_events_occurred', () {
      // Arrange
      final previous = MergeStateMother.exampleHm4();

      // Act
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(previous.board),
        previous,
        const <GameEvent<HexCoord>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_compute_slide_merge_and_spawn_phases_with_cues_when_all_events_present', () {
      // Arrange
      final before = MergeStateMother.row([2, null, 2, null, null]);
      final after = MergeStateMother.state(
        tiles: {const HexCoord(2, 0): 4, const HexCoord(-2, 0): 2},
        score: 4,
      );
      final slid = TilesSlid<HexCoord>(HexTopology.east, {
        const HexCoord(-2, 0): const HexCoord(2, 0),
        const HexCoord(0, 0): const HexCoord(2, 0),
      });
      final merged = TilesMerged<HexCoord>(const HexCoord(2, 0), Tile(4));
      final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));

      // Act
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [slid, merged, spawned],
      );

      // Assert
      expect(timeline, isNotNull);
      expect(
        timeline!.duration,
        AppMotion.transfer + AppMotion.mergePop + AppMotion.spawn,
      );
      expect(timeline.cues.map((c) => c.event), [slid, merged, spawned]);
      expect(timeline.cues[0].at, 0);
      expect(timeline.cues[1].at, greaterThan(0));
      expect(timeline.cues[2].at, greaterThan(timeline.cues[1].at));
    });

    test(
      'should_interpolate_sliding_tiles_and_hide_origins_during_phase_one',
      () {
        // Arrange
        final before = MergeStateMother.row([2, null, null, null, null]);
        final after = MergeStateMother.state(
          tiles: {const HexCoord(2, 0): 2, const HexCoord(-2, 0): 2},
        );
        final slid = TilesSlid<HexCoord>(HexTopology.east, {
          const HexCoord(-2, 0): const HexCoord(2, 0),
        });
        final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));
        final timeline = MergeMoveTimeline.of(
          boardSurfaceOfBoard(before.board),
          after,
          [slid, spawned],
        )!;

        // Act
        final slidingAtMid = timeline.slidingTilesAt(0.25);
        final hiddenAtMid = timeline.hiddenCellsAt(0.25);

        // Assert
        expect(timeline.boardAt(0.25), boardSurfaceOfBoard(before.board));
        expect(hiddenAtMid, {const HexCoord(-2, 0)});
        expect(slidingAtMid, hasLength(1));
        expect(slidingAtMid.first.from, const HexCoord(-2, 0));
        expect(slidingAtMid.first.to, const HexCoord(2, 0));
        expect(slidingAtMid.first.tile, Tile(2));
        expect(slidingAtMid.first.progress, inExclusiveRange(0.0, 1.0));
      },
    );

    test('should_pop_merged_tiles_and_hide_spawns_during_phase_two', () {
      // Arrange
      final before = MergeStateMother.row([2, null, 2, null, null]);
      final after = MergeStateMother.state(
        tiles: {const HexCoord(2, 0): 4, const HexCoord(-2, 0): 2},
        score: 4,
      );
      final slid = TilesSlid<HexCoord>(HexTopology.east, {
        const HexCoord(-2, 0): const HexCoord(2, 0),
        const HexCoord(0, 0): const HexCoord(2, 0),
      });
      final merged = TilesMerged<HexCoord>(const HexCoord(2, 0), Tile(4));
      final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [slid, merged, spawned],
      )!;
      final midMerge = (timeline.slideEnd + timeline.mergeEnd) / 2;

      // Act
      final popping = timeline.poppingTilesAt(midMerge);
      final hidden = timeline.hiddenCellsAt(midMerge);

      // Assert
      expect(timeline.boardAt(midMerge), boardSurfaceOfBoard(after.board));
      expect(hidden, {const HexCoord(2, 0), const HexCoord(-2, 0)});
      expect(popping, hasLength(1));
      expect(popping.first.cell, const HexCoord(2, 0));
      expect(popping.first.tile, Tile(4));
      expect(popping.first.scale, closeTo(AppSizes.mergePopScale, 0.05));
      expect(popping.first.flashOpacity, greaterThan(0));
    });

    test('should_scale_and_fade_in_spawned_tiles_during_phase_three', () {
      // Arrange
      final before = MergeStateMother.row([2, null, null, null, null]);
      final after = MergeStateMother.state(
        tiles: {const HexCoord(2, 0): 2, const HexCoord(-2, 0): 2},
      );
      final slid = TilesSlid<HexCoord>(HexTopology.east, {
        const HexCoord(-2, 0): const HexCoord(2, 0),
      });
      final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [slid, spawned],
      )!;
      final midSpawn = (timeline.mergeEnd + 1) / 2;

      // Act
      final spawning = timeline.spawningTilesAt(midSpawn);
      final hidden = timeline.hiddenCellsAt(midSpawn);

      // Assert
      expect(timeline.boardAt(midSpawn), boardSurfaceOfBoard(after.board));
      expect(hidden, {const HexCoord(-2, 0)});
      expect(spawning, hasLength(1));
      expect(spawning.first.cell, const HexCoord(-2, 0));
      expect(spawning.first.tile, Tile(2));
      expect(spawning.first.scale, greaterThan(0));
      expect(spawning.first.opacity, inExclusiveRange(0.0, 1.0));
      expect(timeline.spawningTilesAt(1), isEmpty);
    });
  });

  group('RN-POD-42 · MergeMoveTimeline of a power', () {
    test('should_slide_both_tiles_into_each_other_when_the_swap_is_used', () {
      // Arrange
      final before = MergeStateMother.exampleHm7();
      final after = MergeStateMother.state(
        tiles: {const HexCoord(1, 0): 8, const HexCoord(2, 0): 4},
        score: 12,
      );
      const swapped = TilesSwapped(HexCoord(1, 0), HexCoord(2, 0));
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [swapped],
      )!;

      // Act
      final sliding = timeline.slidingTilesAt(0.5);

      // Assert
      expect(timeline.duration, AppMotion.transfer);
      expect(timeline.cues.map((cue) => cue.event), [swapped]);
      expect(timeline.hiddenCellsAt(0.5), {
        const HexCoord(1, 0),
        const HexCoord(2, 0),
      });
      expect(
        {for (final tile in sliding) tile.from: tile.to},
        {
          const HexCoord(1, 0): const HexCoord(2, 0),
          const HexCoord(2, 0): const HexCoord(1, 0),
        },
      );
    });

    test('should_shrink_the_tiles_taken_away_when_the_broom_is_used', () {
      // Arrange
      final before = MergeStateMother.exampleHm8();
      final after = MergeStateMother.state(
        tiles: {
          const HexCoord(1, 0): 8,
          const HexCoord(0, -1): 16,
          const HexCoord(0, 1): 4,
        },
        score: 40,
      );
      final swept = TilesSwept(const [
        HexCoord(1, -1),
        HexCoord(-1, 0),
        HexCoord(0, 0),
      ]);
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [swept],
      )!;

      // Act
      final vanishing = timeline.vanishingTilesAt(0.5);

      // Assert
      expect(timeline.duration, AppMotion.clear);
      expect(timeline.boardAt(0.5), boardSurfaceOfBoard(before.board));
      expect(timeline.hiddenCellsAt(0.5), swept.cells.toSet());
      expect(vanishing.map((tile) => tile.cell), swept.cells);
      expect(vanishing.first.tile, Tile(2));
      expect(vanishing.first.scale, inExclusiveRange(0.0, 1.0));
      expect(vanishing.first.opacity, inExclusiveRange(0.0, 1.0));
      expect(timeline.vanishingTilesAt(1), isEmpty);
    });

    test('should_shrink_the_tile_when_the_hammer_hits_it', () {
      // Arrange
      final before = MergeStateMother.exampleHm7();
      final after = MergeStateMother.state(
        tiles: {const HexCoord(2, 0): 8},
        score: 12,
      );
      const hammered = CellHammered(HexCoord(1, 0));
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [hammered],
      )!;

      // Act
      final vanishing = timeline.vanishingTilesAt(0.5);

      // Assert
      expect(timeline.cues.map((cue) => cue.event), [hammered]);
      expect(vanishing.single.cell, const HexCoord(1, 0));
      expect(vanishing.single.tile, Tile(4));
    });

    test('should_animate_nothing_when_the_hammer_breaks_a_stone', () {
      // Arrange
      final before = MergeStateMother.exampleHm9();
      final after = MergeStateMother.state(
        tiles: {const HexCoord(-2, 0): 2, const HexCoord(2, 0): 2},
      );

      // Act
      final timeline = MergeMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [const CellHammered(HexCoord(0, 0))],
      );

      // Assert
      expect(timeline, isNull);
    });
  });
}
