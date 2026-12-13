import 'package:hexa_application/hexa_application.dart';

/// Plain storage record for a local player profile (`profiles` table,
/// ARQ-04 §2).
typedef StoredProfile = ({
  String id,
  String kind,
  String? displayName,
  String? avatarId,
  int createdAtMs,
  bool isActive,
});

/// Persistence driver for local player profiles (ARQ-04 §2).
///
/// Implementations translate storage errors into [PersistenceException] (D-39).
abstract interface class ProfileStorage {
  /// Reads all rows currently marked active.
  Future<List<StoredProfile>> readActive();

  /// Reads the profile row with [id], or `null` if absent.
  Future<StoredProfile?> readById(String id);

  /// Deactivates all profiles and activates [profile] atomically, upserting
  /// in place so existing foreign-key rows are preserved (RNF-35).
  Future<void> activate(StoredProfile profile);

  /// Updates the chosen [avatarId] for [profileId].
  Future<void> updateAvatar(String profileId, String? avatarId);
}
