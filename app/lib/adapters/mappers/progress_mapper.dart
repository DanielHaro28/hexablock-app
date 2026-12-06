import 'package:hexa_application/hexa_application.dart';

/// Writes the progress the app sends to the API and reads what comes back,
/// as `docs/contracts/schemas/progress.schema.json` says (RN-COM-83 to 86,
/// D-45, D-46).
///
/// It names no variant (RNF-07): a section is a record or levels, as the
/// progress of the device is, and an attempt carries the fields the
/// variant gave it. What the API answers to a sync is the consolidated
/// value of what was sent (RN-COM-86), so [readAnswer] only takes an
/// answer with the same `gameId`, the same shapes, the same kind of
/// section and the same levels, each with the same fields. Anything else
/// never reaches the device (SEC-MOB-06): it gives `null` and never says
/// why, so no value of the answer reaches a log.
final class ProgressMapper {
  /// The mapper.
  const ProgressMapper();

  static const _attemptKeys = {'stars', 'timeMs', 'moves', 'score'};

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
    if (json is! Map<Object?, Object?> ||
        json.length != 2 ||
        json['gameId'] != sent.gameId) {
      return null;
    }
    final sections = json['sections'];
    if (sections is! Map<Object?, Object?> ||
        sections.length != sent.sections.length) {
      return null;
    }
    final read = <String, VariantProgress>{};
    for (final MapEntry(:key, :value) in sent.sections.entries) {
      final section = _read(sections[key], value);
      if (section == null) return null;
      read[key] = section;
    }
    return GameProgress(sent.gameId, read);
  }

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

  /// [json] as the section that answers [sent], or `null`.
  static VariantProgress? _read(Object? json, VariantProgress sent) {
    if (json is! Map<Object?, Object?> || json.length != 2) return null;
    switch (sent) {
      case HighScoreProgress():
        if (json['kind'] != 'highScore') return null;
        return _record(json['best']);
      case LevelsProgress(:final levels):
        final answered = json['levels'];
        if (json['kind'] != 'levels' ||
            answered is! Map<Object?, Object?> ||
            answered.length != levels.length) {
          return null;
        }
        final read = <String, LevelAttempt>{};
        for (final MapEntry(:key, :value) in levels.entries) {
          final attempt = _attempt(answered[key], value);
          if (attempt == null) return null;
          read[key] = attempt;
        }
        return LevelsProgress(read);
    }
  }

  static HighScoreProgress? _record(Object? json) {
    if (json is! Map<Object?, Object?> || json.length != 2) return null;
    final score = _count(json['score']);
    final achievedAt = _instant(json['achievedAt']);
    if (score == null || achievedAt == null) return null;
    return HighScoreProgress(score, achievedAt);
  }

  /// [json] as an attempt with the same fields as [sent], or `null`: each
  /// of them a whole number, never `null`, so a confirmed sync never
  /// erases a metric of the device.
  static LevelAttempt? _attempt(Object? json, LevelAttempt sent) {
    if (json is! Map<Object?, Object?>) return null;
    final expected = _attemptOf(sent).keys.toSet();
    if (json.length != expected.length || !json.keys.every(expected.contains)) {
      return null;
    }
    final achievedAt = _instant(json['achievedAt']);
    final values = {
      for (final key in _attemptKeys.intersection(expected))
        key: _count(json[key]),
    };
    if (achievedAt == null || values.containsValue(null)) return null;
    final stars = values['stars'];
    if (stars != null && (stars < 1 || stars > 3)) return null;
    return LevelAttempt(
      moves: values['moves']!,
      stars: stars,
      timeMs: values['timeMs'],
      score: values['score'],
      achievedAt: achievedAt,
    );
  }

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

  static final _utcInstant = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?Z$',
  );

  /// [instant] as the contract writes it: in UTC, with its milliseconds
  /// only if it has them (`2026-11-10T14:12:00Z`).
  static String _instantOf(DateTime instant) {
    final text = instant.toUtc().toIso8601String();
    return text.endsWith('.000Z')
        ? '${text.substring(0, text.length - 5)}Z'
        : text;
  }
}
