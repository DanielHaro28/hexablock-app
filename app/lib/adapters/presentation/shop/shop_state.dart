import 'package:hexa_application/hexa_application.dart';

/// Why the last purchase was not made (RN-TND-03, 12, RN-ECO-22).
enum ShopRejection {
  /// The item is no longer sold: «Este artículo ya no se vende».
  retired,

  /// The catalog does not have the item.
  unknown,

  /// A theme or an avatar the profile already has.
  alreadyOwned,

  /// The balance does not reach the price.
  cannotPay,

  /// The device could not write the spend; nothing changed.
  failed,
}

/// One item of the shop and what the profile has of it.
final class ShopEntry {
  /// The [item], the [units] of it in the inventory (RN-ECO-21) and whether
  /// the balance reaches its price ([affordable], RN-ECO-22).
  const ShopEntry(this.item, this.units, {required this.affordable});

  /// The item of the catalog.
  final ShopItem item;

  /// The units of what it adds to in the inventory.
  final int units;

  /// Whether the balance reaches the price (RN-ECO-22).
  final bool affordable;

  /// Whether it is a theme or an avatar the profile has: the shop shows
  /// «Usar» or «En uso» and does not sell it again (RN-TND-12).
  bool get owned => item.isUnique && units >= 1;

  @override
  bool operator ==(Object other) =>
      other is ShopEntry &&
      other.item == item &&
      other.units == units &&
      other.affordable == affordable;

  @override
  int get hashCode => Object.hash(item, units, affordable);
}

/// What the shop shows (RN-TND-01, 02).
sealed class ShopState {
  const ShopState();
}

/// The catalog and the wallet are being read.
final class ShopLoading extends ShopState {
  /// While loading.
  const ShopLoading();
}

/// The catalog or the wallet could not be read: the shop shows nothing.
final class ShopUnavailable extends ShopState {
  /// A shop that could not be read.
  const ShopUnavailable();
}

/// The items on sale in their `order`, with the balance (RN-TND-02,
/// RN-ECO-40).
final class ShopReady extends ShopState {
  /// The [entries] and the [balance], and why the last purchase was
  /// [rejected], if it was.
  const ShopReady(this.entries, this.balance, {this.rejected});

  /// The items on sale, in the order of the catalog.
  final List<ShopEntry> entries;

  /// The jars left.
  final int balance;

  /// Why the last purchase was not made, or `null`.
  final ShopRejection? rejected;

  @override
  bool operator ==(Object other) =>
      other is ShopReady &&
      other.balance == balance &&
      other.rejected == rejected &&
      _same(other.entries);

  bool _same(List<ShopEntry> others) {
    if (others.length != entries.length) return false;
    for (var i = 0; i < entries.length; i++) {
      if (others[i] != entries[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(balance, rejected, Object.hashAll(entries));
}
