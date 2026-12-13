import 'package:hexa_application/hexa_application.dart';

/// Plain storage record for a downloaded level (`downloaded_levels` table,
/// ARQ-04 §5, D-202).
typedef StoredDownloadedLevel = ({
  String id,
  String gameId,
  String topology,
  int order,
  int version,
  String json,
  int downloadedAtMs,
});

/// Reads raw JSON maps of bundled levels for a game from the app bundle
/// (D-53).
abstract interface class BundledLevelSource {
  /// Raw decoded JSON objects of every bundled level file for [gameId].
  Future<List<Map<String, Object?>>> readBundledJson(String gameId);
}

/// Persistence driver for downloaded levels and their sync cursors (ARQ-04 §5).
///
/// Implementations translate storage errors into [PersistenceException] (D-39).
abstract interface class DownloadedLevelStorage {
  /// Reads downloaded levels for [gameId] matching any topology in
  /// [topologies], ordered by `order` then `id`.
  Future<List<StoredDownloadedLevel>> readDownloaded(
    String gameId,
    List<String> topologies,
  );

  /// Reads the sync cursor for [gameId] and [topology], or `null` if absent.
  Future<String?> readCursor(String gameId, String topology);

  /// Stores [levels] and updates [cursor] for [gameId] and [topology] in a
  /// single transaction.
  Future<void> storeLevelsAndCursor(
    String gameId,
    String topology,
    List<StoredDownloadedLevel> levels,
    String cursor,
  );
}
