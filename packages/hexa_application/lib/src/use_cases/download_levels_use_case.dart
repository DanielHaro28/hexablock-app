import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../level.dart';
import '../ports/level_gateway.dart';
import '../ports/level_repository.dart';
import '../ports/level_validator.dart';

/// Downloads the levels of a game created or updated since the last
/// download (LVL-01, RF-80, RF-82, RN-COM-77, D-48).
///
/// It asks for the pages after the stored cursor (the first time, without
/// one) and keeps each page with its next cursor in one step, so a
/// download cut halfway goes on from there (ARQ-04 §5). It stops at the
/// first page that is not full, at a page that gives back the cursor it
/// was asked with (the server would answer the same again), or after
/// [maxPages] pages: the rest comes in the next download (D-201).
///
/// A level is skipped, and never kept, if the gateway rejected it, if it is
/// of another game or cell shape (RN-COM-75), or if [ILevelValidator] says
/// it breaks the rules of its variant (RN-COM-71, 76, SEC-MOB-06, D-200).
/// One broken level never stops the others, and the cursor still moves on:
/// the server only sends it again with a higher version (RN-COM-77). A
/// level is kept if it is new or has a higher version than the one
/// downloaded before (RN-COM-72). It knows no variant and never reads a
/// level's section (RNF-07, D-185). A network error is thrown by the
/// gateway and turned into a `NetworkFailure` by `ExceptionAspect` (D-161).
final class DownloadLevelsUseCase
    implements ICommandService<GameKey, LevelDownload> {
  /// Downloads with [_gateway], checks with [_validator] and keeps in
  /// [_levels].
  DownloadLevelsUseCase(this._gateway, this._levels, this._validator);

  /// The most pages one download asks for (D-201): 2,000 levels, so a
  /// server that never ends cannot keep the level selection waiting.
  static const maxPages = 20;

  final ILevelGateway _gateway;
  final ILevelRepository _levels;
  final ILevelValidator _validator;

  @override
  Future<Either<AppFailure, LevelDownload>> execute(GameKey command) async {
    final versions = {
      for (final level in await _levels.downloaded(command))
        level.id: level.version,
    };
    final added = <String>{};
    var skipped = 0;
    var cursor = await _levels.cursor(command);
    for (var pages = 0; pages < maxPages; pages++) {
      final page = await _gateway.fetchPublished(command, since: cursor);
      final kept = <String, LevelDefinition>{};
      for (final level in page.levels) {
        // The server says so, but the app checks it (SEC-MOB-06).
        if (!level.isFor(command) || !_validator.accepts(level, command)) {
          skipped++;
        } else if (level.version > (versions[level.id] ?? 0)) {
          kept[level.id] = level;
          versions[level.id] = level.version;
        }
      }
      skipped += page.rejected;
      // Nothing new and the same cursor, as when nothing was published
      // since the last download: the device keeps all of it already.
      if (kept.isNotEmpty || page.nextCursor != cursor) {
        await _levels.store(
          command,
          List.unmodifiable(kept.values),
          cursor: page.nextCursor,
        );
      }
      added.addAll(kept.keys);
      if (page.isLast || page.nextCursor == cursor) break;
      cursor = page.nextCursor;
    }
    return Right(LevelDownload(added: added.length, skipped: skipped));
  }
}

/// What a download of levels did (D-200): how many levels it [added] or
/// updated, and how many it [skipped] because they were not valid.
final class LevelDownload {
  /// A download that [added] levels and [skipped] others.
  const LevelDownload({required this.added, required this.skipped});

  /// The levels that are new or have a higher version (RN-COM-72).
  final int added;

  /// The levels it did not keep: they broke the contract or the rules of
  /// their variant, or were of another game or cell shape (RN-COM-71, 76).
  final int skipped;

  @override
  bool operator ==(Object other) =>
      other is LevelDownload &&
      other.added == added &&
      other.skipped == skipped;

  @override
  int get hashCode => Object.hash(added, skipped);

  @override
  String toString() => 'LevelDownload(added: $added, skipped: $skipped)';
}
