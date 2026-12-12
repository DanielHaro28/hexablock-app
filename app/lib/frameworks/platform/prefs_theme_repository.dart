import 'package:hexa_application/hexa_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The theme of each profile, kept in the preferences of the device
/// (RN-TND-20, ADR-001). Only the `id` of an item of the shop is written.
/// Errors of the platform become a [PersistenceException] (D-39).
final class PrefsThemeRepository implements IThemeRepository {
  /// Reads and writes the themes in [_preferences].
  PrefsThemeRepository(this._preferences);

  /// The key of the theme of [profile] in the preferences.
  static String keyOf(ProfileId profile) => 'settings.theme.${profile.value}';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> themeOf(ProfileId profile) =>
      _guard(() => _preferences.getString(keyOf(profile)));

  @override
  Future<void> keep(ProfileId profile, String? itemId) => _guard(
    () => itemId == null
        ? _preferences.remove(keyOf(profile))
        : _preferences.setString(keyOf(profile), itemId),
  );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception {
      throw const PersistenceException();
    }
  }
}
