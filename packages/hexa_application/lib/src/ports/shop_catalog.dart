import '../shop.dart';

/// The shop catalog of this version of the app (RN-TND-02), with an
/// identical copy in the API.
///
/// The file ships with the app: if it does not pass its checks, the
/// adapter throws a [FormatException], a packaging error that the tests
/// catch before a release, like the other configuration files it ships.
abstract interface class IShopCatalog {
  /// The catalog, already checked (RN-TND-04).
  Future<ShopCatalog> read();
}
