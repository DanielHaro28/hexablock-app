import 'package:hexa_application/hexa_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The choices of the player, kept in the preferences of the device
/// (ARQ-03 §4, ADR-001).
///
/// Only a language code is written here: never tokens or personal data
/// (SEC-MOB-01). A value the app does not know reads as "never chosen", so
/// the app follows the device again instead of failing. Errors of the
/// platform become a [PersistenceException] (D-39).
final class PrefsSettingsRepository implements ISettingsRepository {
  /// Reads and writes the settings in [_preferences].
  PrefsSettingsRepository(this._preferences);

  /// The key of the language in the preferences.
  static const languageKey = 'settings.language';

  final SharedPreferencesAsync _preferences;

  @override
  Future<Settings> read() => _guard(() async {
    final code = await _preferences.getString(languageKey);
    return Settings(language: AppLanguage.fromCode(code));
  });

  @override
  Future<void> write(Settings settings) => _guard(() async {
    final language = settings.language;
    if (language == null) {
      await _preferences.remove(languageKey);
    } else {
      await _preferences.setString(languageKey, language.name);
    }
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception {
      throw const PersistenceException();
    }
  }
}
