/// The honey of a profile: the spend history, the wallet computed from it
/// and the last wallet the server sent (RN-ECO-20 to 22, 31, 32, D-263).
library;

import 'reward_policy.dart';
import 'shop.dart';

/// Why honey or inventory was spent (RN-ECO-20).
enum SpendKind {
  /// An item bought in the shop.
  purchase,

  /// A power used in a game.
  power,
}

/// One entry of the spend history (RN-ECO-20): entries are only added,
/// never changed, and the server keeps them by [id] (RN-ECO-30).
final class SpendEntry {
  /// The entry [id] of [kind] on [item], paying [jars] and adding [units]
  /// to the inventory (negative when a power uses one), at [createdAt].
  ///
  /// Throws an [ArgumentError] if [id] or [item] is empty or [jars] is
  /// negative.
  SpendEntry({
    required this.id,
    required this.kind,
    required this.item,
    required this.jars,
    required this.units,
    required this.createdAt,
  }) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id', 'must not be empty');
    if (item.isEmpty) {
      throw ArgumentError.value(item, 'item', 'must not be empty');
    }
    if (jars < 0) throw ArgumentError.value(jars, 'jars', 'must be ≥ 0');
  }

  /// A UUID made on the phone (RN-ECO-20).
  final String id;

  /// Whether it is a purchase or a power.
  final SpendKind kind;

  /// The id of the item bought or of the power used.
  final String item;

  /// The jars paid: 0 if a power was paid with the inventory.
  final int jars;

  /// The units it adds to the inventory of [item] (RN-ECO-21).
  final int units;

  /// When it was made, by the wall clock (`IClock.now`).
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is SpendEntry &&
      other.id == id &&
      other.kind == kind &&
      other.item == item &&
      other.jars == jars &&
      other.units == units &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, kind, item, jars, units, createdAt);

  @override
  String toString() =>
      'SpendEntry($id, $kind, $item, jars: $jars, units: $units)';
}

/// The honey and the inventory of a profile (RN-ECO-21).
final class Wallet {
  Wallet._(this.earned, this.spent, Map<String, int> inventory, this._catalog)
    : inventory = Map.unmodifiable(inventory);

  /// The wallet of a profile with [earnings] that spent [entries].
  ///
  /// The entries are joined by id, so a repeated one counts once
  /// (RN-ECO-32). [catalog] says what each item adds to: a pack adds to
  /// its power (RN-ECO-21).
  factory Wallet.of({
    required Earnings earnings,
    required Iterable<SpendEntry> entries,
    required ShopCatalog catalog,
  }) {
    final unique = {for (final entry in entries) entry.id: entry}.values;
    final inventory = Map<String, int>.of(earnings.gifts);
    var spent = 0;
    for (final entry in unique) {
      spent += entry.jars;
      inventory.update(
        catalog.inventoryKeyOf(entry.item),
        (units) => units + entry.units,
        ifAbsent: () => entry.units,
      );
    }
    return Wallet._(earnings.earned, spent, inventory, catalog);
  }

  /// The honey earned (RN-ECO-10).
  final int earned;

  /// The jars spent (RN-ECO-21).
  final int spent;

  /// The units of each power, theme and avatar (RN-ECO-21).
  final Map<String, int> inventory;

  /// The jars left: negative if two phones spent offline (RN-ECO-32).
  int get balance => earned - spent;

  /// Whether [price] jars can be paid: the balance stays ≥ 0, so a
  /// negative balance pays nothing (RN-ECO-22, 32).
  bool canPay(int price) => price >= 0 && balance - price >= 0;

  /// The units of [key] in the inventory; can be negative after two
  /// phones spent offline (RN-ECO-32).
  int units(String key) => inventory[key] ?? 0;

  /// Whether one unit of [key] can be used: at least one is left
  /// (RN-POD-11, RN-ECO-32).
  bool canUse(String key) => units(key) >= 1;

  final ShopCatalog _catalog;

  /// The price in jars of one use of [power] without inventory, or `null`
  /// if it is not on sale (RN-POD-40).
  int? priceOfPower(String power) => _catalog.priceOfPower(power);

  /// The jars and inventory delta needed for one use, or `null` when this
  /// power is unaffordable. [after] is a power spend that has been approved
  /// in this turn and is still pending (RN-POD-11, 21).
  ({int jars, int units})? powerCost(String power, {SpendEntry? after}) {
    final alreadyUsed = after?.item == power ? after!.units : 0;
    if (units(power) + alreadyUsed >= 1) return (jars: 0, units: -1);
    final price = _catalog.priceOfPower(power);
    return price != null && balance - (after?.jars ?? 0) >= price
        ? (jars: price, units: 0)
        : null;
  }

  @override
  String toString() =>
      'Wallet(earned: $earned, spent: $spent, inventory: $inventory)';
}

/// The wallet of an account as the server last sent it (RN-ECO-31): the
/// app keeps it as the account's values.
final class WalletSnapshot {
  /// The server's [earned] and [spent] jars and [inventory], received at
  /// [updatedAt].
  WalletSnapshot({
    required this.earned,
    required this.spent,
    required Map<String, int> inventory,
    required this.updatedAt,
  }) : inventory = Map.unmodifiable(inventory);

  /// The honey the server computed with the account's progress.
  final int earned;

  /// The jars of the entries the server kept.
  final int spent;

  /// The account's inventory.
  final Map<String, int> inventory;

  /// When the app received it, by the wall clock (`IClock.now`).
  final DateTime updatedAt;

  /// The jars left.
  int get balance => earned - spent;

  @override
  bool operator ==(Object other) =>
      other is WalletSnapshot &&
      other.earned == earned &&
      other.spent == spent &&
      other.updatedAt == updatedAt &&
      other.inventory.length == inventory.length &&
      inventory.entries.every(
        (entry) => other.inventory[entry.key] == entry.value,
      );

  @override
  int get hashCode => Object.hash(
    earned,
    spent,
    updatedAt,
    Object.hashAllUnordered(
      inventory.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() =>
      'WalletSnapshot(earned: $earned, spent: $spent, inventory: $inventory)';
}
