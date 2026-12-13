import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';

import '../adapters/presentation/game/level_catalog_handoff.dart';
import '../adapters/presentation/game/level_exits_cubit.dart';
import '../adapters/presentation/settings/active_cell_shape.dart';
import '../frameworks/ui/game/game_exits.dart';
import '../frameworks/ui/game/level_exits_scope.dart';
import '../frameworks/ui/navigation/app_navigator.dart';
import '../frameworks/ui/navigation/app_route.dart';

/// Wires [GameExits] for [route] around [game] (PRG-01, D-228, T-37).
Widget gameWithExits(
  GetIt getIt,
  GameRoute route,
  Widget game, {
  String? topologyId,
}) {
  final navigator = getIt<AppNavigator>();
  late final resolveNextLevel =
      getIt<ICommandService<NextLevelQuery, NextLevelResolution>>();
  final shape = topologyId ?? getIt<ActiveCellShape>().id;
  final handoff = getIt.isRegistered<LevelCatalogHandoff>()
      ? getIt<LevelCatalogHandoff>()
      : null;
  final gameKey = GameKey(route.gameId, shape);
  return Builder(
    builder: (context) => GameExits(
      toMenu: () => navigator.backToHome(context),
      toSignIn: () => navigator.pushIfCurrent(context, const AccountRoute()),
      toShop: () => navigator.pushIfCurrent(context, const ShopRoute()),
      forLevel: (levelId, child) => BlocProvider(
        key: ValueKey(levelId),
        create: (_) => LevelExitsCubit(
          resolveNextLevel: resolveNextLevel,
          game: gameKey,
          levelId: levelId,
          initialCatalog: route.resume ? null : handoff?.take(gameKey),
        )..load(),
        child: LevelExitsScope(
          navigator: navigator,
          hasLevelSelection: route.hasLevelSelection,
          gameId: route.gameId,
          levelId: levelId,
          child: child,
        ),
      ),
      child: game,
    ),
  );
}
