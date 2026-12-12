import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/frameworks/audio/app_sounds.dart';
import 'package:hexablock_app/frameworks/audio/event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_event_sounds.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _cell = HexCoord(0, 0);
const _direction = Direction('N', axis: Axis('column'), forward: false);

void main() {
  group('D-199 · what each event sounds like', () {
    test('should_sound_the_placed_piece_and_the_cleared_lines_in_lines', () {
      // Arrange
      const sounds = LinesEventSounds();
      final events = <GameEvent<HexCoord>>[
        PiecePlaced(0, {_cell}),
        LinesCleared(
          [
            [_cell],
          ],
          {_cell},
          streak: 1,
        ),
        TrayRefilled(const []),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [AppSounds.place, AppSounds.pop, null]);
    });

    test('should_sound_the_stack_each_transfer_and_each_goal_in_sort', () {
      // Arrange
      const sounds = SortEventSounds();
      final stack = ColorStackMother.of('GG');
      final events = <GameEvent<HexCoord>>[
        StackPlaced(_cell, stack),
        const StackTransferred(_cell, _cell, ColorStackMother.red, 2),
        const GoalCompleted(_cell, ColorStackMother.red, 10),
        StackOffered(stack),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [AppSounds.place, AppSounds.pop, AppSounds.pop, null]);
    });

    test('should_sound_only_the_merges_in_merge', () {
      // Arrange
      const sounds = MergeEventSounds();
      final events = <GameEvent<HexCoord>>[
        TilesSlid(_direction, const {}),
        TilesMerged(_cell, Tile(4)),
        TileSpawned(_cell, Tile(2)),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [null, AppSounds.pop, null]);
    });

    test('should_sound_each_power_of_merge_when_it_changes_the_board', () {
      // Arrange
      const sounds = MergeEventSounds();
      final events = <GameEvent<HexCoord>>[
        const CellHammered(_cell),
        TilesSwept(const [_cell]),
        const TilesSwapped(_cell, HexCoord(1, 0)),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert: RN-POD-42
      expect(heard, [AppSounds.pop, AppSounds.pop, AppSounds.place]);
    });

    test('should_sound_each_power_of_lines_sort_and_fit', () {
      // Arrange
      const stack = <GameEvent<HexCoord>>[
        StacksSwapped(_cell, HexCoord(1, 0)),
        StackDiscarded(),
      ];
      final lines = <GameEvent<HexCoord>>[
        LinesPowerApplied(const PowerSpec('lines-tray')),
      ];
      final fit = <GameEvent<HexCoord>>[
        FitPowerApplied(const PowerSpec('fit-eye')),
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
      final events = <GameEvent<HexCoord>>[
        const PhaseChanged(ResolvingPhase(), VictoryPhase(canContinue: false)),
        const PhaseChanged(ResolvingPhase(), GameOverPhase()),
        const PhaseChanged(ResolvingPhase(), PlayingPhase()),
        const ScoreChanged(0, 10),
      ];

      // Act
      final heard = events.map(sounds.soundOf);

      // Assert
      expect(heard, [AppSounds.victory, AppSounds.defeat, null, null]);
    });
  });

  group('D-166 · every sound is an asset', () {
    testWidgets('should_find_the_file_of_every_sound_that_can_be_played', (
      tester,
    ) async {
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
      final missing = sounds.where((sound) => !File(sound.asset).existsSync());

      // Assert
      expect(missing, isEmpty);
    });
  });
}
