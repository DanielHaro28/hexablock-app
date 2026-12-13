import 'package:hexa_application/hexa_application.dart';

/// The profiles while the app does not save (RN-COM-114): the guest, as a
/// device that could not be read knows nothing else.
final class MemoryProfileRepository implements IProfileRepository {
  /// Creates the guest, dated with [clock].
  MemoryProfileRepository(IClock clock)
    : _guest = Profile(
        id: ProfileId.guest,
        kind: ProfileKind.guest,
        createdAt: clock.now().toUtc(),
      );

  final Profile _guest;
  late final Map<ProfileId, Profile> _profiles = {_guest.id: _guest};
  ProfileId _active = ProfileId.guest;

  @override
  Future<Profile> active() async => _profiles[_active] ?? _guest;

  @override
  Future<void> activate(Profile profile) async {
    // A profile it already has keeps its kind, its date and its avatar; only
    // its name changes (RNF-35), as on the device.
    final old = _profiles[profile.id];
    _profiles[profile.id] = old == null
        ? profile
        : Profile(
            id: old.id,
            kind: old.kind,
            displayName: profile.displayName,
            avatarId: old.avatarId,
            createdAt: old.createdAt,
          );
    _active = profile.id;
  }

  @override
  Future<void> chooseAvatar(ProfileId profile, String? avatarId) async {
    final old = _profiles[profile];
    if (old == null) return;
    _profiles[profile] = Profile(
      id: old.id,
      kind: old.kind,
      displayName: old.displayName,
      avatarId: avatarId,
      createdAt: old.createdAt,
    );
  }

  @override
  Future<Profile> guest() async => _profiles[ProfileId.guest] ?? _guest;
}
