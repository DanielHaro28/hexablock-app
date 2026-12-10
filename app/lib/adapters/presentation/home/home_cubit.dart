import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'home_state.dart';

/// The presenter of the home screen (NAV-01, ARQ-03 §4).
///
/// It asks [loadShape] which cell shape the app plays with, reads the
/// progress of each game in [gameIds] on it with [getProgress] (RN-TOP-33)
/// and says what each card's footer shows (D-155): «Continue» if the game
/// was left unfinished (DIS-11), else that it is not available if it is
/// played by levels and has none for that shape (RN-TOP-34), else the record
/// if the game keeps one, «New» if there is no progress, nothing if it could
/// not be read. It knows no game and holds no rules: the ids come from the
/// catalog of the composition root.
final class HomeCubit extends Cubit<HomeState> {
  /// A presenter for the games [gameIds], of which [gamesWithLevels] are
  /// played by the levels [loadLevels] reads.
  HomeCubit({
    required List<String> gameIds,
    required this._loadShape,
    required this._getProgress,
    required this._hasSavedGame,
    required this._loadLevels,
    Set<String> gamesWithLevels = const {},
  }) : _gameIds = List.unmodifiable(gameIds),
       _gamesWithLevels = Set.unmodifiable(gamesWithLevels),
       super(const HomeLoading());

  final List<String> _gameIds;
  final Set<String> _gamesWithLevels;
  final Future<String> Function() _loadShape;
  final ICommandService<GameKey, List<LevelSummary>> _loadLevels;
  final ICommandService<GameKey, VariantProgress?> _getProgress;
  final ICommandService<GameKey, bool> _hasSavedGame;

  /// Reads the progress and the saved game of every game again, such as
  /// when the player comes back from a game that may have a new record or
  /// may be left unfinished.
  Future<void> load() async {
    final shape = await _loadShape();
    final statuses = await Future.wait([
      for (final gameId in _gameIds) _load(GameKey(gameId, shape)),
    ]);
    if (isClosed) return;
    emit(
      HomeReady({
        for (final (index, gameId) in _gameIds.indexed) gameId: statuses[index],
      }),
    );
  }

  Future<HomeCardStatus> _load(GameKey game) async {
    // The game of the active profile, read by the use case (D-243).
    final saved = await _hasSavedGame.execute(game);
    if (saved case Right(value: true)) return const HomeSavedGame();
    if (_gamesWithLevels.contains(game.gameId)) {
      // Levels that cannot be read say nothing about the shape.
      final levels = await _loadLevels.execute(game);
      if (levels case Right(value: [])) return const HomeUnavailableShape();
    }
    return _statusOf(await _getProgress.execute(game));
  }

  /// The footer of a game by what was read (D-155). A game played by levels
  /// says nothing until its cards show «Nivel 7 de 15» (HF-01, HS-01).
  static HomeCardStatus _statusOf(
    Either<AppFailure, VariantProgress?> result,
  ) => switch (result) {
    Right(value: HighScoreProgress(:final score)) => HomeRecord(score),
    Right(value: null) => const HomeNewGame(),
    Right(value: LevelsProgress()) => const HomeUnknownStatus(),
    Left() => const HomeUnknownStatus(),
  };
}
