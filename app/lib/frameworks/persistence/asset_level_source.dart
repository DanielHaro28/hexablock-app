import 'package:flutter/services.dart';

import '../../adapters/repositories/stores/level_storage.dart';
import 'json_asset.dart';

/// Reads raw JSON objects of bundled levels from `assets/levels/<gameId>/`
/// for `LocalLevelRepository` (D-53).
final class AssetLevelSource implements BundledLevelSource {
  /// Creates a bundled level source backed by [_bundle].
  const AssetLevelSource(this._bundle);

  /// Root folder of bundled levels in the app assets.
  static const folder = 'assets/levels';

  final AssetBundle _bundle;

  @override
  Future<List<Map<String, Object?>>> readBundledJson(String gameId) async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    final prefix = '$folder/$gameId/';
    final result = <Map<String, Object?>>[];
    for (final path in manifest.listAssets()) {
      if (!path.startsWith(prefix) || !path.endsWith('.json')) continue;
      result.add(await readJsonAsset(_bundle, path));
    }
    return result;
  }
}
