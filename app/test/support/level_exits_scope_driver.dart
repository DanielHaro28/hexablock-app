import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_cubit.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/game/game_exits.dart';
import 'package:hexablock_app/frameworks/ui/game/level_exits_scope.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_route.dart';
import 'package:material_ui/material_ui.dart';

/// Drives [LevelExitsScope] in widget tests (D-176, T-37).
final class LevelExitsScopeDriver {
  LevelExitsScopeDriver(this.tester);

  final WidgetTester tester;
  final _resolver = _ControllableResolver();
  GameExits? _captured;
  bool _hasLevelSelection = true;
  late LevelExitsCubit _cubit;

  /// Resolution will stay pending until [whenSettledWith] is called.
  LevelExitsScopeDriver givenPendingResolution() {
    _resolver.completer = Completer<Either<AppFailure, NextLevelResolution>>();
    return this;
  }

  /// Resolution returns [result].
  LevelExitsScopeDriver givenResolution(
    Either<AppFailure, NextLevelResolution> result,
  ) {
    _resolver.fixed = result;
    return this;
  }

  /// The game was opened directly from Home without level selection underneath.
  LevelExitsScopeDriver givenNoLevelSelectionUnderneath() {
    _hasLevelSelection = false;
    return this;
  }

  /// Mounts [LevelExitsScope] inside a minimal navigation host.
  Future<LevelExitsScopeDriver> whenMounted() async {
    late final AppNavigator navigator;
    navigator = AppNavigator(
      (route) => Scaffold(
        body: Text(
          switch (route) {
            HomeRoute() => 'home',
            LevelSelectRoute(:final gameId) => 'select:$gameId',
            GameRoute(:final levelId) => 'game:$levelId',
            _ => 'other',
          },
        ),
      ),
    );
    _cubit = LevelExitsCubit(
      resolveNextLevel: _resolver,
      game: const GameKey('hexa-fit', 'hex'),
      levelId: 'fit-hex-001',
    );
    unawaited(_cubit.load());

    await tester.pumpWidget(
      MaterialApp(
        theme: HexaTheme.crema(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider.value(
                    value: _cubit,
                    child: LevelExitsScope(
                      navigator: navigator,
                      hasLevelSelection: _hasLevelSelection,
                      gameId: 'hexa-fit',
                      levelId: 'fit-hex-001',
                      child: Builder(
                        builder: (inner) {
                          _captured = GameExits.maybeOf(inner);
                          return Column(
                            children: [
                              TextButton(
                                key: const ValueKey('next'),
                                onPressed: _captured?.toNextLevel,
                                child: const Text('next'),
                              ),
                              TextButton(
                                key: const ValueKey('levels'),
                                onPressed: _captured?.toLevels,
                                child: const Text('levels'),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    return this;
  }

  /// Completes a pending resolution and pumps.
  Future<void> whenSettledWith(
    Either<AppFailure, NextLevelResolution> result,
  ) async {
    _resolver.completer!.complete(result);
    await tester.pump();
  }

  /// Taps the "all levels" action twice in a row.
  Future<void> whenAllLevelsTappedTwice() async {
    final levels = find.byKey(const ValueKey('levels'));
    await tester.tap(levels);
    await tester.tap(levels, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  /// `GameExits.isLastLevel` is [expected].
  void thenIsLastLevelIs(bool expected) {
    expect(_captured?.isLastLevel, expected);
  }

  /// `GameExits.toLevels` is available (`true`) or null (`false`).
  void thenToLevelsIsAvailable(bool expected) {
    expect(_captured?.toLevels != null, expected);
  }

  /// `GameExits.toNextLevel` is available (`true`) or null (`false`).
  void thenToNextLevelIsAvailable(bool expected) {
    expect(_captured?.toNextLevel != null, expected);
  }

  /// The route navigated to level selection for `hexa-fit`.
  void thenNavigatedToLevelSelection() {
    expect(find.text('select:hexa-fit'), findsOneWidget);
  }

  Future<void> dispose() async {
    final completer = _resolver.completer;
    if (completer != null && !completer.isCompleted) {
      completer.complete(const Right(LastLevelReached()));
    }
    await _cubit.close();
  }
}

final class _ControllableResolver
    implements ICommandService<NextLevelQuery, NextLevelResolution> {
  Either<AppFailure, NextLevelResolution> fixed = const Right(
    LastLevelReached(),
  );
  Completer<Either<AppFailure, NextLevelResolution>>? completer;

  @override
  Future<Either<AppFailure, NextLevelResolution>> execute(
    NextLevelQuery command,
  ) => completer?.future ?? Future.value(fixed);
}
