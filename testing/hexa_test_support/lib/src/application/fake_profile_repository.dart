import 'package:hexa_application/hexa_application.dart';

/// A profile repository in memory for tests (D-56).
///
/// Starts with [ProfileId.guest] as both the guest and active profile, or
/// with another [active] one.
final class FakeProfileRepository implements IProfileRepository {
  /// A repository whose guest profile was created at [guestCreatedAt], and
  /// whose active profile is [active] (the guest by default).
  FakeProfileRepository({DateTime? guestCreatedAt, Profile? active})
    : _guest = Profile(
        id: ProfileId.guest,
        kind: ProfileKind.guest,
        createdAt: guestCreatedAt ?? DateTime.utc(2026, 11, 20),
      ) {
    _profiles[_guest.id] = _guest;
    _active = active ?? _guest;
    _profiles[_active.id] = _active;
  }

  final Profile _guest;
  final Map<ProfileId, Profile> _profiles = {};
  late Profile _active;

  /// All profiles currently stored, keyed by id.
  Map<ProfileId, Profile> get stored => Map.unmodifiable(_profiles);

  /// What [active] throws instead of giving the active profile, as the
  /// database does when the platform fails.
  AppException? activeFailure;

  @override
  Future<Profile> active() async {
    if (activeFailure case final failure?) throw failure;
    return _active;
  }

  /// What [activate] throws instead of changing the active profile, as the
  /// database does when the platform fails (D-236).
  AppException? activateFailure;

  @override
  Future<void> activate(Profile profile) async {
    if (activateFailure case final failure?) throw failure;
    keep(profile);
  }

  /// What [activate] does, at once, for the `given…` of a test: stores
  /// [profile] and makes it the active one. As on the device, a profile
  /// already stored keeps its kind and its date.
  void keep(Profile profile) {
    final stored = switch (_profiles[profile.id]) {
      final Profile before => Profile(
        id: before.id,
        kind: before.kind,
        displayName: profile.displayName,
        createdAt: before.createdAt,
        avatarId: before.avatarId,
      ),
      null => Profile(
        id: profile.id,
        kind: profile.kind,
        displayName: profile.displayName,
        createdAt: profile.createdAt,
      ),
    };
    _profiles[profile.id] = stored;
    _active = stored;
  }

  /// Makes the guest the active profile again, as after a logout, keeping
  /// the other profiles stored.
  void activateTheGuest() => _active = _profiles[_guest.id]!;

  /// What [chooseAvatar] does, at once, for the `given…` of a test.
  void wear(ProfileId id, String? avatarId) {
    final before = _profiles[id]!;
    final worn = Profile(
      id: before.id,
      kind: before.kind,
      displayName: before.displayName,
      createdAt: before.createdAt,
      avatarId: avatarId,
    );
    _profiles[id] = worn;
    if (_active.id == id) _active = worn;
  }

  @override
  Future<void> chooseAvatar(ProfileId profile, String? avatarId) async {
    if (activateFailure case final failure?) throw failure;
    wear(profile, avatarId);
  }

  @override
  Future<Profile> guest() async => _profiles[_guest.id]!;
}
