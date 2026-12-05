import '../game_keys.dart';
import '../use_cases/download_levels_use_case.dart';
import 'command_describer.dart';

/// Describes a download of levels for the log (D-200, ARQ-03 §5.3): the
/// game and cell shape it asked for, and how many levels it added and
/// skipped.
///
/// `LoggingAspect` only asks it in development builds (SEC-MOB-05). It
/// logs counts and the ids of the contract, never a level nor its
/// section: a downloaded level comes from outside the app (SEC-MOB-06).
final class LevelDownloadDescriber
    implements CommandDescriber<GameKey, LevelDownload> {
  /// The describer.
  const LevelDownloadDescriber();

  @override
  Map<String, Object?> command(GameKey command) => {
    'gameId': command.gameId,
    'topology': command.topologyId,
  };

  @override
  Map<String, Object?> result(LevelDownload result) => {
    'added': result.added,
    'skipped': result.skipped,
  };
}
