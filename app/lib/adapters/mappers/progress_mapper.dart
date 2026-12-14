import 'package:hexa_application/hexa_application.dart';

import 'contract_values.dart';

/// Writes the progress the app sends to the API and reads what comes back,
/// as `docs/contracts/schemas/progress.schema.json` says (RN-COM-83 to 86,
/// 90, D-45, D-46).
///
/// It names no variant (RNF-07): a section is a record or levels, as the
/// progress of the device is, and an attempt carries the fields the
/// variant gave it. What the API answers to a sync is the consolidated
/// value of what was sent (RN-COM-86), so [readAnswer] only takes an
/// answer with the same `gameId`, the same shapes, the same kind of
/// section and the same levels, each with the same fields. Anything that
/// does not follow the contract never reaches the device (SEC-MOB-06): the
/// mapper gives `null` and never says why, so no value of the answer
/// reaches a log.
final class ProgressMapper {
  /// The mapper.
  const ProgressMapper();

  /// The most games an `allProgress` holds (`progress.schema.json`).
  static const maxGames = 20;

  /// The most levels a single sync batch holds per section
  /// (`progress.schema.json#/$defs/batchLevelsLimit`), not `allProgress` history.
  static const maxBatchLevels = GameProgress.maxBatchLevels;

  /// The most shapes a game holds: the schema sets no limit, so the app
  /// takes as many as games (SEC-MOB-06).
  static const maxSections = 20;

  static const _attemptKeys = {'stars', 'timeMs', 'moves', 'score'};

  static final _gameId = RegExp(r'^[a-z][a-z0-9-]{0,39}$');
  static final _topology = RegExp(r'^[a-z]{1,20}$');
  static final _levelId = RegExp(r'^[a-z]+-[a-z]+-[0-9]{3,4}$');

  /// The body of `PUT /v1/me/progress/{gameId}` for [update]: its
  /// `progressUpdate`.
  Map<String, Object?> updateOf(GameProgress update) => {
    'sections': {
      for (final MapEntry(:key, :value) in update.sections.entries)
        key: _sectionOf(value),
    },
  };

  /// The `gameProgress` in [json] that answers [sent], or `null` if [json]
  /// is not one or does not answer exactly what was sent.
  GameProgress? readAnswer(Object? json, GameProgress sent) {
    final answer = _game(json, maxLevels: maxBatchLevels);
    if (answer == null ||
        answer.gameId != sent.gameId ||
        answer.sections.length != sent.sections.length) {
      return null;
    }
    for (final MapEntry(:key, :value) in sent.sections.entries) {
      final section = answer.sections[key];
      if (section == null || !_answers(section, value)) return null;
    }
    return answer;
  }

  /// The progress of every game in [json], the `allProgress` of
  /// `GET /v1/me/progress` (RN-COM-90), or `null` if [json] is not one.
  List<GameProgress>? readAll(Object? json) {
    if (json is! Map<Object?, Object?> || json.length != 1) return null;
    final games = json['games'];
    if (games is! List<Object?> || games.length > maxGames) return null;
    final read = <GameProgress>[];
    for (final item in games) {
      final game = _game(item);
      if (game == null || read.any((other) => other.gameId == game.gameId)) {
        return null;
      }
      read.add(game);
    }
    return read;
  }

  /// [json] as a `gameProgress`, or `null`: all its sections of the same
  /// kind, as a game keeps either records or levels (D-45).
  static GameProgress? _game(Object? json, {int? maxLevels}) {
    if (json is! Map<Object?, Object?> || json.length != 2) return null;
    final gameId = json['gameId'];
    final sections = json['sections'];
    if (gameId is! String ||
        !_gameId.hasMatch(gameId) ||
        sections is! Map<Object?, Object?> ||
        sections.length > maxSections) {
      return null;
    }
    final read = <String, VariantProgress>{};
    for (final MapEntry(:key, :value) in sections.entries) {
      final section = _section(value, maxLevels: maxLevels);
      if (key is! String || !_topology.hasMatch(key) || section == null) {
        return null;
      }
      if (read.isNotEmpty &&
          read.values.first.runtimeType != section.runtimeType) {
        return null;
      }
      read[key] = section;
    }
    return GameProgress(gameId, read);
  }

  /// [json] as a section, a record or levels, or `null`.
  static VariantProgress? _section(Object? json, {int? maxLevels}) {
    if (json is! Map<Object?, Object?>) return null;
    final ranked = json['ranked'];
    if (json.containsKey('ranked') && ranked is! Map<Object?, Object?>) {
      return null;
    }
    switch (json['kind']) {
      case 'highScore':
        if (!json.keys.every(
          (key) => key == 'kind' || key == 'best' || key == 'ranked',
        )) {
          return null;
        }
        final best = _record(json['best']);
        if (best == null) return null;
        if (ranked is! Map<Object?, Object?>) {
          return HighScoreProgress(best.score, best.achievedAt);
        }
        if (ranked.isEmpty) {
          return HighScoreProgress.withRanked(
            best.score,
            best.achievedAt,
            ranked: null,
          );
        }
        if (ranked.length != 1) return null;
        final rankedBest = _record(ranked['best']);
        if (rankedBest == null || rankedBest.score > best.score) return null;
        return HighScoreProgress.withRanked(
          best.score,
          best.achievedAt,
          ranked: rankedBest,
        );
      case 'levels':
        if (!json.keys.every(
          (key) => key == 'kind' || key == 'levels' || key == 'ranked',
        )) {
          return null;
        }
        final levels = _levels(json['levels'], maxLevels: maxLevels);
        if (levels == null) return null;
        if (ranked is! Map<Object?, Object?>) return LevelsProgress(levels);
        if (ranked.length != 1) return null;
        final rankedLevels = _levels(ranked['levels'], maxLevels: maxLevels);
        if (rankedLevels == null ||
            !rankedLevels.entries.every((entry) {
              final overall = levels[entry.key];
              return overall != null && _sameFields(entry.value, overall);
            })) {
          return null;
        }
        return LevelsProgress(levels, ranked: rankedLevels);
      default:
        return null;
    }
  }

