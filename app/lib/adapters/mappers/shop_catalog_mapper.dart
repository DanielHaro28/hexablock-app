import 'package:hexa_application/hexa_application.dart';

/// Reads the shop catalog from `assets/shop/catalog.json` (RN-TND-02, 03),
/// the same file the API reads.
///
/// Each item has its `id`, `kind`, `price`, `order` and `name` in each
/// language; a power or a pack names its `power` (and a pack its `units`),
/// a theme or an avatar its `look`, and a retired item says `retired`. A
/// file without this shape, or one that does not pass the checks of
/// RN-TND-04, fails with a [FormatException]: it is a broken build, not a
/// player's problem (SEC-MOB-06).
///
/// The checks: unique ids and positive whole prices (by shape and by
/// [ShopCatalog]); a pack of [minPackUnits] to [maxPackUnits] uses of a
/// power that an item of the catalog sells; names in Spanish and English;
/// and, when the app says which ones it has, a theme or an avatar that
/// names a set of tokens or a drawing that exists.
final class ShopCatalogMapper {
  /// The mapper. A theme `look` must be in [themes] and an avatar `look`
  /// in [avatars]; a `null` set skips that check, for an app that does not
  /// have them yet (TND-02).
  const ShopCatalogMapper({this.themes, this.avatars});

  /// The fewest uses a pack brings (RN-TND-04).
  static const minPackUnits = 2;

  /// The most uses a pack brings (RN-TND-04).
  static const maxPackUnits = 10;

  /// The sets of tokens the app has, or `null` to not check them.
  final Set<String>? themes;

  /// The drawings the app has, or `null` to not check them.
  final Set<String>? avatars;

  /// The catalog in [json].
  ShopCatalog fromJson(Map<String, Object?> json) {
    try {
      return switch (json) {
        {'items': final List<Object?> items} => _checked([
          for (final item in items) _item(item),
        ]),
        _ => throw FormatException('malformed shop catalog', json),
      };
    } on ArgumentError catch (error) {
      throw FormatException('invalid shop catalog: ${error.message}');
    }
  }

  // The file is checked whole, retired items included (RN-TND-04).
  ShopCatalog _checked(List<ShopItem> items) {
    final sold = {
      for (final item in items)
        if (item.kind == ShopItemKind.power) item.power,
    };
    for (final item in items) {
      for (final language in const ['es', 'en']) {
        if (item.name[language]?.trim().isEmpty ?? true) {
          throw FormatException('${item.id} has no name in $language');
        }
      }
      switch (item.kind) {
        case ShopItemKind.pack:
          if (item.units < minPackUnits || item.units > maxPackUnits) {
            throw FormatException(
              '${item.id} must bring $minPackUnits to $maxPackUnits units, '
              'not ${item.units}',
            );
          }
          if (!sold.contains(item.power)) {
            throw FormatException(
              '${item.id} is a pack of a power no item sells',
            );
          }
        case ShopItemKind.theme:
          _known(themes, item);
        case ShopItemKind.avatar:
          _known(avatars, item);
        case ShopItemKind.power:
      }
    }
    return ShopCatalog(items);
  }

  void _known(Set<String>? known, ShopItem item) {
    if (known != null && !known.contains(item.look)) {
      throw FormatException('${item.id} names a look the app does not have');
    }
  }

  ShopItem _item(Object? json) => switch (json) {
    {
          'id': final String id,
          'kind': final String kind,
          'price': final int price,
          'order': final int order,
          'name': final Map<String, Object?> name,
        } &&
        final Map<String, Object?> item =>
      ShopItem(
        id: id,
        kind: _kind(kind),
        price: price,
        order: order,
        name: {
          for (final MapEntry(:key, :value) in name.entries)
            key: switch (value) {
              final String text => text,
              _ => throw FormatException('malformed name of $id', json),
            },
        },
        power: _optional<String>(item, 'power'),
        units: _optional<int>(item, 'units') ?? 1,
        look: _optional<String>(item, 'look'),
        retired: _optional<bool>(item, 'retired') ?? false,
      ),
    _ => throw FormatException('malformed item', json),
  };

  ShopItemKind _kind(String name) => ShopItemKind.values.firstWhere(
    (kind) => kind.name == name,
    orElse: () => throw FormatException('unknown item kind', name),
  );

  T? _optional<T extends Object>(Map<String, Object?> json, String key) =>
      switch (json[key]) {
        final T value => value,
        null => null,
        _ => throw FormatException('malformed $key', json),
      };
}
