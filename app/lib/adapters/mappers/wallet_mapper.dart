import 'package:hexa_application/hexa_application.dart';

import 'contract_values.dart';

/// Writes the spend entries the app sends to the API and reads the wallet
/// that comes back, as `docs/contracts/schemas/wallet.schema.json` says
/// (RN-ECO-30 to 34, D-263).
///
/// Only spend entries go up, never earned honey (RN-ECO-31). The answer to
/// a batch has one outcome per entry, in the order of the batch, so
/// [readResult] only takes an answer whose outcomes name exactly the
/// entries that were sent, in that order. A wallet whose `balance` is not
/// `earned` - `spent`, or whose history repeats an id, does not follow the
/// contract either. Anything that does not follow it never reaches the
/// device (SEC-MOB-06): the mapper gives `null` and never says why, so no
/// value of the answer reaches a log.
final class WalletMapper {
  /// The mapper.
  const WalletMapper();

  /// The most items an `inventory` holds (`wallet.schema.json`).
  static const maxInventory = 200;

  /// The most jars an entry pays (`spendEntry.jars`).
  static const maxJars = 100000;

  /// The most units an entry adds or takes (`spendEntry.units`).
  static const maxUnits = 100;

  static const _walletKeys = {
    'earned',
    'spent',
    'balance',
    'inventory',
    'history',
  };
  static const _entryKeys = {
    'id',
    'kind',
    'item',
    'jars',
    'units',
    'createdAt',
  };
  static const _kinds = {
    'purchase': SpendKind.purchase,
    'power': SpendKind.power,
  };
  static const _reasons = {
    'negative-jars',
    'negative-units',
    'unknown-item',
    'item-retired',
    'unknown-power',
    'price-mismatch',
    'units-mismatch',
    'cosmetic-already-bought',
  };

  static final _spendId = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
  static final _itemId = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');
  static const _maxItemId = 64;

  /// The body of `POST /v1/me/wallet/spends` for [entries]: its
  /// `spendBatch`.
  Map<String, Object?> batchOf(List<SpendEntry> entries) => {
    'entries': [for (final entry in entries) _entryOf(entry)],
  };

  /// The `spendResult` in [json] that answers [sent], or `null` if [json]
  /// is not one or its outcomes do not name the entries of [sent], in their
  /// order.
  SpendsResult? readResult(Object? json, List<SpendEntry> sent) {
    if (json is! Map<Object?, Object?> ||
        json.length != 2 ||
        !json.containsKey('results')) {
      return null;
    }
    final results = json['results'];
    final wallet = readWallet(json['wallet']);
    if (results is! List<Object?> ||
        results.length != sent.length ||
        results.length > SpendsResult.maxEntries ||
        wallet == null) {
      return null;
    }
    final outcomes = <SpendOutcome>[];
    for (var i = 0; i < results.length; i++) {
      final outcome = _outcome(results[i]);
      if (outcome == null || outcome.id != sent[i].id) return null;
      outcomes.add(outcome);
    }
    return SpendsResult(outcomes: outcomes, wallet: wallet);
  }

  /// The `wallet` in [json], the answer of `GET /v1/me/wallet`, or `null`
  /// if [json] is not one.
  RemoteWallet? readWallet(Object? json) {
    if (json is! Map<Object?, Object?> ||
        json.length != _walletKeys.length ||
        !_walletKeys.every(json.containsKey)) {
      return null;
    }
    final earned = _count(json['earned']);
    final spent = _count(json['spent']);
    final balance = json['balance'];
    final inventory = _inventory(json['inventory']);
    final history = _history(json['history']);
    if (earned == null ||
        spent == null ||
        balance is! int ||
        balance != earned - spent ||
        inventory == null ||
        history == null) {
      return null;
    }
    return RemoteWallet(
      earned: earned,
      spent: spent,
      inventory: inventory,
      history: history,
    );
  }

  /// [json] as the units of each item (`inventory`), or `null`. A count may
  /// be negative after two phones spent offline (RN-ECO-32).
  static Map<String, int>? _inventory(Object? json) {
    if (json is! Map<Object?, Object?> || json.length > maxInventory) {
      return null;
    }
    final read = <String, int>{};
    for (final MapEntry(:key, :value) in json.entries) {
      if (!_isItemId(key) || value is! int) return null;
      read[key! as String] = value;
    }
    return read;
  }

  /// [json] as the kept entries, oldest first, or `null` if one is not an
  /// entry or an id comes twice.
  static List<SpendEntry>? _history(Object? json) {
    if (json is! List<Object?>) return null;
    final read = <SpendEntry>[];
    final ids = <String>{};
    for (final item in json) {
      final entry = _entry(item);
      if (entry == null || !ids.add(entry.id)) return null;
      read.add(entry);
    }
    return read;
  }

  /// [json] as a `spendEntry` the server keeps, or `null`. A kept entry
  /// never pays negative jars: the server rejects it (RN-ECO-33).
  static SpendEntry? _entry(Object? json) {
    if (json is! Map<Object?, Object?> ||
        json.length != _entryKeys.length ||
        !_entryKeys.every(json.containsKey)) {
      return null;
    }
    final id = json['id'];
    final kind = _kinds[json['kind']];
    final item = json['item'];
    final jars = json['jars'];
    final units = json['units'];
    final createdAt = readContractInstant(json['createdAt']);
    if (!_isSpendId(id) ||
        kind == null ||
        !_isItemId(item) ||
        jars is! int ||
        jars < 0 ||
        jars > maxJars ||
        units is! int ||
        units.abs() > maxUnits ||
        createdAt == null) {
      return null;
    }
    return SpendEntry(
      id: id! as String,
      kind: kind,
      item: item! as String,
      jars: jars,
      units: units,
      createdAt: createdAt,
    );
  }

  /// [json] as a `spendOutcome`, or `null`.
  static SpendOutcome? _outcome(Object? json) {
    if (json is! Map<Object?, Object?>) return null;
    final id = json['id'];
    if (!_isSpendId(id)) return null;
    return switch (json) {
      {'status': 'accepted'} when json.length == 2 => SpendOutcome.accepted(
        id! as String,
      ),
      {'status': 'rejected', 'reason': final String reason}
          when json.length == 3 && _reasons.contains(reason) =>
        SpendOutcome.rejected(id! as String, reason),
      _ => null,
    };
  }

  static Map<String, Object?> _entryOf(SpendEntry entry) => {
    'id': entry.id,
    'kind': switch (entry.kind) {
      SpendKind.purchase => 'purchase',
      SpendKind.power => 'power',
    },
    'item': entry.item,
    'jars': entry.jars,
    'units': entry.units,
    'createdAt': contractInstantOf(entry.createdAt),
  };

  static bool _isSpendId(Object? json) =>
      json is String && _spendId.hasMatch(json);

  static bool _isItemId(Object? json) =>
      json is String && json.length <= _maxItemId && _itemId.hasMatch(json);

  /// [json] if it is a whole number of at least 0, or `null`.
  static int? _count(Object? json) => json is int && json >= 0 ? json : null;
}
