import 'package:hexa_application/hexa_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The choices of the player, kept in the preferences of the device
/// (ARQ-03 §4, ADR-001).
///
/// Only a language code, a topology id and the two audio switches are
/// written here: never tokens or personal data (SEC-MOB-01). A language the app does not know
/// reads as "never chosen", so the app follows the device again instead of
/// failing, and a sound never turned off reads as on (RN-COM-111). Errors
/// of the platform become a [PersistenceException] (D-39).
final class PrefsSettingsRepository implements ISettingsRepository {
  /// Reads and writes the settings in [_preferences].
  PrefsSettingsRepository(this._preferences);

  /// The key of the language in the preferences.
  static const languageKey = 'settings.language';

  /// The key of the cell shape in the preferences.
  static const cellShapeKey = 'settings.cellShape';

  /// The key of the sound effects switch in the preferences.
  static const soundEffectsKey = 'settings.soundEffects';

  /// The key of the music switch in the preferences.
  static const musicKey = 'settings.music';

  final SharedPreferencesAsync _preferences;

  @override
  Future<Settings> read() => _guard(() async {
    final code = await _preferences.getString(languageKey);
    return Settings(
      language: AppLanguage.fromCode(code),
      cellShape: await _preferences.getString(cellShapeKey),
      soundEffectsOn: await _preferences.getBool(soundEffectsKey) ?? true,
      musicOn: await _preferences.getBool(musicKey) ?? true,
    );
  });

  @override
  Future<void> write(Settings settings) => _guard(() async {
    final language = settings.language;
    if (language == null) {
      await _preferences.remove(languageKey);
    } else {
      await _preferences.setString(languageKey, language.name);
    }
    final cellShape = settings.cellShape;
    if (cellShape == null) {
      await _preferences.remove(cellShapeKey);
    } else {
      await _preferences.setString(cellShapeKey, cellShape);
    }
    await _preferences.setBool(soundEffectsKey, settings.soundEffectsOn);
    await _preferences.setBool(musicKey, settings.musicOn);
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception {
      throw const PersistenceException();
    }
  }
}
