/// What the device sends to the API to sync the honey of an account and
/// what it gets back (RN-ECO-30 to 34, D-263, ARQ-04 §4): only spend
/// entries go up, never earned honey (RN-ECO-31).
library;

import 'wallet.dart';

/// The wallet of an account as the server keeps it: the `wallet` of the
/// contract (`GET /v1/me/wallet`, RN-ECO-31, 34).
final class RemoteWallet {
  /// The [earned] honey the server computed with the account's progress,
  /// the [spent] jars of the entries it keeps, the [inventory] and the
  /// [history] of those entries, oldest first.
  RemoteWallet({
    required this.earned,
    required this.spent,
    required Map<String, int> inventory,
    required List<SpendEntry> history,
  }) : inventory = Map.unmodifiable(inventory),
       history = List.unmodifiable(history);

  /// The honey the server computed (RN-ECO-10, 31).
  final int earned;

  /// The jars of the entries the server keeps (RN-ECO-21).
  final int spent;

  /// The units of each power, theme and avatar (RN-ECO-21).
  final Map<String, int> inventory;

  /// Every entry the server keeps (RN-ECO-34).
  final List<SpendEntry> history;

  /// The jars left: negative after two phones spent offline (RN-ECO-32).
  int get balance => earned - spent;

  /// These values as the device keeps them, received at [receivedAt]
  /// (RN-ECO-31).
  WalletSnapshot snapshotAt(DateTime receivedAt) => WalletSnapshot(
    earned: earned,
    spent: spent,
    inventory: inventory,
    updatedAt: receivedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is RemoteWallet &&
      other.earned == earned &&
      other.spent == spent &&
      other.inventory.length == inventory.length &&
      inventory.entries.every(
        (entry) => other.inventory[entry.key] == entry.value,
      ) &&
      _sameInOrder(other.history, history);

  @override
  int get hashCode => Object.hash(
    earned,
    spent,
    Object.hashAllUnordered(
      inventory.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    Object.hashAll(history),
  );

  @override
  String toString() =>
      'RemoteWallet(earned: $earned, spent: $spent, inventory: $inventory, '
      'history: ${history.length} entries)';
}

/// What the server did with one spend entry it received: the
/// `spendOutcome` of the contract (RN-ECO-33).
final class SpendOutcome {
  /// The server keeps the entry [id], or already kept it (RN-ECO-30).
  const SpendOutcome.accepted(this.id) : reason = null;

  /// The server does not keep the entry [id], because of [reason]: a code
  /// of the contract, such as `price-mismatch` or `item-retired`
  /// (RN-ECO-33, D-277).
  const SpendOutcome.rejected(this.id, String this.reason);

  /// The id of the entry.
  final String id;

  /// Why the server rejected it, or `null` if it kept it.
  final String? reason;

  /// Whether the server keeps the entry.
  bool get accepted => reason == null;

  @override
  bool operator ==(Object other) =>
      other is SpendOutcome && other.id == id && other.reason == reason;

  @override
  int get hashCode => Object.hash(id, reason);

  @override
  String toString() => accepted
      ? 'SpendOutcome.accepted($id)'
      : 'SpendOutcome.rejected($id, $reason)';
}

/// The answer to one batch of spend entries: one outcome per entry, in the
/// order of the batch, and the wallet after keeping the accepted ones (the
/// `spendResult` of the contract, RN-ECO-30 to 33).
final class SpendsResult {
  /// The [outcomes] of a batch and the [wallet] of the account after it.
  ///
  /// Throws an [ArgumentError] if there are more than [maxEntries]
  /// outcomes: the gateway checks the answer first, so that is a
  /// programming error.
  SpendsResult({required List<SpendOutcome> outcomes, required this.wallet})
    : outcomes = List.unmodifiable(outcomes) {
    if (outcomes.length > maxEntries) {
      throw ArgumentError.value(
        outcomes.length,
        'outcomes',
        'must be at most $maxEntries',
      );
    }
  }

  /// The most entries one batch carries (`spendBatch.entries.maxItems` of
  /// the contract).
  static const maxEntries = 100;

  /// What happened to each entry, in the order of the batch.
  final List<SpendOutcome> outcomes;

  /// The wallet of the account after the batch (RN-ECO-31).
  final RemoteWallet wallet;

  @override
  bool operator ==(Object other) =>
      other is SpendsResult &&
      other.wallet == wallet &&
      _sameInOrder(other.outcomes, outcomes);

  @override
  int get hashCode => Object.hash(Object.hashAll(outcomes), wallet);

  @override
  String toString() => 'SpendsResult($outcomes, $wallet)';
}

/// Whether [a] and [b] hold equal elements in the same order.
bool _sameInOrder<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
