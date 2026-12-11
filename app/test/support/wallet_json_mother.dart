import 'dart:convert';
import 'dart:io';

import 'package:hexa_application/hexa_application.dart';

/// The wallet written as the contract writes it, for the gateway tests
/// (D-176; Khorikov, p. 45): the examples of `docs/contracts/examples/`
/// (D-23), read whole or changed in one place, and the same values as the
/// app reads them.
///
/// Each method gives a new map, so a test can change it without touching
/// another one. The files are read from the folder the tests run in, `app/`.
abstract final class WalletJsonMother {
  static const _examples = '../docs/contracts/examples';

  /// `E-ECO-2.wallet.json`: the wallet of an account after E-ECO-2, as
  /// `GET /v1/me/wallet` answers it.
  static Map<String, Object?> ecoTwo() =>
      _read('$_examples/E-ECO-2.wallet.json');

  /// `E-TND-3.spend-batch.json`: two purchases, the first one at a price
  /// that is not the catalog's.
  static Map<String, Object?> tndThreeBatch() =>
      _read('$_examples/E-TND-3.spend-batch.json');

  /// `E-TND-3.spend-result.json`: the first purchase of [tndThreeBatch]
  /// rejected with `price-mismatch`, the second accepted, and the wallet.
  static Map<String, Object?> tndThreeResult() =>
      _read('$_examples/E-TND-3.spend-result.json');

  /// [ecoTwo] with [change] applied to its first entry of the history.
  static Map<String, Object?> ecoTwoWithFirstEntry(
    void Function(Map<String, Object?> entry) change,
  ) {
    final json = ecoTwo();
    final history = [...json['history']! as List<Object?>];
    final first = Map<String, Object?>.of(
      history.first! as Map<String, Object?>,
    );
    change(first);
    history[0] = first;
    json['history'] = history;
    return json;
  }

  /// [tndThreeResult] with [change] applied to its outcomes.
  static Map<String, Object?> tndThreeResultWithOutcomes(
    void Function(List<Object?> outcomes) change,
  ) {
    final json = tndThreeResult();
    final outcomes = [
      for (final outcome in json['results']! as List<Object?>)
        Map<String, Object?>.of(outcome! as Map<String, Object?>),
    ];
    change(outcomes);
    json['results'] = outcomes;
    return json;
  }

  /// The entries of [tndThreeBatch], as the device keeps them.
  static List<SpendEntry> tndThreeEntries() => [
    _purchase(
      '7c9e6679-7425-40de-944b-e07fc1f90a01',
      'pack-sort-hammer-3',
      jars: 60,
      units: 3,
      at: DateTime.utc(2026, 12, 10, 16),
    ),
    _tndThreeAvatar(),
  ];

  /// What the app reads of [tndThreeResult].
  static SpendsResult tndThreeAnswer() => SpendsResult(
    outcomes: const [
      SpendOutcome.rejected(
        '7c9e6679-7425-40de-944b-e07fc1f90a01',
        'price-mismatch',
      ),
      SpendOutcome.accepted('7c9e6679-7425-40de-944b-e07fc1f90a02'),
    ],
    wallet: RemoteWallet(
      earned: 134,
      spent: 40,
      inventory: const {'avatar-abi-taza': 1, 'lines-bomb': 1},
      history: [_tndThreeAvatar()],
    ),
  );

  /// What the app reads of [ecoTwo].
  static RemoteWallet ecoTwoWallet() => RemoteWallet(
    earned: 134,
    spent: 110,
    inventory: const {'lines-bomb': 0, 'sort-hammer': 3},
    history: [
      _purchase(
        '3f2b8c1e-5a47-4d2e-9c61-0b7e4a9d1f01',
        'pack-sort-hammer-3',
        jars: 75,
        units: 3,
        at: DateTime.utc(2026, 12, 10, 15),
      ),
      SpendEntry(
        id: '3f2b8c1e-5a47-4d2e-9c61-0b7e4a9d1f02',
        kind: SpendKind.power,
        item: 'lines-bomb',
        jars: 0,
        units: -1,
        createdAt: DateTime.utc(2026, 12, 10, 15, 5),
      ),
      SpendEntry(
        id: '3f2b8c1e-5a47-4d2e-9c61-0b7e4a9d1f03',
        kind: SpendKind.power,
        item: 'lines-bomb',
        jars: 35,
        units: 0,
        createdAt: DateTime.utc(2026, 12, 10, 15, 6),
      ),
    ],
  );

  static SpendEntry _tndThreeAvatar() => _purchase(
    '7c9e6679-7425-40de-944b-e07fc1f90a02',
    'avatar-abi-taza',
    jars: 40,
    units: 1,
    at: DateTime.utc(2026, 12, 10, 16, 1),
  );

  static SpendEntry _purchase(
    String id,
    String item, {
    required int jars,
    required int units,
    required DateTime at,
  }) => SpendEntry(
    id: id,
    kind: SpendKind.purchase,
    item: item,
    jars: jars,
    units: units,
    createdAt: at,
  );

  static Map<String, Object?> _read(String path) =>
      switch (jsonDecode(File(path).readAsStringSync())) {
        final Map<String, Object?> json => Map.of(json),
        _ => throw StateError('expected a JSON object'),
      };
}
