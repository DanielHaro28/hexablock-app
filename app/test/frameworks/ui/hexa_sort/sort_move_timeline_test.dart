import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_presentation_models.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_move_timeline.dart';

void main() {
  const red = SortTileColorVisual('red');
  const green = SortTileColorVisual('green');
  const blue = SortTileColorVisual('blue');
  const yellow = SortTileColorVisual('yellow');

  SortStackVisual stack(String letters) => SortStackVisual([
    for (final ch in letters.split(''))
      switch (ch) {
        'R' => red,
        'G' => green,
        'B' => blue,
        'Y' => yellow,
        _ => throw ArgumentError(ch),
      },
  ]);

  BoardSurface<String, SortStackVisual> surface(
    Map<String, SortStackVisual?> entries,
  ) => BoardSurface.fromEntries(entries.keys, (k) => entries[k]);

  GameEventViewModel<SortEventVisual> ev(SortEventVisual event) =>
      VariantEventViewModel<SortEventVisual>(event);

  group('T-27 · SortMoveTimeline', () {
    test('should_return_null_when_no_sort_events_occurred', () {
      // Arrange
      final board = surface({'[0,0]': null});

      // Act
      final timeline = SortMoveTimeline.of(
        board,
        board,
        const <GameEventViewModel<SortEventVisual>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_hide_placed_cell_and_emit_place_cue_when_stack_is_placed', () {
      // Arrange
      final placedStack = stack('BR');
      const target = '[0,0]';
      final before = surface({target: null});
      final after = surface({target: placedStack});
      final placed = ev(SortStackPlacedVisual(target, placedStack));

      // Act
      final timeline = SortMoveTimeline.of(before, after, [placed]);

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place);
      expect(timeline.cues.map((c) => c.event), [placed]);
      expect(timeline.cues.first.at, 0);
      expect(timeline.hiddenCellsAt(0.5), {target});
      expect(timeline.placingStackAt(0.25)?.cell, target);
      expect(timeline.placingStackAt(0.25)?.stack, placedStack);
      expect(timeline.hiddenCellsAt(1.0), isEmpty);
    });

    test(
      'should_stagger_flying_tiles_with_real_layer_heights_and_180_flip_when_'
      'transfer_plays',
      () {
        // Arrange
        const origin = '[0,0]';
        const destination = '[1,0]';
        final before = surface({origin: null, destination: stack('GY')});
        final after = surface({origin: stack('R'), destination: stack('GYYY')});
        final placed = ev(SortStackPlacedVisual(origin, stack('RYY')));
        final transfer = ev(
          const SortStackTransferredVisual(origin, destination, yellow, 2),
        );

        // Act
        final timeline = SortMoveTimeline.of(before, after, [
          placed,
          transfer,
        ])!;
        final totalUs = timeline.duration.inMicroseconds;
        final placeEnd = AppMotion.place.inMicroseconds / totalUs;
        final midFirstFlight =
            (AppMotion.place + AppMotion.tileInterval).inMicroseconds / totalUs;

        // Assert
        expect(timeline.cues.map((c) => c.event), [placed, transfer]);
        expect(timeline.cues[1].at, closeTo(placeEnd, 1e-6));

        final flying = timeline.flyingTilesAt(midFirstFlight);
        expect(flying, hasLength(2));
        expect(flying[0].from, origin);
        expect(flying[0].to, destination);
        expect(flying[0].color, yellow);
        expect(flying[0].fromLayer, 2);
        expect(flying[0].toLayer, 2);
        expect(flying[0].flipAngle, inExclusiveRange(0.0, 3.1416));
        expect(flying[1].fromLayer, 1);
        expect(flying[1].toLayer, 3);
        expect(flying[0].progress, greaterThan(flying[1].progress));
      },
    );

    test('should_update_origin_on_launch_and_destination_on_landing_when_tiles_'
        'fly', () {
      // Arrange
      const origin = '[0,0]';
      const destination = '[1,0]';
      final before = surface({origin: null, destination: stack('GY')});
      final after = surface({origin: stack('R'), destination: stack('GYYY')});
      final placed = ev(SortStackPlacedVisual(origin, stack('RYY')));
      final transfer = ev(
        const SortStackTransferredVisual(origin, destination, yellow, 2),
      );
      final timeline = SortMoveTimeline.of(before, after, [placed, transfer])!;
      final totalUs = timeline.duration.inMicroseconds;
      final whileBothInAir =
          (AppMotion.place +
                  AppMotion.tileInterval +
                  const Duration(milliseconds: 20))
              .inMicroseconds /
          totalUs;
      final afterFirstLanded =
          (AppMotion.place +
                  AppMotion.transfer +
                  const Duration(milliseconds: 10))
              .inMicroseconds /
          totalUs;

      // Act
      final boardMid = timeline.boardAt(whileBothInAir);
      final boardAfterFirst = timeline.boardAt(afterFirstLanded);

      // Assert
      expect(boardMid.cell(origin), stack('R'));
      expect(boardMid.cell(destination), stack('GY'));
      expect(boardAfterFirst.cell(origin), stack('R'));
      expect(boardAfterFirst.cell(destination), stack('GYY'));
    });

    test('should_sequence_place_transfer_goal_and_followup_transfer_with_cues_'
        'when_cascade_runs', () {
      // Arrange
      const origin = '[1,-1]';
      const neighbor = '[2,-2]';
      final before = surface({origin: null, neighbor: stack('GYYYYYYY')});
      final after = surface({origin: stack('GGGG'), neighbor: null});
      final placed = ev(SortStackPlacedVisual(origin, stack('GGGYYY')));
      final firstTransfer = ev(
        const SortStackTransferredVisual(origin, neighbor, yellow, 3),
      );
      final goal = ev(const SortGoalCompletedVisual(neighbor, yellow, 10));
      final secondTransfer = ev(
        const SortStackTransferredVisual(neighbor, origin, green, 1),
      );

      // Act
      final timeline = SortMoveTimeline.of(before, after, [
        placed,
        firstTransfer,
        goal,
        secondTransfer,
      ])!;

      // Assert
      expect(timeline.cues.map((c) => c.event), [
        placed,
        firstTransfer,
        goal,
        secondTransfer,
      ]);
      for (var i = 1; i < timeline.cues.length; i++) {
        expect(timeline.cues[i].at, greaterThan(timeline.cues[i - 1].at));
      }
    });

    test('should_lift_flash_and_shrink_goal_block_while_keeping_remaining_'
        'tiles_when_goal_completes', () {
      // Arrange
      const origin = '[1,-1]';
      const neighbor = '[2,-2]';
      final before = surface({origin: null, neighbor: stack('GYYYYYYY')});
      final after = surface({origin: stack('GGG'), neighbor: stack('G')});
      final placed = ev(SortStackPlacedVisual(origin, stack('GGGYYY')));
      final transfer = ev(
        const SortStackTransferredVisual(origin, neighbor, yellow, 3),
      );
      final goal = ev(const SortGoalCompletedVisual(neighbor, yellow, 10));
      final timeline = SortMoveTimeline.of(before, after, [
        placed,
        transfer,
        goal,
      ])!;
      final goalStart = timeline.cues[2].at;
      final midGoal = (goalStart + 1.0) / 2;

      // Act
      final clearing = timeline.clearingGoalAt(midGoal);
      final boardDuringGoal = timeline.boardAt(midGoal);

      // Assert
      expect(clearing, isNotNull);
      expect(clearing!.cell, neighbor);
      expect(clearing.color, yellow);
      expect(clearing.count, 10);
      expect(clearing.baseLayer, 1);
      expect(clearing.liftProgress, greaterThan(0));
      expect(clearing.scale, inExclusiveRange(0.0, 1.0));
      expect(clearing.opacity, inExclusiveRange(0.0, 1.0));
      expect(boardDuringGoal.cell(neighbor), stack('G'));
    });

    test('should_return_null_when_events_do_not_match_final_board', () {
      // Arrange
      final board = surface({'[0,0]': null, '[1,0]': null});
      final bogusTransfer = ev(
        const SortStackTransferredVisual('[0,0]', '[1,0]', red, 3),
      );

      // Act
      final timeline = SortMoveTimeline.of(board, board, [bogusTransfer]);

      // Assert
      expect(timeline, isNull);
    });

    test('should_return_null_when_a_stack_is_removed_by_hammer', () {
      // Arrange
      const cell = '[0,0]';
      final before = surface({cell: stack('BR')});
      final after = surface({cell: null});

      // Act
      final timeline = SortMoveTimeline.of(before, after, [
        ev(const SortStackRemovedVisual(cell)),
      ]);

      // Assert
      expect(timeline, isNull);
    });

    test(
      'should_animate_cascade_from_swapped_board_when_stacks_are_swapped',
      () {
        // Arrange
        const first = '[0,0]';
        const second = '[1,0]';
        const neighbor = '[0,1]';
        final before = surface({
          first: stack('G'),
          second: stack('RRR'),
          neighbor: stack('R'),
        });
        final after = surface({
          first: stack('RRRR'),
          second: stack('G'),
          neighbor: null,
        });
        final swap = ev(const SortStacksSwappedVisual(first, second));
        final transfer = ev(
          const SortStackTransferredVisual(neighbor, first, red, 1),
        );

        // Act
        final timeline = SortMoveTimeline.of(before, after, [swap, transfer]);

        // Assert
        expect(timeline, isNotNull);
        expect(timeline!.cues.map((c) => c.event), [transfer]);
        expect(timeline.boardAt(0.0).cell(first), stack('RRR'));
        expect(timeline.boardAt(0.0).cell(second), stack('G'));
        expect(timeline.boardAt(1.0).cell(first), stack('RRRR'));
      },
    );
  });
}
