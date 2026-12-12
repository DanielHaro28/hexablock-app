import 'package:hexa_application/hexa_application.dart';

import 'economy_mother.dart';

/// A valid shop catalog for the tests, built in one place (D-176;
/// Khorikov, p. 45), with the prices of the catalog of RN-TND-02 on the
/// powers of [EconomyMother].
abstract final class ShopMother {
  /// One use of the [EconomyMother.hammer], for 30.
  static const hammer = EconomyMother.hammer;

  /// One use of the [EconomyMother.bomb], for 35.
  static const bomb = EconomyMother.bomb;

  /// Three uses of the [EconomyMother.hammer], for 75.
  static const hammerPack = 'pack-hammer-3';

  /// A theme, for 120.
  static const theme = 'theme-lavanda';

  /// An avatar, for 40.
  static const avatar = 'avatar-abi-taza';

  /// A theme that is no longer sold, for 100.
  static const retiredTheme = 'theme-old';

  /// One use of the bee eye, for 15 (RN-TND-02).
  static const eye = 'fit-eye';

  /// Three uses of the bee eye, for 40 (RN-TND-02).
  static const eyePack = 'pack-fit-eye-3';

  /// The catalog with the bee eye and its pack added to [catalog], the
  /// ones of `E-TND-2`.
  static ShopCatalog catalogWithEyePack() => ShopCatalog([
    ...catalog().items,
    item(retiredTheme, price: 100, look: 'old', retired: true),
    item(eye, kind: ShopItemKind.power, price: 15, order: 7, power: eye),
    item(
      eyePack,
      kind: ShopItemKind.pack,
      price: 40,
      order: 8,
      power: eye,
      units: 3,
    ),
  ]);

  /// The catalog with every item above.
  static ShopCatalog catalog() => ShopCatalog([
    item(
      theme,
      kind: ShopItemKind.theme,
      price: 120,
      order: 3,
      look: 'lavanda',
    ),
    item(hammer, kind: ShopItemKind.power, price: 30, order: 1, power: hammer),
    item(bomb, kind: ShopItemKind.power, price: 35, order: 2, power: bomb),
    item(
      hammerPack,
      kind: ShopItemKind.pack,
      price: 75,
      order: 4,
      power: hammer,
      units: 3,
    ),
    item(
      avatar,
      kind: ShopItemKind.avatar,
      price: 40,
      order: 5,
      look: 'abi-taza',
    ),
    item(
      retiredTheme,
      kind: ShopItemKind.theme,
      price: 100,
      order: 6,
      look: 'old',
      retired: true,
    ),
  ]);

  /// An item [id] of [kind] for [price], in place [order].
  static ShopItem item(
    String id, {
    ShopItemKind kind = ShopItemKind.theme,
    int price = 100,
    int order = 1,
    String? power,
    int units = 1,
    String? look,
    bool retired = false,
  }) => ShopItem(
    id: id,
    kind: kind,
    price: price,
    order: order,
    name: {'es': id, 'en': id},
    power: power,
    units: units,
    look: look,
    retired: retired,
  );
}
