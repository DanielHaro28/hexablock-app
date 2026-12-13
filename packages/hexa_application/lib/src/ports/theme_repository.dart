import '../game_keys.dart';

/// Where the theme each profile chose is kept on the device (RN-TND-20,
/// ARQ-03 §4). It is a preference of the profile, so it never changes the
/// one of another.
///
/// The adapters throw a `PersistenceException` if the device cannot be read
/// or written (D-39).
abstract interface class IThemeRepository {
  /// The `id` of the theme [profile] chose, or `null` for the default one.
  Future<String?> themeOf(ProfileId profile);

  /// Keeps [itemId] as the theme of [profile]; `null` goes back to the
  /// default one.
  Future<void> keep(ProfileId profile, String? itemId);
}
