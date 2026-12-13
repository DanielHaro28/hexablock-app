import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/repositories/local_settings_repository.dart';
import 'package:hexablock_app/frameworks/platform/prefs_key_value_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The settings repository over the preferences of the device, as a test
/// sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets what the preferences hold and returns this API so the calls
/// chain; `when…` reads or writes, each time with a new repository, as after
/// reopening the app; `then…` checks what was read. The preferences are the
/// in-memory ones of the plugin.
final class SettingsRepositoryTestApi {
  /// Starts with empty preferences.
  SettingsRepositoryTestApi() {
    _use(InMemorySharedPreferencesAsync.empty());
  }

  Settings? _read;
  Object? _error;

  /// The preferences hold [code] as the language.
  SettingsRepositoryTestApi givenTheStoredLanguageIs(String code) {
    _use(
      InMemorySharedPreferencesAsync.withData({
        LocalSettingsRepository.languageKey: code,
      }),
    );
    return this;
  }

  /// The platform fails on every read and write.
  SettingsRepositoryTestApi givenThePlatformFails() {
    _use(_FailingPreferences());
    return this;
  }

  /// The app reads its settings.
  Future<void> whenTheSettingsAreRead() => _run(() async {
    _read = await _repository().read();
  });

  /// The app saves [settings] and, after reopening, reads them.
  Future<void> whenTheSettingsAreSavedAndReadAgain(Settings settings) =>
      _run(() async {
        await _repository().write(settings);
        _read = await _repository().read();
      });

  /// The app saves [settings].
  Future<void> whenTheSettingsAreSaved(Settings settings) =>
      _run(() => _repository().write(settings));

  /// The settings read are [settings].
  void thenTheSettingsReadAre(Settings settings) {
    expect(_error, isNull, reason: 'the repository threw $_error');
    expect(_read, settings);
  }

  /// The repository threw a [PersistenceException] (D-39).
  void thenAPersistenceErrorIsThrown() {
    expect(_error, isA<PersistenceException>());
  }

  LocalSettingsRepository _repository() =>
      LocalSettingsRepository(PrefsKeyValueStore(SharedPreferencesAsync()));

  void _use(SharedPreferencesAsyncPlatform platform) {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance = platform;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      _error = error;
    }
  }
}

/// Preferences whose platform fails on every call the repository makes.
base class _FailingPreferences extends InMemorySharedPreferencesAsync {
  _FailingPreferences() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw Exception('read failed');

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) =>
      throw Exception('read failed');

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) => throw Exception('write failed');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw Exception('write failed');
}
