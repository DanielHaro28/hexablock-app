import 'package:flutter/services.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../adapters/mappers/level_mapper.dart';
import '../adapters/repositories/local_level_repository.dart';
import '../adapters/repositories/local_profile_repository.dart';
import '../adapters/repositories/local_progress_repository.dart';
import '../adapters/repositories/local_settings_repository.dart';
import '../adapters/repositories/local_spend_ledger_repository.dart';
import '../adapters/repositories/local_sync_outbox.dart';
import '../adapters/repositories/local_theme_repository.dart';
import '../adapters/repositories/local_wallet_snapshot_repository.dart';
import '../frameworks/persistence/app_database.dart';
import '../frameworks/persistence/asset_level_source.dart';
import '../frameworks/persistence/drift_downloaded_level_storage.dart';
import '../frameworks/persistence/drift_profile_storage.dart';
import '../frameworks/persistence/drift_progress_storage.dart';
import '../frameworks/persistence/drift_spend_ledger_storage.dart';
import '../frameworks/persistence/drift_unit_of_work.dart';
import '../frameworks/persistence/drift_wallet_snapshot_storage.dart';
import '../frameworks/persistence/memory/bundled_level_repository.dart';
import '../frameworks/persistence/memory/memory_profile_repository.dart';
import '../frameworks/persistence/memory/memory_progress_repository.dart';
import '../frameworks/persistence/memory/memory_saved_games.dart';
import '../frameworks/persistence/memory/memory_session_store.dart';
import '../frameworks/persistence/memory/memory_settings_repository.dart';
import '../frameworks/persistence/memory/memory_spend_ledger_repository.dart';
import '../frameworks/persistence/memory/memory_sync_outbox.dart';
import '../frameworks/persistence/memory/memory_theme_repository.dart';
import '../frameworks/persistence/memory/memory_unit_of_work.dart';
import '../frameworks/persistence/memory/memory_wallet_snapshot_repository.dart';
import '../frameworks/persistence/saved_game_storage.dart';
import '../frameworks/persistence/saved_game_store.dart';
import '../frameworks/platform/prefs_key_value_store.dart';

/// Every port that keeps something of the player, so the app is built either
/// over the device or over memory (PRG-05, RN-COM-114, D-145).
///
/// A port that writes is added here, and then both ways of building it have
/// to say where it writes.
final class DeviceStorage {
  const DeviceStorage._({
    required this.profiles,
    required this.progress,
    required this.unitOfWork,
    required this.settings,
    required this.themes,
    required this.sessions,
    required this.savedGames,
    required this.levels,
    required this.spends,
    required this.walletSnapshots,
    required this.outbox,
  });

  /// Over the database, the preferences and the secure storage of the
  /// device.
  factory DeviceStorage.onDevice({
    required AppDatabase database,
    required SharedPreferencesAsync preferences,
    required ISessionStore sessions,
    required AssetBundle bundle,
    required IClock clock,
    required LevelMapper levelMapper,
    required ILogger logger,
    ILevelRepository? levels,
  }) {
    final progressStorage = DriftProgressStorage(database);
    final keyValues = PrefsKeyValueStore(preferences);
    return DeviceStorage._(
      profiles: LocalProfileRepository(DriftProfileStorage(database)),
      progress: LocalProgressRepository(progressStorage),
      unitOfWork: DriftUnitOfWork(database),
      settings: LocalSettingsRepository(keyValues),
      themes: LocalThemeRepository(keyValues),
      sessions: sessions,
      savedGames: SavedGameStore(database, clock, logger),
      levels:
          levels ??
          LocalLevelRepository(
            DriftDownloadedLevelStorage(database),
            AssetLevelSource(bundle),
            clock,
            levelMapper,
          ),
      spends: LocalSpendLedgerRepository(DriftSpendLedgerStorage(database)),
      walletSnapshots: LocalWalletSnapshotRepository(
        DriftWalletSnapshotStorage(database),
      ),
      outbox: LocalSyncOutbox(progressStorage),
    );
  }

  /// Over memory only, for «Jugar sin guardar»: nothing is written on the
  /// device. It starts with [settings], what the device could still say.
  factory DeviceStorage.inMemory({
    required Settings settings,
    required AssetBundle bundle,
    required IClock clock,
    required LevelMapper levelMapper,
    ILevelRepository? levels,
  }) => DeviceStorage._(
    profiles: MemoryProfileRepository(clock),
    progress: MemoryProgressRepository(),
    unitOfWork: MemoryUnitOfWork(),
    settings: MemorySettingsRepository(settings),
    themes: MemoryThemeRepository(),
    sessions: MemorySessionStore(),
    savedGames: MemorySavedGames(),
    levels:
        levels ??
        BundledLevelRepository(AssetLevelSource(bundle), levelMapper),
    spends: MemorySpendLedgerRepository(),
    walletSnapshots: MemoryWalletSnapshotRepository(),
    outbox: MemorySyncOutbox(),
  );

  final IProfileRepository profiles;
  final IProgressRepository progress;
  final IUnitOfWork unitOfWork;
  final ISettingsRepository settings;
  final IThemeRepository themes;
  final ISessionStore sessions;
  final SavedGameRepositoryFactory savedGames;
  final ILevelRepository levels;
  final ISpendLedgerRepository spends;
  final IWalletSnapshotRepository walletSnapshots;
  final ISyncOutbox outbox;
}
