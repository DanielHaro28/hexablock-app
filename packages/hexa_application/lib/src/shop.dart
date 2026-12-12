/// The shop catalog: what can be bought with honey (RN-TND-01 to 03).
///
/// The file and its checks (RN-TND-04) live outside this layer; here the
/// catalog is a value the wallet and the use cases read.
library;

/// The kinds of item of the shop (RN-TND-01).
enum ShopItemKind {
  /// One use of a power: its price is what a power costs without
  /// inventory (RN-POD-11).
  power,

  /// Several uses of a power, cheaper than one by one.
  pack,

  /// Another set of colours of the app.
  theme,

  /// An icon of the profile.
  avatar,
}

/// One item of the catalog (RN-TND-02).
final class ShopItem {
  /// The item [id] of [kind] for [price] jars, shown in place [order] with
  /// its [name] in each language.
  ///
  /// A power or a pack adds [units] uses of [power]; a theme or an avatar
  /// is one unit of itself and names its [look] (the set of tokens or the
  /// drawing of the app). A [retired] item is no longer sold, but what
  /// was bought with it still counts (RN-TND-03).
  ///
  /// Throws an [ArgumentError] if [id] is empty, [price] or [units] is not
  /// positive, a power or a pack has no [power], or a theme or an avatar
  /// has one.
  ShopItem({
    required this.id,
    required this.kind,
    required this.price,
    required this.order,
    required Map<String, String> name,
    this.power,
    this.units = 1,
    this.look,
    this.retired = false,
  }) : name = Map.unmodifiable(name) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id', 'must not be empty');
    if (price < 1) throw ArgumentError.value(price, 'price', 'must be ≥ 1');
    if (units < 1) throw ArgumentError.value(units, 'units', 'must be ≥ 1');
    final needsPower = kind == ShopItemKind.power || kind == ShopItemKind.pack;
    if (needsPower != (power != null)) {
      throw ArgumentError.value(
        power,
        'power',
        needsPower ? 'is required for a $kind' : 'must be null for a $kind',
      );
    }
  }

  /// The readable id, which never changes nor is reused (RN-TND-03).
  final String id;

  /// What kind of item it is.
  final ShopItemKind kind;

  /// Its price in jars; it never changes (RN-TND-03).
  final int price;

  /// Its place in the shop.
  final int order;

  /// Its name in each language (`es`, `en`).
  final Map<String, String> name;

  /// The power it gives uses of, for a power or a pack.
  final String? power;

  /// How many units it adds to the inventory.
  final int units;

  /// The set of tokens of a theme or the drawing of an avatar.
  final String? look;

  /// Whether it is no longer sold (RN-TND-03).
  final bool retired;

  /// Whether it is bought only once: a theme or an avatar (RN-TND-12).
  bool get isUnique =>
      kind == ShopItemKind.theme || kind == ShopItemKind.avatar;

  /// What it adds to in the inventory: the power of a power or a pack, and
  /// the item itself for a theme or an avatar (RN-ECO-21).
  String get inventoryKey => power ?? id;

  @override
  String toString() => 'ShopItem($id, $kind, $price)';
}

/// The items of the shop (RN-TND-02).
///
/// It and [ShopItem] only reject what cannot exist (a repeated id, a pack
/// without a power). The other checks of RN-TND-04 (a pack of 2 to 10
/// units, names in `es` and `en`, themes and avatars the app has) belong
/// to the reader of the file (TND-01), which also turns any of these
/// errors into the [FormatException] its port promises.
final class ShopCatalog {
  /// A catalog with [items].
  ///
  /// Throws an [ArgumentError] if two items share an id (RN-TND-03).
  ShopCatalog(Iterable<ShopItem> items)
    : _byId = {for (final item in items) item.id: item} {
    if (_byId.length != items.length) {
      throw ArgumentError.value(items, 'items', 'repeat an id');
    }
  }

  final Map<String, ShopItem> _byId;

  /// The items on sale, in their [ShopItem.order]: the retired ones are
  /// not (RN-TND-03).
  List<ShopItem> get items => List.unmodifiable(
    _byId.values.where((item) => !item.retired).toList()
      ..sort((a, b) => a.order.compareTo(b.order)),
  );

  /// The items of [kind] in their [ShopItem.order], the retired ones
  /// included: what was bought is kept (RN-TND-13).
  List<ShopItem> ofKind(ShopItemKind kind) => List.unmodifiable(
    _byId.values.where((item) => item.kind == kind).toList()
      ..sort((a, b) => a.order.compareTo(b.order)),
  );

  /// The item [id], also a retired one (what was bought with it still
  /// counts, RN-TND-03), or `null` if the catalog does not have it.
  ShopItem? byId(String id) => _byId[id];

  /// The price of one use of [power] without inventory, or `null` if no
  /// item on sale sells it alone (RN-POD-11).
  int? priceOfPower(String power) {
    for (final item in _byId.values) {
      if (item.kind == ShopItemKind.power &&
          item.power == power &&
          !item.retired) {
        return item.price;
      }
    }
    return null;
  }

  /// What the item [id] adds to in the inventory; an item the catalog
  /// does not know yet adds to itself (RN-ECO-21).
  String inventoryKeyOf(String id) => _byId[id]?.inventoryKey ?? id;
}
