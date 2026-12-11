import 'package:flutter/services.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/mappers/economy_config_mapper.dart';
import 'json_asset.dart';

/// The economy configuration bundled in the app (ARQ-03 §4, RN-COM-04):
/// `assets/economy/economy.json`, read once and kept.
///
/// A file that does not have the shape of [EconomyConfigMapper] is a
/// broken build, so its [FormatException] goes up to `ExceptionAspect`.
final class AssetEconomyConfig implements IEconomyConfig {
  /// The configuration in [_bundle], read with [_mapper].
  AssetEconomyConfig(
    this._bundle, [
    this._mapper = const EconomyConfigMapper(),
  ]);

  /// Where the file is in the bundle.
  static const asset = 'assets/economy/economy.json';

  final AssetBundle _bundle;
  final EconomyConfigMapper _mapper;
  Future<EconomyConfig>? _config;

  @override
  Future<EconomyConfig> read() =>
      _config ??= readJsonAsset(_bundle, asset).then(_mapper.fromJson);
}