  static ScoreRecord? _record(Object? json) {
    if (json is! Map<Object?, Object?> || json.length != 2) return null;
    final score = _count(json['score']);
    final achievedAt = readContractInstant(json['achievedAt']);
    if (score == null || achievedAt == null) return null;
    return (score: score, achievedAt: achievedAt);
  }

  static Map<String, LevelAttempt>? _levels(Object? json, {int? maxLevels}) {
    if (json is! Map<Object?, Object?> ||
        (maxLevels != null && json.length > maxLevels)) {
      return null;
    }
    final read = <String, LevelAttempt>{};
    for (final MapEntry(:key, :value) in json.entries) {
      final attempt = _attempt(value);
      if (key is! String || !_levelId.hasMatch(key) || attempt == null) {
        return null;
      }
      read[key] = attempt;
    }
    return read;
  }

  /// [json] as an attempt: its moves and date, and the stars, time and
  /// score the variant gives, or `null`. A field that is there is a whole
  /// number: `null` is not one, so it never erases a metric of the device.
  static LevelAttempt? _attempt(Object? json) {
    if (json is! Map<Object?, Object?> ||
        !json.keys.every(
          (key) => key == 'achievedAt' || _attemptKeys.contains(key),
        )) {
      return null;
    }
    final achievedAt = readContractInstant(json['achievedAt']);
    final values = {
      for (final key in _attemptKeys)
        if (json.containsKey(key)) key: _count(json[key]),
    };
    final moves = values['moves'];
    if (achievedAt == null || moves == null || values.containsValue(null)) {
      return null;
    }
    final stars = values['stars'];
    if (stars != null && (stars < 1 || stars > 3)) return null;
    return LevelAttempt(
      moves: moves,
      stars: stars,
      timeMs: values['timeMs'],
      score: values['score'],
      achievedAt: achievedAt,
    );
  }

  /// Whether [answer] answers [sent]: the same kind and, for levels, the
  /// same levels with the same fields. Consolidation keeps a ranked result
  /// wherever the device sent one.
  static bool _answers(VariantProgress answer, VariantProgress sent) =>
      switch ((answer, sent)) {
        (
          HighScoreProgress(ranked: final readRanked),
          HighScoreProgress(:final ranked),
        ) =>
          ranked == null || readRanked != null,
        (
          LevelsProgress(levels: final read, ranked: final readRanked),
          LevelsProgress(:final levels, :final ranked),
        ) =>
          read.length == levels.length &&
              ranked.keys.every(readRanked.containsKey) &&
              levels.entries.every(
                (entry) => switch (read[entry.key]) {
                  final LevelAttempt attempt => _sameFields(
                    attempt,
                    entry.value,
                  ),
                  null => false,
                },
              ),
        _ => false,
      };

  static bool _sameFields(LevelAttempt a, LevelAttempt b) =>
      (a.stars == null) == (b.stars == null) &&
      (a.timeMs == null) == (b.timeMs == null) &&
      (a.score == null) == (b.score == null);

  static Map<String, Object?> _sectionOf(VariantProgress progress) =>
      switch (progress) {
        HighScoreProgress(:final best, :final ranked) => {
          'kind': 'highScore',
          'best': _recordOf(best),
          if (ranked != best)
            'ranked': {if (ranked != null) 'best': _recordOf(ranked)},
        },
        LevelsProgress(:final levels, :final ranked) => {
          'kind': 'levels',
          'levels': _levelsOf(levels),
          if (!LevelsProgress.sameAttempts(levels, ranked))
            'ranked': {'levels': _levelsOf(ranked)},
        },
      };

  static Map<String, Object?> _recordOf(ScoreRecord record) => {
    'score': record.score,
    'achievedAt': contractInstantOf(record.achievedAt),
  };

  static Map<String, Object?> _levelsOf(Map<String, LevelAttempt> levels) => {
    for (final MapEntry(:key, :value) in levels.entries) key: _attemptOf(value),
  };

  static Map<String, Object?> _attemptOf(LevelAttempt attempt) => {
    if (attempt.stars case final stars?) 'stars': stars,
    if (attempt.timeMs case final timeMs?) 'timeMs': timeMs,
    'moves': attempt.moves,
    if (attempt.score case final score?) 'score': score,
    'achievedAt': contractInstantOf(attempt.achievedAt),
  };

  /// [json] if it is a whole number of at least 0, or `null`.
  static int? _count(Object? json) => json is int && json >= 0 ? json : null;
}
