import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';

import '../frameworks/ui/game/game_exits.dart';
import '../frameworks/ui/navigation/app_navigator.dart';
import '../frameworks/ui/navigation/app_route.dart';
import 'active_cell_shape.dart';
import 'load_levels.dart';

/// The game of [route] with the ways out its route allows (PRG-01, D-228).
///
/// Every game can go back to the menu. A game on a level can also play it
/// again, open the level selection, and open the next level
/// in its place, straight away. The next level is the one after it in the
/// order the level selection shows ([LoadLevelsUseCase], RN-COM-72), read
/// when the game opens; on the last level, or if the levels cannot be read,
/// there is none and the victory offers all the levels instead. Winning a
/// level unlocks exactly that one (RN-COM-73), so it can always be played.
Widget gameWithExits(GetIt getIt, GameRoute route, Widget game) {
  final navigator = getIt<AppNavigator>();
  // Build the service once per route, only for a level-based session.
  late final loadLevels = loadLevelsOf(getIt);
  late final shape = getIt<ActiveCellShape>().id;
  return Builder(
    builder: (context) => GameExits(
      toMenu: () => navigator.backToHome(context),
      toSignIn: () => _openSignIn(context, navigator),
      toShop: () => _openShop(context, navigator),
      forLevel: (levelId, child) => _LevelGameExits(
        key: ValueKey(levelId),
        navigator: navigator,
        gameId: route.gameId,
        hasLevelSelection: route.hasLevelSelection,
        levelId: levelId,
        shape: shape,
        loadLevels: loadLevels,
        child: child,
      ),
      child: game,
    ),
  );
}

final class _LevelGameExits extends StatefulWidget {
  const _LevelGameExits({
    required this.navigator,
    required this.hasLevelSelection,
    super.key,
    required this.gameId,
    required this.levelId,
    required this.shape,
    required this.loadLevels,
    required this.child,
  });

  final AppNavigator navigator;
  final bool hasLevelSelection;
  final String gameId;
  final String levelId;
  final String shape;
  final ICommandService<GameKey, List<LevelSummary>> loadLevels;
  final Widget child;

  @override
  State<_LevelGameExits> createState() => _LevelGameExitsState();
}

final class _LevelGameExitsState extends State<_LevelGameExits> {
  /// Whether the levels were read: until then the victory offers neither
  /// the next level nor all of them, so it does not offer one and then
  /// the other.
  bool _read = false;

  /// The level after this one, or `null` on the last level and if the
  /// levels cannot be read.
  String? _nextLevelId;

  @override
  void initState() {
    super.initState();
    _readTheNextLevel();
  }

  Future<void> _readTheNextLevel() async {
    final levels = await widget.loadLevels.execute(
      GameKey(widget.gameId, widget.shape),
    );
    final ids = switch (levels) {
      Right(:final value) => [for (final level in value) level.level.id],
      Left() => const <String>[],
    };
    final index = ids.indexOf(widget.levelId);
    if (!mounted) return;
    setState(() {
      _read = true;
      if (index >= 0 && index + 1 < ids.length) _nextLevelId = ids[index + 1];
    });
  }

  /// Whether the player already chose a way out: a second tap while the
  /// screen goes away does nothing, so it never leaves twice, such as
  /// replacing a level that is already leaving or going back past the
  /// level selection.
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
    final next = _nextLevelId;
    return GameExits(
      toNextLevel: next == null ? null : () => _open(next),
      toLevels: _read ? _back : null,
      toRetryLevel: () => _open(widget.levelId),
      toMenu: () => _leave(widget.navigator.backToHome),
      toSignIn: () async {
        if (_leaving) return;
        await _openSignIn(context, widget.navigator);
      },
      toShop: () async {
        if (_leaving) return;
        await _openShop(context, widget.navigator);
      },
      child: widget.child,
    );
  }
}

Future<void> _openShop(BuildContext context, AppNavigator navigator) async {
  await navigator.pushIfCurrent(context, const ShopRoute());
}

Future<void> _openSignIn(BuildContext context, AppNavigator navigator) async {
  await navigator.pushIfCurrent(context, const AccountRoute());
}
