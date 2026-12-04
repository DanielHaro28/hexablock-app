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
}

/// The presenter of the level selection (ARQ-03 §4): it reads the levels
/// with `LoadLevelsUseCase`, downloads the new ones with
/// `DownloadLevelsUseCase` and keeps which one the play button opens.
///
/// It shows the bundled and the downloaded levels at once, then downloads
/// and reads the levels again, so the new ones show up (LVL-01, RN-COM-72,
/// D-206). Without connection the
/// download fails and the levels it already shows stay, with no message:
/// the player keeps playing the bundled and the downloaded levels, and the
/// aspects log the failure (D-161, D-204).
///
/// It applies no rule: the status of each level comes from the use case
/// (RN-COM-73). The level to play starts as the first one not completed
/// that can be played, or the last one when every level is completed, as
/// the agreed design shows it ("Play level 3" after two completed,
/// `niveles-sort`, D-66); the player can choose any level that is not
/// locked.
final class LevelSelectCubit extends Cubit<LevelSelectState> {
  /// The presenter of the levels of the game, read with its load use case
  /// and, if it has one, refreshed with its download use case.
  LevelSelectCubit({
    required this._game,
    required this._loadLevels,
    this._downloadLevels,
  }) : super(const LevelsLoading());

  final GameKey _game;
  final ICommandService<GameKey, List<LevelSummary>> _loadLevels;
  final ICommandService<GameKey, LevelDownload>? _downloadLevels;

  /// The level the player chose, if any.
  String? _chosen;

  /// Reads the levels and shows them; then downloads the new ones and
  /// reads the levels again, however the download ended: one that failed
  /// halfway may have kept its first pages (D-201).
  Future<void> load() async {
    emit(const LevelsLoading());
    await _show();
    final download = _downloadLevels;
    if (download == null || isClosed) return;
    await download.execute(_game);
    if (!isClosed) await _show(again: true);
  }

  /// Makes the level [levelId] the one to play, unless it is locked.
  void select(String levelId) {
    if (state case LevelsShown(:final levels)) {
      if (_playable(levels, levelId) case final summary?) {
        _chosen = levelId;
        emit(LevelsShown(levels, summary));
      }
    }
  }

  /// Reads the levels and shows them. The level the player chose stays
  /// the one to play while it is still there and can be played. When it
  /// reads them [again] and fails, the levels already shown stay.
  Future<void> _show({bool again = false}) async {
    final result = await _loadLevels.execute(_game);
    if (isClosed) return;
    if (result case Left() when again && state is LevelsShown) return;
    emit(switch (result) {
      Left(:final value) => LevelsNotShown(value),
      Right(:final value) => LevelsShown(
        value,
        _playable(value, _chosen) ?? _firstToPlay(value),
      ),
    });
  }

  static LevelSummary? _playable(List<LevelSummary> levels, String? id) {
    for (final summary in levels) {
      if (summary.level.id == id && summary.status != LevelStatus.locked) {
        return summary;
      }
    }
    return null;
  }

  static LevelSummary? _firstToPlay(List<LevelSummary> levels) {
    for (final summary in levels) {
      if (summary.status == LevelStatus.available) return summary;
    }
    return levels.isEmpty ? null : levels.last;
  }
}
