import 'package:hexa_application/hexa_application.dart';

/// The wallet API in memory, for the use case tests (D-56).
///
/// Like the server, it keeps the entries by id, so an entry it already
/// keeps is accepted again and changes nothing (RN-ECO-30, 32), and it
/// does not check the balance (RN-ECO-32). It rejects only the entries a
/// test names in [rejects], with their reason (RN-ECO-33): validating
/// against the catalog is the server's job. [earned] is the honey the
/// server computed (RN-ECO-31); the inventory adds the units of each item
/// kept.
final class FakeWalletGateway implements IWalletGateway {
  /// The honey the server computed with the account's progress.
  int earned = 0;

  /// The entries the server rejects, by id, with their reason.
  final rejects = <String, String>{};

  /// The batches that reached the API, in order.
  final received = <List<SpendEntry>>[];

  /// How many times the wallet was downloaded.
  int fetched = 0;

  /// What [pushSpends] and [fetch] throw, if set; nothing reaches the API
  /// then.
  AppException? failure;

  /// Runs while a batch travels, before the API answers.
  Future<void> Function()? whilePushing;

  /// Runs while [fetch] travels, before the API answers.
  Future<void> Function()? whileFetching;

  // The entries the server keeps, by id, in the order it got them.
  final _kept = <String, SpendEntry>{};

  /// The server already keeps [entries]: another phone of the account sent
  /// them.
  void keep(Iterable<SpendEntry> entries) {
    for (final entry in entries) {
      _kept.putIfAbsent(entry.id, () => entry);
    }
  }

  /// The entries the server keeps, in the order it got them.
  List<SpendEntry> get kept => List.unmodifiable(_kept.values);

  @override
  Future<SpendsResult> pushSpends(List<SpendEntry> entries) async {
    if (failure case final failure?) throw failure;
    if (entries.isEmpty || entries.length > SpendsResult.maxEntries) {
      // The contract rejects the whole body (`validation-failed`).
      throw const ValidationException({'/entries': 'size'});
    }
    received.add(List.unmodifiable(entries));
    await whilePushing?.call();
    final outcomes = [
      for (final entry in entries)
        if (rejects[entry.id] case final reason?)
          SpendOutcome.rejected(entry.id, reason)
        else
          _accept(entry),
    ];
    return SpendsResult(outcomes: outcomes, wallet: _wallet());
  }

  @override
  Future<RemoteWallet> fetch() async {
    if (failure case final failure?) throw failure;
    fetched++;
    await whileFetching?.call();
    return _wallet();
  }

  SpendOutcome _accept(SpendEntry entry) {
    _kept.putIfAbsent(entry.id, () => entry);
    return SpendOutcome.accepted(entry.id);
  }

  RemoteWallet _wallet() {
    final inventory = <String, int>{};
    var spent = 0;
    for (final entry in _kept.values) {
      spent += entry.jars;
      inventory.update(
        entry.item,
        (units) => units + entry.units,
        ifAbsent: () => entry.units,
      );
    }
    return RemoteWallet(
      earned: earned,
      spent: spent,
      inventory: inventory,
      history: _kept.values.toList(),
    );
  }
}
