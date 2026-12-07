import '../profile.dart';

/// Where the local player profiles are kept on the device (ARQ-03 §4,
/// RN-COM-81, 88, 89).
abstract interface class IProfileRepository {
  /// The currently active profile on the device (never `null`; defaults to
  /// the guest profile).
  Future<Profile> active();

  /// Stores [profile] and sets it as the active profile. A profile already
  /// on the device keeps its kind and the date it was created here: only
  /// its display name changes.
  Future<void> activate(Profile profile);

  /// The local guest profile, which always exists (D-05).
  Future<Profile> guest();
}
