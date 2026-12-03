import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../adapters/presentation/home/home_cubit.dart';
import '../adapters/presentation/levels/level_select_cubit.dart';
import '../frameworks/l10n/app_localizations.dart';
import '../frameworks/ui/navigation/app_navigator.dart';
import '../frameworks/ui/navigation/app_route.dart';
import '../frameworks/ui/screens/home/home_game.dart';
import '../frameworks/ui/screens/home/home_screen.dart';
import '../frameworks/ui/screens/levels/level_select_screen.dart';
import '../frameworks/ui/screens/placeholder/placeholder_screen.dart';
import 'game_catalog.dart';
import 'game_launcher.dart';
import 'registries.dart';

/// Builds the screen of each [route] (D-149): one exhaustive `switch`, so a
/// new route that is not built here does not compile.
///
/// Until their stories arrive, a game whose module is not registered, and
/// its level selection (HF-01, HM-01), and the settings (NAV-02) open a
/// [PlaceholderScreen].
Widget pageFor(GetIt getIt, AppRoute route) {
  final navigator = getIt<AppNavigator>();
  return switch (route) {
    HomeRoute() => BlocProvider(
      create: (_) => HomeCubit(
        gameIds: [for (final game in gameCatalog) game.gameId],
        topologyId: defaultTopology,
        getProgress: getIt<AspectChain>().wrap(
          GetProgressUseCase(
            getIt<IProgressRepository>(),
            getIt<IProfileRepository>(),
          ),
          name: 'GetProgress',
        ),
      )..load(),
      child: HomeScreen(games: gameCatalog, navigator: navigator),
    ),
    GameRoute(:final gameId, :final levelId)
        when getIt<VariantRegistry>().contains(gameId) =>
      openGame(getIt, gameId, levelId: levelId),
    LevelSelectRoute(:final gameId)
        when getIt<VariantRegistry>().contains(gameId) =>
      BlocProvider(
        create: (_) => LevelSelectCubit(
          game: GameKey(gameId, defaultTopology),
          loadLevels: getIt<AspectChain>().wrap(
            LoadLevelsUseCase(
              getIt<ILevelRepository>(),
              getIt<IProgressRepository>(),
              getIt<IProfileRepository>(),
            ),
            name: 'LoadLevels',
          ),
        )..load(),
        child: LevelSelectScreen(
          game: _catalogEntry(gameId),
          navigator: navigator,
        ),
      ),
    GameRoute(:final gameId) || LevelSelectRoute(:final gameId) => _Placeholder(
      titleOf: _catalogEntry(gameId).titleOf,
      navigator: navigator,
    ),
    SettingsRoute() => _Placeholder(
      titleOf: (texts) => texts.settingsTitle,
      navigator: navigator,
    ),
  };
}

HomeGame _catalogEntry(String gameId) =>
    gameCatalog.firstWhere((game) => game.gameId == gameId);

/// A [PlaceholderScreen] with its localized title.
final class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.titleOf, required this.navigator});

  final GameText titleOf;
  final AppNavigator navigator;

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
    title: titleOf(AppLocalizations.of(context)),
    onBack: () => navigator.back(context),
  );
}
