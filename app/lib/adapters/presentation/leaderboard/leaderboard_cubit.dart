import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'leaderboard_state.dart';

export 'leaderboard_state.dart';

/// The presenter of the leaderboard (NAV-07, RF-74, ARQ-03 §4): which game
/// and level the player is looking at, and its ranking.
///
/// It applies no rule: the API orders the ranking (RN-COM-101 to 105) and
/// `GetLeaderboard` already gives the last page downloaded when there is no
/// connection (D-212). It knows no variant, only which games are played by
/// levels (RNF-07): their selector starts on all the levels (RN-COM-100).
final class LeaderboardCubit extends Cubit<LeaderboardState> {
  /// The presenter of the rankings of the cell shape [topologyId], which
  /// opens on [initialGameId]. The games in [gamesWithLevels] also have one
  /// ranking per level.
  LeaderboardCubit({
    required this._topologyId,
    required String initialGameId,
    required this._gamesWithLevels,
    required this._getLeaderboard,
    required this._loadLevels,
  }) : super(LeaderboardState(gameId: initialGameId));

  final String _topologyId;
  final Set<String> _gamesWithLevels;
  final ICommandService<LeaderboardQuery, LeaderboardPage> _getLeaderboard;
  final ICommandService<GameKey, List<LevelSummary>> _loadLevels;

  /// The number of the last request: an older one that answers later is
  /// ignored.
  var _request = 0;

  /// Reads the ranking the player is looking at: when the screen opens, when
  /// they tap «Retry» and when they come back from signing in.
  Future<void> load() => _show(state.gameId, state.levelId, state.levelIds);

  /// Shows the ranking of [gameId], from all its levels.
  Future<void> selectGame(String gameId) async {
    if (gameId == state.gameId) return;
    await _show(gameId, null, const []);
  }

  /// Shows the ranking of the level [levelId] of the game, or of all its
  /// levels with `null`.
  Future<void> selectLevel(String? levelId) async {
    if (levelId == state.levelId) return;
    await _show(state.gameId, levelId, state.levelIds);
  }

  Future<void> _show(
    String gameId,
    String? levelId,
    List<String> levelIds,
  ) async {
    final request = ++_request;
    bool outdated() => isClosed || request != _request;
    final game = GameKey(gameId, _topologyId);
    var levels = levelIds;
    emit(LeaderboardState(gameId: gameId, levelId: levelId, levelIds: levels));
    if (levels.isEmpty && _gamesWithLevels.contains(gameId)) {
      final result = await _loadLevels.execute(game);
      if (outdated()) return;
      // Without the levels only «All levels» is offered; the aspects log
      // why (D-161).
      if (result case Right(:final value)) {
        levels = [for (final summary in value) summary.level.id];
        emit(
          LeaderboardState(gameId: gameId, levelId: levelId, levelIds: levels),
        );
      }
    }
    final result = await _getLeaderboard.execute(
      LeaderboardQuery(game, levelId: levelId),
    );
    if (outdated()) return;
    emit(
      LeaderboardState(
        gameId: gameId,
        levelId: levelId,
        levelIds: levels,
        content: switch (result) {
          Left(:final value) => LeaderboardNotShown(value),
          Right(:final value) => LeaderboardShown(value),
        },
      ),
    );
  }
}
