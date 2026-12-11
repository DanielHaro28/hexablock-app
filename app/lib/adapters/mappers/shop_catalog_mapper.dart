import 'package:hexa_application/hexa_application.dart';

/// Reads the shop catalog from `assets/shop/catalog.json` (RN-TND-02, 03),
/// the same file the API reads.
///
/// Each item has its `id`, `kind`, `price`, `order` and `name` in each
/// language; a power or a pack names its `power` (and a pack its `units`),
/// a theme or an avatar its `look`, and a retired item says `retired`. A
/// file without this shape, or with an item the catalog rejects, fails
/// with a [FormatException]: it is a broken build, not a player's problem.
/// The other checks of RN-TND-04 are of TND-01.
final class ShopCatalogMapper {
  /// The mapper.
  const ShopCatalogMapper();

  /// The catalog in [json].
  ShopCatalog fromJson(Map<String, Object?> json) {
    try {
      return switch (json) {
        {'items': final List<Object?> items} => ShopCatalog([
          for (final item in items) _item(item),
        ]),
        _ => throw FormatException('malformed shop catalog', json),
      };
    } on ArgumentError catch (error) {
      throw FormatException('invalid shop catalog: ${error.message}');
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
