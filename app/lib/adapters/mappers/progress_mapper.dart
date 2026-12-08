import 'package:hexa_application/hexa_application.dart';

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

  /// The most levels a section holds (`progress.schema.json`).
  static const maxLevels = 1000;

  /// The most shapes a game holds: the schema sets no limit, so the app
  /// takes as many as games (SEC-MOB-06).
  static const maxSections = 20;

  static const _attemptKeys = {'stars', 'timeMs', 'moves', 'score'};

  static final _gameId = RegExp(r'^[a-z][a-z0-9-]{0,39}$');
  static final _topology = RegExp(r'^[a-z]{1,20}$');
  static final _levelId = RegExp(r'^[a-z]+-[a-z]+-[0-9]{3,4}$');
  static final _utcInstant = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?Z$',
  );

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
    final answer = _game(json);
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
  static GameProgress? _game(Object? json) {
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
      final section = _section(value);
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
  static VariantProgress? _section(Object? json) {
    if (json is! Map<Object?, Object?> || json.length != 2) return null;
    switch (json['kind']) {
      case 'highScore':
        return _record(json['best']);
      case 'levels':
        final levels = json['levels'];
        if (levels is! Map<Object?, Object?> || levels.length > maxLevels) {
          return null;
        }
        final read = <String, LevelAttempt>{};
        for (final MapEntry(:key, :value) in levels.entries) {
          final attempt = _attempt(value);
          if (key is! String || !_levelId.hasMatch(key) || attempt == null) {
            return null;
          }
          read[key] = attempt;
        }
        return LevelsProgress(read);
      default:
        return null;
    }
  }

  static HighScoreProgress? _record(Object? json) {
    if (json is! Map<Object?, Object?> || json.length != 2) return null;
    final score = _count(json['score']);
    final achievedAt = _instant(json['achievedAt']);
    if (score == null || achievedAt == null) return null;
    return HighScoreProgress(score, achievedAt);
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
    final achievedAt = _instant(json['achievedAt']);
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
  /// same levels, each with the same fields.
  static bool _answers(VariantProgress answer, VariantProgress sent) =>
      switch ((answer, sent)) {
        (HighScoreProgress(), HighScoreProgress()) => true,
        (
          LevelsProgress(levels: final read),
          LevelsProgress(levels: final levels),
        ) =>
          read.length == levels.length &&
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
        HighScoreProgress(:final score, :final achievedAt) => {
          'kind': 'highScore',
          'best': {'score': score, 'achievedAt': _instantOf(achievedAt)},
        },
        LevelsProgress(:final levels) => {
          'kind': 'levels',
          'levels': {
            for (final MapEntry(:key, :value) in levels.entries)
              key: _attemptOf(value),
          },
        },
      };

  static Map<String, Object?> _attemptOf(LevelAttempt attempt) => {
    if (attempt.stars case final stars?) 'stars': stars,
    if (attempt.timeMs case final timeMs?) 'timeMs': timeMs,
    'moves': attempt.moves,
    if (attempt.score case final score?) 'score': score,
    'achievedAt': _instantOf(attempt.achievedAt),
  };

  /// [json] if it is a whole number of at least 0, or `null`.
  static int? _count(Object? json) => json is int && json >= 0 ? json : null;

  /// The instant in [json], or `null` if it is not an RFC 3339 instant in
  /// UTC (`common.schema.json`, D-46). A date that does not exist, as
  /// February 31, is refused: Dart would move it to the next month.
  static DateTime? _instant(Object? json) {
    if (json is! String) return null;
    final parts = _utcInstant.firstMatch(json);
    final instant = DateTime.tryParse(json);
    if (parts == null || instant == null) return null;
    final written = [for (var i = 1; i <= 6; i++) int.parse(parts[i]!)];
    final read = [
      instant.year,
      instant.month,
      instant.day,
      instant.hour,
      instant.minute,
      instant.second,
    ];
    for (var i = 0; i < written.length; i++) {
      if (written[i] != read[i]) return null;
    }
    return instant;
  }

  /// [instant] as the contract writes it: in UTC, with its milliseconds
  /// only if it has them (`2026-11-10T14:12:00Z`).
  static String _instantOf(DateTime instant) {
    final text = instant.toUtc().toIso8601String();
    return text.endsWith('.000Z')
        ? '${text.substring(0, text.length - 5)}Z'
        : text;
  }
}
