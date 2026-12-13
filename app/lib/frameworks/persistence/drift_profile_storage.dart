import 'package:drift/drift.dart';

import '../../adapters/repositories/stores/profile_storage.dart';
import 'app_database.dart';
import 'drift_error.dart';

/// Thin Drift driver implementing [ProfileStorage] without domain rules
/// (ARQ-04 §2, RNF-35).
final class DriftProfileStorage implements ProfileStorage {
  /// Creates a Drift driver backed by [_db].
  const DriftProfileStorage(this._db);

  final AppDatabase _db;

  @override
  Future<List<StoredProfile>> readActive() => runDrift(() async {
    final rows = await (_db.select(
      _db.profiles,
    )..where((row) => row.isActive.equals(true))).get();
    return [for (final row in rows) _toStored(row)];
  });

  @override
  Future<StoredProfile?> readById(String id) => runDrift(() async {
    final row = await (_db.select(
      _db.profiles,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toStored(row);
  });

  @override
  Future<void> activate(ActivateProfile profile) => runDrift(
    () => _db.transaction(() async {
      await _db
          .update(_db.profiles)
          .write(const ProfilesCompanion(isActive: Value(false)));
      // Upsert in place so existing progress rows referencing this profile are
      // never dropped by ON DELETE CASCADE (RNF-35).
      await _db
          .into(_db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: profile.id,
              kind: profile.kind,
              displayName: Value(profile.displayName),
              isActive: const Value(true),
              createdAt: profile.createdAtMs,
            ),
            onConflict: DoUpdate(
              (_) => ProfilesCompanion(
                displayName: Value(profile.displayName),
                isActive: const Value(true),
              ),
            ),
          );
    }),
  );

  @override
  Future<void> updateAvatar(String profileId, String? avatarId) => runDrift(
    () => (_db.update(_db.profiles)..where((row) => row.id.equals(profileId)))
        .write(ProfilesCompanion(avatarId: Value(avatarId))),
  );

  static StoredProfile _toStored(ProfileRow row) => (
    id: row.id,
    kind: row.kind,
    displayName: row.displayName,
    avatarId: row.avatarId,
    createdAtMs: row.createdAt,
    isActive: row.isActive,
  );
}
