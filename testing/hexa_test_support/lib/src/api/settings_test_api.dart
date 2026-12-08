import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/in_memory_settings_repository.dart';

/// Reading and changing the settings as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the device keeps and
/// returns this API so the calls chain; `when…` opens the app or changes a
/// setting; `then…` checks the language the app shows and what is saved.
/// This class builds the use cases over an in-memory repository (D-56).
final class SettingsTestApi {
  final _repository = InMemorySettingsRepository();

  Settings? _result;
  AppLanguage? _shown;
  Object? _error;

  /// The device keeps [settings] from an earlier run.
  SettingsTestApi givenTheDeviceKeeps(Settings settings) {
    _repository.saved = settings;
    return this;
  }

  /// The device cannot be read nor written.
  SettingsTestApi givenTheStorageFails() {
    _repository.failing = true;
    return this;
  }

  /// The app opens on a device whose language is [systemLanguageCode]
  /// (`null` if the device names none).
  Future<void> whenTheAppOpens({String? systemLanguageCode}) => _run(() async {
    final settings = await GetSettingsUseCase(_repository).execute(()).right;
    _shown = settings.languageOn(systemLanguageCode);
    return settings;
  });

  /// The player chooses [language].
  Future<void> whenTheLanguageIsChosen(AppLanguage language) => _run(
    () =>
        UpdateSettingsUseCase(_repository)
            .execute(LanguageChange(language))
            .right,
  );

  /// The player turns the sound effects [on] or off.
  Future<void> whenTheSoundEffectsAreTurned({required bool on}) =>
      _change(SoundEffectsChange(on: on));

  /// The player turns the music [on] or off.
  Future<void> whenTheMusicIsTurned({required bool on}) =>
      _change(MusicChange(on: on));

  /// The app shows its texts in [language].
  void thenTheAppIsIn(AppLanguage language) {
    _expectNoError();
    expect(_shown, language);
  }

  /// The use case answered with [settings].
  void thenTheSettingsAre(Settings settings) {
    _expectNoError();
    expect(_result, settings);
  }

  /// The device keeps [settings].
  void thenTheSavedSettingsAre(Settings settings) {
    expect(_repository.saved, settings);
  }

  /// The storage error came out of the use case, for the exception aspect to
  /// turn into a failure (D-161).
  void thenTheStorageErrorComesThrough() {
    expect(_error, isA<PersistenceException>());
  }

  Future<void> _change(SettingsChange change) =>
      _run(() => UpdateSettingsUseCase(_repository).execute(change).right);

  Future<void> _run(Future<Settings> Function() action) async {
    try {
      _result = await action();
    } on Object catch (error) {
      _error = error;
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'the use case threw $_error');
  }
}
