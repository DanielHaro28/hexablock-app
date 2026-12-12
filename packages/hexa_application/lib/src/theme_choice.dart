import 'shop.dart';
import 'wallet.dart';

/// The themes a profile can choose and the one it plays with (RN-TND-20).
///
/// The default theme of the app is not an item of the shop: it is always
/// there, and [selected] is `null` while it is the one in use.
final class ThemeChoice {
  /// A choice of [selected] among [owned] and the default theme.
  const ThemeChoice({this.selected, this.owned = const []});

  /// The themes of [catalog] that are in the inventory of [wallet], the
  /// retired ones included (RN-TND-13).
  static List<ShopItem> ownedIn(ShopCatalog catalog, Wallet wallet) => [
    for (final item in catalog.ofKind(ShopItemKind.theme))
      if (wallet.canUse(item.inventoryKey)) item,
  ];

  /// The theme in use, or `null` for the default one.
  final ShopItem? selected;

  /// The themes in the inventory, in the order of the shop.
  final List<ShopItem> owned;

  @override
  bool operator ==(Object other) =>
      other is ThemeChoice &&
      other.selected == selected &&
      other.owned.length == owned.length &&
      List.generate(
        owned.length,
        (i) => other.owned[i] == owned[i],
      ).every((same) => same);

  @override
  int get hashCode => Object.hash(selected, Object.hashAll(owned));

  @override
  String toString() => 'ThemeChoice(${selected?.id}, owned: ${owned.length})';
}
