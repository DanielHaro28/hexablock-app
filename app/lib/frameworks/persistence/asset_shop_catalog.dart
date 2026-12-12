import 'package:flutter/services.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/mappers/shop_catalog_mapper.dart';
import '../theme/avatar_drawings.dart';
import '../theme/hexa_colors.dart';
import 'json_asset.dart';

/// The shop catalog bundled in the app (ARQ-03 §4, RN-TND-02):
/// `assets/shop/catalog.json`, read once and kept.
///
/// A file that does not have the shape of [ShopCatalogMapper] is a broken
/// build, so its [FormatException] goes up to `ExceptionAspect`.
final class AssetShopCatalog implements IShopCatalog {
  /// The catalog in [_bundle], read with [_mapper].
  AssetShopCatalog(
    this._bundle, [
    this._mapper = const ShopCatalogMapper(
      themes: HexaColors.looks,
      avatars: {...avatarLooks},
    ),
  ]);

  /// Where the file is in the bundle.
  static const asset = 'assets/shop/catalog.json';

  final AssetBundle _bundle;
  final ShopCatalogMapper _mapper;
  Future<ShopCatalog>? _catalog;

  @override
  Future<ShopCatalog> read() =>
      _catalog ??= readJsonAsset(_bundle, asset).then(_mapper.fromJson);
}
