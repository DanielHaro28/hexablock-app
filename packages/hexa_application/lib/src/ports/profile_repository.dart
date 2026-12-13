import '../game_keys.dart';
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

  /// Keeps [avatarId] as the avatar of [profile] (RN-TND-21); `null` takes
  /// it off. [activate] never changes it.
  Future<void> chooseAvatar(ProfileId profile, String? avatarId);

  /// The local guest profile, which always exists (D-05).
  Future<Profile> guest();
}

/// Where the active profile keeps its saved games (D-243).
extension ActiveSavedGameKey on IProfileRepository {
  /// The key of the saved game of the active profile in [game]: a guest
  /// never continues the game of an account, nor an account the game of
  /// the guest (H-01, RN-COM-88, RN-COM-89, D-243).
  Future<SavedGameKey> savedGameKey(GameKey game) async =>
      SavedGameKey((await active()).id, game);
}
