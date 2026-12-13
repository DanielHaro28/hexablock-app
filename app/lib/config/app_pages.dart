import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../adapters/presentation/account/account_cubit.dart';
import '../adapters/presentation/account/account_state.dart';
import '../adapters/presentation/account/sign_out_cubit.dart';
import '../adapters/presentation/home/home_cubit.dart';
import '../adapters/presentation/leaderboard/leaderboard_cubit.dart';
import '../adapters/presentation/levels/level_select_cubit.dart';
import '../adapters/presentation/settings/settings_cubit.dart';
import '../adapters/presentation/shop/shop_cubit.dart';
import '../adapters/presentation/wallet/wallet_cubit.dart';
import '../frameworks/l10n/app_localizations.dart';
import '../frameworks/ui/components/cell_shape_name.dart';
import '../frameworks/ui/navigation/app_navigator.dart';
import '../frameworks/ui/navigation/app_route.dart';
import '../frameworks/ui/screens/account/account_screen.dart';
import '../frameworks/ui/screens/home/home_game.dart';
import '../frameworks/ui/screens/home/home_screen.dart';
import '../frameworks/ui/screens/leaderboard/leaderboard_screen.dart';
import '../frameworks/ui/screens/levels/level_select_screen.dart';
import '../frameworks/ui/screens/placeholder/placeholder_screen.dart';
import '../frameworks/ui/screens/settings/settings_screen.dart';
import '../frameworks/ui/screens/shop/shop_screen.dart';
import 'active_cell_shape.dart';
import 'app_version.dart';
import 'game_catalog.dart';
import 'game_exits_wiring.dart';
import 'game_launcher.dart';
import 'load_levels.dart';
import 'registries.dart';
import 'save_mode.dart';
import 'signed_in_account.dart';

