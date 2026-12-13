import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/game/level_catalog_handoff.dart';
import 'package:hexablock_app/config/game_exits_wiring.dart';
import 'package:hexablock_app/frameworks/ui/game/game_exits.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_route.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('T-37 · D-228', () {
    testWidgets(
      'should_reuse_restarted_catalog_handoff_when_remounting_exits_on_resumed_route',
      (tester) async {
        // Arrange
        final driver = _GameExitsWiringDriver(tester);
        addTearDown(driver.dispose);
        await driver.givenResumedRouteWithInitialResolution();
        driver
          ..givenRestartRecordedCatalog(['fit-hex-001', 'fit-hex-002'])
          ..givenResolverFailsNextCalls();

        // Act
        await driver.whenGameReloadsRemountsAndOpensNextLevel('fit-hex-001');

        // Assert
        driver
          ..thenResolverWasCalled(1)
          ..thenNavigatedToGame('fit-hex-002');
      },
    );
  });
}

final class _GameExitsWiringDriver {
  _GameExitsWiringDriver(this.tester);

  final WidgetTester tester;
  final _getIt = GetIt.asNewInstance();
  final _handoff = LevelCatalogHandoff();
  final _resolver = _RecordingResolver();
  final _levelId = ValueNotifier<String?>('fit-hex-001');
  GameExits? _exits;

  Future<void> givenResumedRouteWithInitialResolution() async {
    _getIt
      ..registerSingleton(
        AppNavigator(
          (route) => switch (route) {
            GameRoute(:final levelId) => Text('game:$levelId'),
            _ => const SizedBox.shrink(),
          },
        ),
      )
      ..registerSingleton(_handoff)
      ..registerSingleton<ICommandService<NextLevelQuery, NextLevelResolution>>(
        _resolver,
      );

    await tester.pumpWidget(
      MaterialApp(
        home: gameWithExits(
          _getIt,
          const GameRoute('hexa-fit', resume: true, hasLevelSelection: true),
          ValueListenableBuilder<String?>(
            valueListenable: _levelId,
            builder: (context, levelId, _) {
              if (levelId == null) {
                return const SizedBox.shrink();
              }
              return GameExits.maybeOf(context)!.forLevel!(
                levelId,
                Builder(
                  builder: (innerContext) {
                    _exits = GameExits.maybeOf(innerContext);
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
          topologyId: 'hex',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void givenRestartRecordedCatalog(List<String> levelIds) {
    _handoff.record(const GameKey('hexa-fit', 'hex'), [
      for (var i = 0; i < levelIds.length; i++)
        LevelDefinition(
          id: levelIds[i],
          gameId: 'hexa-fit',
          order: i + 1,
          version: 1,
          topology: 'hex',
          name: {'es': levelIds[i]},
          variant: const <String, Object?>{},
        ),
    ]);
  }

  void givenResolverFailsNextCalls() {
    _resolver.fail = true;
  }

  Future<void> whenGameReloadsRemountsAndOpensNextLevel(String levelId) async {
    _levelId.value = null;
    await tester.pump();
    _levelId.value = levelId;
    await tester.pumpAndSettle();
    _exits?.toNextLevel?.call();
    await tester.pumpAndSettle();
  }

  void thenResolverWasCalled(int count) {
    expect(_resolver.calls, count);
  }

  void thenNavigatedToGame(String levelId) {
    expect(find.text('game:$levelId'), findsOneWidget);
  }

  Future<void> dispose() async {
    _levelId.dispose();
    await _getIt.reset();
  }
}

final class _RecordingResolver
    implements ICommandService<NextLevelQuery, NextLevelResolution> {
  int calls = 0;
  bool fail = false;

  @override
  Future<Either<AppFailure, NextLevelResolution>> execute(
    NextLevelQuery command,
  ) async {
    calls++;
    if (fail) return const Left(PersistenceFailure());
    return const Right(NextLevelAvailable('fit-hex-002'));
  }
}
