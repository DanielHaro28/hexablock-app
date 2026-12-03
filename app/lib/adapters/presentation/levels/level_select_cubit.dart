import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

/// What the level selection draws, for any variant played by levels
/// (RF-02, RN-HS-72, RN-HF-72).
sealed class LevelSelectState {
  const LevelSelectState();
}

/// The levels are being read.
final class LevelsLoading extends LevelSelectState {
  /// The levels are not ready yet.
  const LevelsLoading();
}

/// The levels could not be read, because of [failure].
final class LevelsNotShown extends LevelSelectState {
  /// The levels were not read because of [failure].
  const LevelsNotShown(this.failure);

  /// Why; the screen turns it into a text (RNF-50).
  final AppFailure failure;
}

/// The [levels] in order, each with its status, and the one to play.
final class LevelsShown extends LevelSelectState {
  /// The [levels], with [selected] as the one to play ("Play level N").
  LevelsShown(List<LevelSummary> levels, this.selected)
    : levels = List.unmodifiable(levels);

  /// The levels in order (RN-COM-72).
  final List<LevelSummary> levels;

  /// The level the play button opens, or `null` if there is none.
  final LevelSummary? selected;

  /// How many levels the active profile completed.
  int get completed =>
      levels.where((level) => level.status == LevelStatus.completed).length;

  /// Whether the active profile completed every level.
  bool get allCompleted => completed == levels.length;

  /// The level that opens [locked] when it is completed: the one before it
  /// (RN-COM-73), or `null` if there is none.
  LevelSummary? openerOf(LevelSummary locked) {
    final index = levels.indexOf(locked);
    return index > 0 ? levels[index - 1] : null;
  }
}

/// The presenter of the level selection (ARQ-03 §4): it reads the levels
/// with `LoadLevelsUseCase` and keeps which one the play button opens.
///
/// It applies no rule: the status of each level comes from the use case
/// (RN-COM-73). The level to play starts as the first one not completed
/// that can be played, or the last one when every level is completed, as
/// the agreed design shows it ("Play level 3" after two completed,
/// `niveles-sort`, D-66); the player can choose any level that is not
/// locked.
final class LevelSelectCubit extends Cubit<LevelSelectState> {
  /// The presenter of the levels of the game, read with its load use case.
  LevelSelectCubit({required this._game, required this._loadLevels})
    : super(const LevelsLoading());

  final GameKey _game;
  final ICommandService<GameKey, List<LevelSummary>> _loadLevels;

  /// Reads the levels and shows them.
  Future<void> load() async {
    emit(const LevelsLoading());
    final result = await _loadLevels.execute(_game);
    if (isClosed) return;
    emit(switch (result) {
      Left(:final value) => LevelsNotShown(value),
      Right(:final value) => LevelsShown(value, _firstToPlay(value)),
    });
  }

  /// Makes the level [levelId] the one to play, unless it is locked.
  void select(String levelId) {
    if (state case LevelsShown(:final levels)) {
      for (final summary in levels) {
        if (summary.level.id == levelId &&
            summary.status != LevelStatus.locked) {
          emit(LevelsShown(levels, summary));
          return;
        }
      }
    }
  }

  static LevelSummary? _firstToPlay(List<LevelSummary> levels) {
    for (final summary in levels) {
      if (summary.status == LevelStatus.available) return summary;
    }
    return levels.isEmpty ? null : levels.last;
  }
}