/// Builds the screen of each [route] (D-149): one exhaustive `switch`, so a
/// new route that is not built here does not compile.
///
/// Until their stories arrive, the level selection of Hexa Fit (HF-01) and
/// a game whose module is not registered open a [PlaceholderScreen].
Widget pageFor(GetIt getIt, AppRoute route) {
  final navigator = getIt<AppNavigator>();
  return switch (route) {
    HomeRoute() => MultiBlocProvider(
      providers: [
        // The counter of the whole app (RN-ECO-40): the home reads it.
        BlocProvider.value(value: getIt<WalletCubit>()),
        BlocProvider(
          create: (_) => HomeCubit(
            gameIds: [for (final game in gameCatalog) game.gameId],
            loadShape: getIt<ActiveCellShape>().refresh,
            gamesWithLevels: {
              for (final game in gameCatalog)
                if (game.byLevels) game.gameId,
            },
            loadLevels: loadLevelsOf(getIt),
            getProgress: getIt<AspectChain>().wrap(
              GetProgressUseCase(
                getIt<IProgressRepository>(),
                getIt<IProfileRepository>(),
              ),
              name: 'GetProgress',
            ),
            hasSavedGame: getIt<AspectChain>().wrap(
              HasSavedGameUseCase(
                getIt<ISavedGameIndex>(),
                getIt<IProfileRepository>(),
              ),
              name: 'HasSavedGame',
            ),
          )..load(),
        ),
      ],
      child: HomeScreen(games: gameCatalog, navigator: navigator),
    ),
    GameRoute(:final gameId, :final levelId, :final resume)
        when getIt<VariantRegistry>().contains(gameId) =>
      gameWithExits(
        getIt,
        route,
        openGame(getIt, gameId, levelId: levelId, resume: resume),
      ),
    LevelSelectRoute(:final gameId)
        when getIt<VariantRegistry>().contains(gameId) =>
      BlocProvider(
        create: (_) => LevelSelectCubit(
          game: GameKey(gameId, getIt<ActiveCellShape>().id),
          loadLevels: loadLevelsOf(getIt),
          // The new levels of the game, checked by the validator its
          // module registered (LVL-01, D-205, D-206).
          downloadLevels: getIt<ICommandService<GameKey, LevelDownload>>(),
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
    // Its presenter lives above the app (`main`), since the language it
    // holds is the one of the whole app (RN-COM-110).
    // The account signed in is shown, and then it no longer offers to sign
    // in (API-02, D-237); «Cerrar sesión» makes the guest play again and
    // clears it (`ForgetAccountAfterLogout`, API-07, RN-COM-89).
    SettingsRoute() => BlocProvider(
      create: (_) {
        // Opening the settings reads the account again: a session that
        // expired (RN-COM-87) or that a 401 cleared (SEC-MOB-04) shows
        // «Iniciar sesión», which works for it (D-238).
        unawaited(getIt<SignedInAccount>().load());
        // Whether the cell shape can change depends on the games in
        // progress, which may have changed since the last visit (RN-TOP-31).
        unawaited(getIt<SettingsCubit>().loadCellShape());
        return SignOutCubit(logout: getIt<ICommandService<(), Profile>>());
      },
      child: ValueListenableBuilder(
        valueListenable: getIt<SignedInAccount>(),
        builder: (context, account, _) => SettingsScreen(
          onBack: () => navigator.back(context),
          version: appVersion,
          onSignIn: () =>
              _openAccount(context, navigator, getIt, AccountMode.signIn),
          onCreateAccount: () =>
              _openAccount(context, navigator, getIt, AccountMode.create),
          signedInAs: account?.displayName,
          shapes: getIt<TopologyRegistry>().ids.toList(),
          themesOn: true,
          avatarsOn: true,
        ),
      ),
    ),
    // The ranking use case is registered with its aspects and the cache of
    // the last pages (D-212). Whether an account is signed in is read again,
    // as in the settings (D-238).
    LeaderboardRoute() => BlocProvider(
      create: (_) {
        unawaited(getIt<SignedInAccount>().load());
        return LeaderboardCubit(
          topologyId: getIt<ActiveCellShape>().id,
          initialGameId: gameCatalog.first.gameId,
          gamesWithLevels: {
            for (final game in gameCatalog)
              if (game.byLevels) game.gameId,
          },
          getLeaderboard:
              getIt<ICommandService<LeaderboardQuery, LeaderboardPage>>(),
          loadLevels: loadLevelsOf(getIt),
        )..load();
      },
      child: ValueListenableBuilder(
        valueListenable: getIt<SignedInAccount>(),
        builder: (context, account, _) => LeaderboardScreen(
          games: gameCatalog,
          // The ranking is the one of the active shape (RN-TOP-32, DIS-04).
          shapeName: (texts) =>
              cellShapeName(texts, getIt<ActiveCellShape>().id),
          signedIn: account != null,
          onBack: () => navigator.back(context),
          onSignIn: () async {
            if (ModalRoute.isCurrentOf(context) ?? true) {
              await navigator.push(context, const AccountRoute());
            }
          },
        ),
      ),
    ),
    // The purchase is already wrapped by its aspects, and the counter and
    // the sync follow it by themselves (TND-01).
    ShopRoute(:final canSpend) => BlocProvider(
      create: (_) => getIt<ShopCubit>()..load(),
      child: Builder(
        builder: (context) => ShopScreen(
          // Nothing can be bought without saving (RN-ECO-37).
          canSpend: canSpend && getIt<SaveMode>() == SaveMode.saving,
          cosmeticsOn: true,
          onBack: () => navigator.back(context),
        ),
      ),
    ),
    // The use cases are already wrapped by their aspects, with the retries
    // of a request that is not safe to repeat (D-184); the sign-in also
    // downloads the progress of the account (`PullAfterLogin`, D-224), and
    // both tell the settings the account (`RememberSignedInAccount`).
    AccountRoute(:final mode) => BlocProvider(
      create: (_) => AccountCubit(
        register: getIt<ICommandService<NewAccount, Profile>>(),
        login: getIt<ICommandService<Credentials, Profile>>(),
        hasGuestProgress: getIt<ICommandService<CheckGuestProgress, bool>>(),
        importGuestProgress:
            getIt<ICommandService<ImportGuestProgress, GuestImport>>(),
        connectivity: getIt<IConnectivity>(),
        mode: mode,
      )..load(),
      child: Builder(
        builder: (context) =>
            AccountScreen(onClose: () => navigator.back(context)),
      ),
    ),
  };
}

/// Opens the account screen on the tab [mode] from the settings. A second tap
/// before it covers them does not open another one.
Future<void> _openAccount(
  BuildContext context,
  AppNavigator navigator,
  GetIt getIt,
  AccountMode mode,
) async {
  if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
  await navigator.push(context, AccountRoute(mode: mode));
  // The account that signed in has its own games.
  await getIt<SettingsCubit>().loadCellShape();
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
