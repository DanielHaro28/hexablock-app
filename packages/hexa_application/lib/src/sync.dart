/// What the device sends to the API to sync its progress and what it gets
/// back (ARQ-04 §4, RN-COM-86, D-49).
library;

import 'game_keys.dart';
import 'progress.dart';

/// Which result of a game a sync is about: one level, or the record of a
/// game without levels (D-45, ARQ-03 §4).
final class ResultKey {
  /// The record of a game without levels.
  const ResultKey.record() : levelId = null;

  /// The best attempt of level [levelId].
  const ResultKey.level(String this.levelId);

  /// The level, or `null` for the record.
  final String? levelId;

  @override
  bool operator ==(Object other) =>
      other is ResultKey && other.levelId == levelId;

  @override
  int get hashCode => levelId.hashCode;

  @override
  String toString() =>
      levelId == null ? 'ResultKey.record()' : 'ResultKey.level($levelId)';
}

/// The results of a profile in [game] that the server has not confirmed
/// yet (D-49): what one sync sends for one game and shape.
///
/// [progress] holds only those results: for a game played by levels, only
/// the levels that changed (RN-COM-86). [revisions] says the revision of
/// each result when it was read, so the outbox only clears the pending mark
/// of a result that did not change while the request travelled (ARQ-04 §4,
/// step 3).
final class PendingProgress {
  /// The pending [progress] of [game], read at [revisions].
  ///
  /// Throws an [ArgumentError] if [revisions] does not name exactly the
  /// results of [progress], or [progress] has none: a request without
  /// results would send nothing.
  PendingProgress(this.game, this.progress, Map<ResultKey, int> revisions)
    : revisions = Map<ResultKey, int>.unmodifiable(revisions) {
    final keys = resultsOf(progress);
    if (keys.isEmpty ||
        keys.length != revisions.length ||
        !keys.every(revisions.containsKey)) {
      throw ArgumentError.value(
        revisions.keys.toList(),
        'revisions',
        'must name exactly the results of the progress',
      );
    }
  }

  /// The variant and cell shape.
  final GameKey game;

  /// The results that are pending, and only those.
  final VariantProgress progress;

  /// The revision of each result of [progress] when it was read.
  final Map<ResultKey, int> revisions;

  /// The results that [progress] holds: its record, or each of its levels.
  static Set<ResultKey> resultsOf(VariantProgress progress) =>
      switch (progress) {
        HighScoreProgress() => {const ResultKey.record()},
        LevelsProgress(:final levels) => {
          for (final levelId in levels.keys) ResultKey.level(levelId),
        },
      };

  @override
  bool operator ==(Object other) =>
      other is PendingProgress &&
      other.game == game &&
      other.progress == progress &&
      other.revisions.length == revisions.length &&
      revisions.entries.every(
        (entry) => other.revisions[entry.key] == entry.value,
      );

  @override
  int get hashCode => Object.hash(
    game,
    progress,
    Object.hashAllUnordered(
      revisions.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() => 'PendingProgress($game, $progress, $revisions)';
}

/// The progress of one game in one or more cell shapes: the
/// `gameProgress` of the contract (`progress.schema.json`, D-27).
///
/// It is what a sync sends for one `gameId`, with only the results that
/// changed, and what the API answers: the consolidated value of each of
/// them (RN-COM-86).
final class GameProgress {
  /// The most levels a single sync request (`PUT /v1/me/progress/{gameId}`)
  /// may carry per section (`progress.schema.json#/$defs/batchLevelsLimit`).
  static const maxBatchLevels = 1000;

  /// The most UTF-8 bytes a single sync request body (`progressUpdate`) may
  /// occupy (100 KiB API body limit, `hexablock-api/src/app.setup.ts`).
  static const maxBatchBytes = 102400;

  /// The progress of [gameId], by shape in [sections].
  GameProgress(this.gameId, Map<String, VariantProgress> sections)
    : sections = Map<String, VariantProgress>.unmodifiable(sections);

  /// The `gameId` of the contract.
  final String gameId;

  /// The progress of each shape, keyed by topology id.
  final Map<String, VariantProgress> sections;

  @override
  bool operator ==(Object other) =>
      other is GameProgress &&
      other.gameId == gameId &&
      other.sections.length == sections.length &&
      sections.entries.every(
        (entry) => other.sections[entry.key] == entry.value,
      );

  @override
  int get hashCode => Object.hash(
    gameId,
    Object.hashAllUnordered(
      sections.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() => 'GameProgress($gameId, $sections)';
}

/// How a sync went (RN-COM-86): how many results were sent and how many
/// the server confirmed.
///
/// A result that was sent and not confirmed changed while the request
/// travelled: it stays pending and goes in the next sync (ARQ-04 §4).
final class SyncReport {
  /// A sync that sent [sent] results, of which [confirmed] are no longer
  /// pending.
  const SyncReport({required this.sent, required this.confirmed});

  /// A sync with nothing to send.
  static const nothingToSend = SyncReport(sent: 0, confirmed: 0);

  /// How many results were sent.
  final int sent;

  /// How many of them are no longer pending.
  final int confirmed;

  /// How many of them are still pending.
  int get stillPending => sent - confirmed;

  @override
  bool operator ==(Object other) =>
      other is SyncReport && other.sent == sent && other.confirmed == confirmed;

  @override
  int get hashCode => Object.hash(sent, confirmed);

  @override
  String toString() => 'SyncReport(sent: $sent, confirmed: $confirmed)';
}
