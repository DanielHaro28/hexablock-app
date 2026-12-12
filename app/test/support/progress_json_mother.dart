import 'dart:convert';
import 'dart:io';

/// Progress written as the contract writes it, for the gateway tests
/// (D-176; Khorikov, p. 45): the examples of `docs/contracts/examples/`
/// (D-23), read whole, or changed in one place.
abstract final class ProgressJsonMother {
  static const _examples = '../docs/contracts/examples';

  /// `sync.progress-update.json`: the body that sends only level
  /// `fit-hex-003` of Hexa Fit, the one that changed (RN-COM-86).
  static Map<String, Object?> fitUpdate() =>
      _read('$_examples/sync.progress-update.json');

  /// `lines.progress.json`: the records of Hexa Lines on `hex` and
  /// `square`.
  static Map<String, Object?> linesProgress() =>
      _read('$_examples/lines.progress.json');

  /// The contract example with separate records without powers.
  static Map<String, Object?> linesRankedProgress() =>
      _read('$_examples/lines-ranked.progress.json');

  /// An answer that removes the record without powers on `hex`.
  static Map<String, Object?> linesWithoutHexRankedRecord() {
    final json = linesRankedProgress();
    _section(json, 'hex')['ranked'] = <String, Object?>{};
    return json;
  }

  /// A server response whose ranked record exceeds the overall record.
  static Map<String, Object?> linesWithRankedHigherThanOverall() {
    final json = linesRankedProgress();
    final hex = _section(json, 'hex');
    final ranked = hex['ranked'] = _map(hex['ranked']);
    final best = ranked['best'] = _map(ranked['best']);
    best['score'] = 9500;
    return json;
  }

  /// The update with one level that was only completed with powers.
  static Map<String, Object?> fitRankedUpdate() =>
      _read('$_examples/ranked.progress-update.json');

  /// A server response with a ranked attempt for an unknown level.
  static Map<String, Object?> fitWithUnknownRankedLevel() {
    final json = {'gameId': 'hexa-fit', ...fitRankedUpdate()};
    final hex = _section(json, 'hex');
    final ranked = hex['ranked'] = _map(hex['ranked']);
    final levels = _map(ranked['levels']);
    ranked['levels'] = {'fit-hex-999': levels.values.single};
    return json;
  }

  /// `E-COM-2.server.progress.json`: what the server keeps of Hexa Fit in
  /// E-COM-2.
  static Map<String, Object?> fitOnTheServer() =>
      _read('$_examples/E-COM-2.server.progress.json');

  /// `E-COM-2.device.progress.json`: what the device has of Hexa Fit in
  /// E-COM-2.
  static Map<String, Object?> fitOnTheDevice() =>
      _read('$_examples/E-COM-2.device.progress.json');

  /// `E-COM-2.consolidated.progress.json`: the device and the server of
  /// E-COM-2 consolidated.
  static Map<String, Object?> fitConsolidated() =>
      _read('$_examples/E-COM-2.consolidated.progress.json');

  /// The `allProgress` of `GET /v1/me/progress` with [games].
  static Map<String, Object?> all(List<Object?> games) => {'games': games};

  /// [fitOnTheServer] with [change] applied to the attempt of
  /// `fit-hex-001`.
  static Map<String, Object?> fitOnTheServerWithFirstAttempt(
    void Function(Map<String, Object?> attempt) change,
  ) {
    final json = fitOnTheServer();
    final hex = _section(json, 'hex');
    final levels = hex['levels'] = _map(hex['levels']);
    final first = _map(levels['fit-hex-001']);
    change(first);
    levels['fit-hex-001'] = first;
    return json;
  }

  /// The answer to a sync that sent [levels] of Hexa Fit on `hex`: their
  /// value in `E-COM-2.consolidated.progress.json`, and no other level.
  static Map<String, Object?> fitAnswer(List<String> levels) {
    final json = _read('$_examples/E-COM-2.consolidated.progress.json');
    final hex = _section(json, 'hex');
    final all = _map(hex['levels']);
    hex['levels'] = {for (final id in levels) id: all[id]};
    return json;
  }

  /// [fitAnswer] of [levels] with [change] applied to the attempt of the
  /// first one.
  static Map<String, Object?> fitAnswerWithFirstAttempt(
    List<String> levels,
    void Function(Map<String, Object?> attempt) change,
  ) {
    final json = fitAnswer(levels);
    final hex = _section(json, 'hex');
    final hexLevels = hex['levels'] = _map(hex['levels']);
    final first = _map(hexLevels[levels.first]);
    change(first);
    hexLevels[levels.first] = first;
    return json;
  }

  /// The answer to a sync that sent level `sort-any-002` of Hexa Sort on
  /// `hex`, an attempt with moves and score and without stars or time.
  static Map<String, Object?> sortAnswer() => {
    'gameId': 'hexa-sort',
    'sections': {
      'hex': {
        'kind': 'levels',
        'levels': {
          'sort-any-002': {
            'moves': 12,
            'score': 240,
            'achievedAt': '2026-11-10T15:00:00Z',
          },
        },
      },
    },
  };

  /// [json] with the section of [topology] as a copy that can be changed.
  static Map<String, Object?> _section(
    Map<String, Object?> json,
    String topology,
  ) {
    final sections = Map.of(_map(json['sections']));
    final section = sections[topology] = Map.of(_map(sections[topology]));
    json['sections'] = sections;
    return section;
  }

  static Map<String, Object?> _map(Object? json) => switch (json) {
    final Map<String, Object?> map => Map.of(map),
    _ => throw StateError('expected a JSON object'),
  };

  static Map<String, Object?> _read(String path) =>
      _map(jsonDecode(File(path).readAsStringSync()));
}
