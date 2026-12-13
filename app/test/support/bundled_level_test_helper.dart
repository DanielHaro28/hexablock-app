import 'package:flutter/services.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';
import 'package:hexablock_app/adapters/repositories/local_level_repository.dart';
import 'package:hexablock_app/adapters/repositories/stores/level_storage.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_source.dart';

/// Reads bundled levels from [bundle] through [LocalLevelRepository] without
/// needing a Drift database (DRY helper for test support).
Future<List<LevelDefinition>> readBundledLevels(
  AssetBundle bundle,
  LevelMapper mapper,
  GameKey game,
) => LocalLevelRepository(
  const UnusedDownloadedLevelStorage(),
  AssetLevelSource(bundle),
  FakeClock(),
  mapper,
).bundled(game);

/// Stub [DownloadedLevelStorage] for tests that only read bundled levels.
final class UnusedDownloadedLevelStorage implements DownloadedLevelStorage {
  const UnusedDownloadedLevelStorage();

  @override
  Future<List<StoredDownloadedLevel>> readDownloaded(
    String gameId,
    List<String> topologies,
  ) => throw UnimplementedError();

  @override
  Future<String?> readCursor(String gameId, String topology) =>
      throw UnimplementedError();

  @override
  Future<void> storeLevelsAndCursor(
    String gameId,
    String topology,
    List<StoredDownloadedLevel> levels,
    String cursor,
  ) => throw UnimplementedError();
}
