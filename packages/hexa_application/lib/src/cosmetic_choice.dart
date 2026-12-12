import 'shop.dart';
import 'wallet.dart';

/// What a profile can choose among its cosmetics of one kind, a theme or an
/// avatar, and which one it uses (RN-TND-20, 21).
///
/// Not choosing is always possible: [selected] is `null` with the default
/// theme, or with no avatar.
final class CosmeticChoice {
  /// A choice of [selected] among [owned].
  const CosmeticChoice({this.selected, this.owned = const []});

  /// The items of [kind] of [catalog] that are in the inventory of [wallet],
  /// the retired ones included (RN-TND-13).
  static List<ShopItem> ownedIn(
    ShopCatalog catalog,
    Wallet wallet,
    ShopItemKind kind,
  ) => [
    for (final item in catalog.ofKind(kind))
      if (wallet.canUse(item.inventoryKey)) item,
  ];

  /// The item in use, or `null` for none.
  final ShopItem? selected;

  /// The items in the inventory, in the order of the shop.
  final List<ShopItem> owned;

  @override
  bool operator ==(Object other) =>
      other is CosmeticChoice &&
      other.selected == selected &&
      other.owned.length == owned.length &&
      List.generate(
        owned.length,
        (i) => other.owned[i] == owned[i],
      ).every((same) => same);

  @override
  int get hashCode => Object.hash(selected, Object.hashAll(owned));

  @override
  String toString() =>
      'CosmeticChoice(${selected?.id}, owned: ${owned.length})';
}
