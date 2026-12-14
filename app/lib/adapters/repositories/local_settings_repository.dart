import 'package:hexa_application/hexa_application.dart';

import 'stores/key_value_store.dart';

/// Player settings persisted over [KeyValueStore] (ARQ-03 §4, RN-COM-110,
/// RN-COM-111, RN-COM-117).
///
/// Never stores credentials or personal data (SEC-MOB-01).
final class LocalSettingsRepository implements ISettingsRepository {
  /// Creates a settings repository backed by [_store].
  const LocalSettingsRepository(this._store);

  /// Key for the chosen language code.
  static const languageKey = 'settings.language';

  /// Key for the chosen cell shape topology.
  static const cellShapeKey = 'settings.cellShape';

  /// Key for the sound effects toggle.
  static const soundEffectsKey = 'settings.soundEffects';

  /// Key for the music toggle.
  static const musicKey = 'settings.music';

  /// Key for the tile symbols toggle.
  static const tileSymbolsKey = 'settings.tileSymbols';

  final KeyValueStore _store;

  @override
  Future<Settings> read() async {
    final code = await _store.getString(languageKey);
    return Settings(
      language: AppLanguage.fromCode(code),
      cellShape: await _store.getString(cellShapeKey),
      soundEffectsOn: await _store.getBool(soundEffectsKey) ?? true,
      musicOn: await _store.getBool(musicKey) ?? true,
      tileSymbolsOn: await _store.getBool(tileSymbolsKey) ?? true,
    );
  }

  @override
  Future<void> write(Settings settings) async {
    await _writeOptionalString(languageKey, settings.language?.name);
    await _writeOptionalString(cellShapeKey, settings.cellShape);
    await _store.setBool(soundEffectsKey, settings.soundEffectsOn);
    await _store.setBool(musicKey, settings.musicOn);
    await _store.setBool(tileSymbolsKey, settings.tileSymbolsOn);
  }

  Future<void> _writeOptionalString(String key, String? value) =>
      value == null ? _store.remove(key) : _store.setString(key, value);
}
