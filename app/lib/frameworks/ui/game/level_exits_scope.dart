import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../adapters/presentation/game/level_exits_cubit.dart';
import '../../../adapters/presentation/game/level_exits_state.dart';
import '../navigation/app_navigator.dart';
import '../navigation/app_route.dart';
import 'game_exits.dart';

/// Exposes [GameExits] for a level-based game from [LevelExitsCubit]
/// (D-228, T-37).
final class LevelExitsScope extends StatefulWidget {
  /// Exposes navigation exits for [levelId] of [gameId] using [navigator].
  const LevelExitsScope({
    required this.navigator,
    required this.hasLevelSelection,
    required this.gameId,
    required this.levelId,
    required this.child,
    super.key,
  });

  /// Navigator used for leaving or advancing from the game.
  final AppNavigator navigator;

  /// Whether a level selection route sits underneath this game route.
  final bool hasLevelSelection;

  /// Game identifier for level selection and next-level routes.
  final String gameId;

  /// Current level identifier.
  final String levelId;

  /// Child widget tree under [GameExits].
  final Widget child;

  @override
  State<LevelExitsScope> createState() => _LevelExitsScopeState();
}

final class _LevelExitsScopeState extends State<LevelExitsScope> {
  /// Whether the player already chose a way out: a second tap while the
  /// screen goes away does nothing, so it never leaves twice.
  bool _leaving = false;

  void _leave(void Function(BuildContext context) go) {
    if (_leaving) return;
    _leaving = true;
    go(context);
  }

  /// Goes back to the level selection. If the screen stays, the player can
  /// choose again.
  Future<void> _back() async {
    if (_leaving) return;
    _leaving = true;
    // Continuing from Home skipped the selection. Replace the finished
    // game so the new selection loads progress and Back goes home.
    if (!widget.hasLevelSelection) {
      widget.navigator.replace(context, LevelSelectRoute(widget.gameId));
      return;
    }
    if (!await widget.navigator.back(context)) _leaving = false;
  }

  void _open(String levelId) => _leave(
    (context) => widget.navigator.replace(
      context,
      GameRoute(
        widget.gameId,
        levelId: levelId,
        hasLevelSelection: widget.hasLevelSelection,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LevelExitsCubit, LevelExitsState>(
      builder: (context, state) {
        final (toNextLevel, toLevels, isLastLevel) = switch (state) {
          LevelExitsLoading() => (null, null, false),
          LevelExitsNextAvailable(:final nextLevelId) => (
            () => _open(nextLevelId),
            _back,
            false,
          ),
          LevelExitsLastLevel() => (null, _back, true),
          LevelExitsLevelMissing() ||
          LevelExitsCatalogError() => (null, _back, false),
        };
        return GameExits(
          toNextLevel: toNextLevel,
          toLevels: toLevels,
          isLastLevel: isLastLevel,
          toRetryLevel: () => _open(widget.levelId),
          toMenu: () => _leave(widget.navigator.backToHome),
          toSignIn: () async {
            if (_leaving) return;
            await widget.navigator.pushIfCurrent(context, const AccountRoute());
          },
          toShop: () async {
            if (_leaving) return;
            await widget.navigator.pushIfCurrent(context, const ShopRoute());
          },
          child: widget.child,
        );
      },
    );
  }
}
