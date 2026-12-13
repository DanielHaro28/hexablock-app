import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_presentation_models.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/frameworks/audio/app_sounds.dart';
import 'package:hexablock_app/frameworks/audio/event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_event_sounds.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _cell = '[0,0]';

void main() {
  group('D-199 · what each event sounds like', () {
    test(
      'should_sound_placed_piece_and_cleared_lines_when_lines_events_play',
      () {
        // Arrange
        const sounds = LinesEventSounds();
        final events = <GameEventViewModel<LinesEventVisual>>[
          VariantEventViewModel(LinesPiecePlacedVisual(0, const {_cell})),
          VariantEventViewModel(
            LinesLinesClearedVisual(
              const [
                [_cell],
              ],
              const {_cell},
              streak: 1,
            ),
          ),
          VariantEventViewModel(LinesTrayRefilledVisual(const [])),
        ];

        // Act
        final heard = events.map(sounds.soundOf);

        // Assert
        expect(heard, [AppSounds.place, AppSounds.pop, null]);
      },
    );

    test('should_sound_stack_transfer_and_goal_when_sort_events_play', () {
      // Arrange
      const sounds = SortEventSounds();
      final stack = SortStackVisual(const [
        SortTileColorVisual('green'),
        SortTileColorVisual('green'),
      ]);
      final events = <GameEventViewModel<SortEventVisual>>[
        VariantEventViewModel(SortStackPlacedVisual(_cell, stack)),
        const VariantEventViewModel(
          SortStackTransferredVisual(
            _cell,
            _cell,
            SortTileColorVisual('red'),
            2,
          ),
        ),
        const VariantEventViewModel(
          SortGoalCompletedVisual(_cell, SortTileColorVisual('red'), 10),
        ),
        VariantEventViewModel(SortStackOfferedVisual(stack)),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [AppSounds.place, AppSounds.pop, AppSounds.pop, null]);
    });

    test('should_sound_only_merges_when_merge_events_play', () {
      // Arrange
      const sounds = MergeEventSounds();
      final events = <GameEventViewModel<MergeEventVisual>>[
        VariantEventViewModel(MergeTilesSlidVisual('N', const {})),
        const VariantEventViewModel(
          MergeTilesMergedVisual(_cell, MergeTileVisual(4)),
        ),
        const VariantEventViewModel(
          MergeTileSpawnedVisual(_cell, MergeTileVisual(2)),
        ),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [null, AppSounds.pop, null]);
    });

    test('should_sound_merge_powers_when_they_change_the_board', () {
      // Arrange
      const sounds = MergeEventSounds();
      final events = <GameEventViewModel<MergeEventVisual>>[
        const VariantEventViewModel(MergeCellHammeredVisual(_cell)),
        VariantEventViewModel(MergeTilesSweptVisual(const [_cell])),
        const VariantEventViewModel(MergeTilesSwappedVisual(_cell, '[1,0]')),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert: RN-POD-42
      expect(heard, [AppSounds.pop, AppSounds.pop, AppSounds.place]);
    });

    test('should_sound_each_power_of_lines_sort_and_fit', () {
      // Arrange
      const stack = <GameEventViewModel<SortEventVisual>>[
        VariantEventViewModel(SortStacksSwappedVisual(_cell, '[1,0]')),
        VariantEventViewModel(SortStackDiscardedVisual()),
      ];
      final lines = <GameEventViewModel<LinesEventVisual>>[
        VariantEventViewModel(LinesPowerAppliedVisual('lines-tray', const [])),
      ];
      const fit = <GameEventViewModel<FitEventVisual>>[
        VariantEventViewModel(FitPowerAppliedVisual('fit-eye')),
      ];

      // Act
      final heard = [
        ...lines.map(const LinesEventSounds().soundOf),
        ...stack.map(const SortEventSounds().soundOf),
        ...fit.map(const FitEventSounds().soundOf),
      ];

      // Assert: RN-POD-42
      expect(heard, [
        AppSounds.pop,
        AppSounds.place,
        AppSounds.place,
        AppSounds.pop,
      ]);
    });

    test('should_sound_the_end_of_the_game_and_no_other_engine_event', () {
      // Arrange
      const sounds = CommonEventSounds();
      const events = <GameEventViewModel<Object?>>[
        PhaseChangedViewModel(
          ResolvingViewModel(),
          VictoryViewModel(canContinue: false),
        ),
        PhaseChangedViewModel(ResolvingViewModel(), GameOverViewModel()),
        PhaseChangedViewModel(ResolvingViewModel(), PlayingViewModel()),
        ScoreChangedViewModel(0, 10),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [AppSounds.victory, AppSounds.defeat, null, null]);
    });
  });

  group('D-166 · every sound is an asset', () {
    testWidgets(
      'should_find_every_playable_sound_asset_when_dependencies_register',
      (tester) async {
        // Arrange: what the app registers, so a new variant is covered too
        final getIt = GetIt.asNewInstance();
        addTearDown(getIt.reset);
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        await tester.runAsync(
          () => registerDependencies(
            getIt,
            rootBundle,
            databaseExecutor: NativeDatabase.memory(),
            logger: FakeLogger(),
          ),
        );
        final sounds = {AppSounds.music, ...effectsOf(getIt)};

        // Act
        final missing = sounds.where(
          (sound) => !File(sound.asset).existsSync(),
        );

        // Assert
        expect(missing, isEmpty);
      },
    );
  });
}
