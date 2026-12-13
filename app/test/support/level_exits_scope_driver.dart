import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_cubit.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_presentation_models.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/game/game_endings.dart';
import 'package:hexablock_app/frameworks/ui/game/game_exits.dart';
import 'package:hexablock_app/frameworks/ui/game/level_exits_scope.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_endings.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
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
  bool _mountDirectlyAsRoot = false;
  Locale _locale = const Locale('es');
  int _levelOrder = 1;
  String? _fitVictoryTitle;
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

  /// Mounts the scope as the root route so `navigator.back` returns `false`.
  LevelExitsScopeDriver givenMountedAsRootRoute() {
    _mountDirectlyAsRoot = true;
    return this;
  }

  /// Uses [locale] for localized widgets such as Fit victory titles.
  LevelExitsScopeDriver givenLocale(Locale locale) {
    _locale = locale;
    return this;
  }

  /// The finished level is number [order] of the collection.
  LevelExitsScopeDriver givenLevelOrder(int order) {
    _levelOrder = order;
    return this;
  }

  /// Precondition: mounts [LevelExitsScope] before a user interaction `when*`.
  Future<LevelExitsScopeDriver> givenMounted() => whenMounted();

  /// Mounts [LevelExitsScope] inside a minimal navigation host.
  Future<LevelExitsScopeDriver> whenMounted() async {
    late final AppNavigator navigator;
    navigator = AppNavigator(
      (route) => Scaffold(
        body: Text(switch (route) {
          HomeRoute() => 'home',
          LevelSelectRoute(:final gameId) => 'select:$gameId',
          GameRoute(:final levelId) => 'game:$levelId',
          AccountRoute() => 'account',
          ShopRoute() => 'shop',
          _ => 'other',
        }),
      ),
    );
    _cubit = LevelExitsCubit(
      resolveNextLevel: _resolver,
      game: const GameKey('hexa-fit', 'hex'),
      levelId: 'fit-hex-001',
    );
    unawaited(_cubit.load());

    Widget buildScope() => BlocProvider.value(
      value: _cubit,
      child: LevelExitsScope(
        navigator: navigator,
        hasLevelSelection: _hasLevelSelection,
        gameId: 'hexa-fit',
        levelId: 'fit-hex-001',
        child: Builder(
          builder: (inner) {
            _captured = GameExits.maybeOf(inner);
            final texts = AppLocalizations.of(inner);
            _fitVictoryTitle = fitEndings().victoryTitleOf!(
              SheetData(
                context: inner,
                texts: texts,
                score: 0,
                accent: const Color(0xFF000000),
                record: null,
                state: FitExtraVisual(
                  levelOrder: _levelOrder,
                  playedTime: const Duration(seconds: 10),
                  moves: 3,
                  thresholdsMoves: 5,
                  thresholdsTime: const Duration(seconds: 30),
                  stars: const FitStarsVisual(forMoves: true, forTime: true),
                  pieces: const [],
                  levelModifiers: const [],
                ),
                bestAttempt: null,
              ),
            );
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
                TextButton(
                  key: const ValueKey('retry'),
                  onPressed: _captured?.toRetryLevel,
                  child: const Text('retry'),
                ),
                TextButton(
                  key: const ValueKey('menu'),
                  onPressed: _captured?.toMenu,
                  child: const Text('menu'),
                ),
                TextButton(
                  key: const ValueKey('signIn'),
                  onPressed: () => _captured?.toSignIn?.call(),
                  child: const Text('signIn'),
                ),
                TextButton(
                  key: const ValueKey('shop'),
                  onPressed: () => _captured?.toShop?.call(),
                  child: const Text('shop'),
                ),
              ],
            );
          },
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: _locale,
        localizationsDelegates: HexaBlockApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HexaTheme.crema(),
        home: _mountDirectlyAsRoot
            ? buildScope()
            : Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => buildScope()),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
      ),
    );
    if (_mountDirectlyAsRoot) {
      await tester.pump();
    } else {
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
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

  /// Taps the retry action.
  Future<void> whenRetryTapped() async {
    await tester.tap(find.byKey(const ValueKey('retry')));
    await tester.pumpAndSettle();
  }

  /// Taps the menu action.
  Future<void> whenMenuTapped() async {
    await tester.tap(find.byKey(const ValueKey('menu')));
    await tester.pumpAndSettle();
  }

  /// Taps "all levels" when `back` returns `false`, then taps "retry".
  Future<void> whenLevelsFailsToPopAndRetryIsTapped() async {
    await tester.tap(find.byKey(const ValueKey('levels')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('retry')));
    await tester.pumpAndSettle();
  }

  /// Taps "menu" (leaving) and then attempts `toSignIn` and `toShop`.
  Future<void> whenLeavingToMenuBlocksSignInAndShop() async {
    _captured?.toMenu?.call();
    await _captured?.toSignIn?.call();
    await _captured?.toShop?.call();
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

  /// The route navigated to [levelId].
  void thenNavigatedToGame(String levelId) {
    expect(find.text('game:$levelId'), findsOneWidget);
  }

  /// The route navigated back to the root host (Home).
  void thenNavigatedToHome() {
    expect(find.text('open'), findsOneWidget);
  }

  /// Neither account nor shop was pushed.
  void thenSignInAndShopWereNotOpened() {
    expect(find.text('account'), findsNothing);
    expect(find.text('shop'), findsNothing);
  }

  /// The Fit victory title resolved to [expected].
  void thenFitVictoryTitleIs(String expected) {
    expect(_fitVictoryTitle, expected);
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
