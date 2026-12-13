import 'package:hexa_application/hexa_application.dart';

import 'stores/profile_storage.dart';

/// Local player profiles over [ProfileStorage] (ARQ-04 §2, RN-COM-81).
final class LocalProfileRepository implements IProfileRepository {
  /// Creates a profile repository backed by [_storage].
  const LocalProfileRepository(this._storage);

  final ProfileStorage _storage;

  @override
  Future<Profile> active() async {
    final rows = await _storage.readActive();
    return switch (rows) {
      // The port promises the guest when no profile is active.
      [] => await guest(),
      [final row] => _toDomain(row),
      // Only one profile is ever active (ARQ-04 §2): more is corrupt data.
      _ => throw const PersistenceException(),
    };
  }

  @override
  Future<void> activate(Profile profile) => _storage.activate((
    id: profile.id.value,
    kind: profile.kind.name,
    displayName: profile.displayName,
    avatarId: profile.avatarId,
    createdAtMs: profile.createdAt.toUtc().millisecondsSinceEpoch,
    isActive: true,
  ));

  @override
  Future<void> chooseAvatar(ProfileId profile, String? avatarId) =>
      _storage.updateAvatar(profile.value, avatarId);

  @override
  Future<Profile> guest() async {
    final row = await _storage.readById(ProfileId.guest.value);
    if (row == null) throw const PersistenceException();
    return _toDomain(row);
  }

  static Profile _toDomain(StoredProfile row) => Profile(
    id: ProfileId(row.id),
    // An unknown profile kind is corrupt data (D-39).
    kind:
        ProfileKind.values.asNameMap()[row.kind] ??
        (throw const PersistenceException()),
    displayName: row.displayName,
    avatarId: row.avatarId,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      row.createdAtMs,
      isUtc: true,
    ),
  );
}
