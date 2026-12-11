import 'package:hexa_application/hexa_application.dart';

/// The economy configuration for the use case tests (D-56): the one it
/// was given, as `AssetEconomyConfig` gives the bundled file.
final class FakeEconomyConfig implements IEconomyConfig {
  /// The configuration [_config].
  const FakeEconomyConfig(this._config);

  final EconomyConfig _config;

  @override
  Future<EconomyConfig> read() async => _config;
}

/// The shop catalog for the use case tests (D-56): the one it was given,
/// as `AssetShopCatalog` gives the bundled file.
final class FakeShopCatalog implements IShopCatalog {
  /// The catalog [_catalog].
  const FakeShopCatalog(this._catalog);

  final ShopCatalog _catalog;

  @override
  Future<ShopCatalog> read() async => _catalog;
}
