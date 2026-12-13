import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/repositories/local_theme_repository.dart';
import 'package:hexablock_app/frameworks/platform/prefs_key_value_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The theme repository over the preferences of the device (D-176): each
/// `when…` uses a new repository, as after reopening the app.
final class ThemeRepositoryTestApi {
  /// Starts with empty preferences.
  ThemeRepositoryTestApi() {
    _use(InMemorySharedPreferencesAsync.empty());
  }

  String? _read;
  Object? _error;

  /// The platform fails on every read and write.
  ThemeRepositoryTestApi givenThePlatformFails() {
    _use(_FailingPreferences());
    return this;
  }

  /// [profile] keeps [id] and then [reader] reads its own.
  Future<void> whenTheThemeIsKeptAndRead(
    ProfileId profile,
    String id, {
    ProfileId? reader,
  }) => _run(() async {
    await _repository().keep(profile, id);
    _read = await _repository().themeOf(reader ?? profile);
  });

  /// [profile] keeps [id], goes back to the default theme and reads it.
  Future<void> whenTheThemeIsKeptThenCleared(ProfileId profile, String id) =>
      _run(() async {
        await _repository().keep(profile, id);
        await _repository().keep(profile, null);
        _read = await _repository().themeOf(profile);
      });

  /// The theme read is [id].
  void thenTheThemeReadIs(String? id) {
    expect(_error, isNull, reason: 'the repository threw $_error');
    expect(_read, id);
  }

  /// The repository threw a [PersistenceException] (D-39).
  void thenAPersistenceErrorIsThrown() {
    expect(_error, isA<PersistenceException>());
  }

  LocalThemeRepository _repository() =>
      LocalThemeRepository(PrefsKeyValueStore(SharedPreferencesAsync()));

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

base class _FailingPreferences extends InMemorySharedPreferencesAsync {
  _FailingPreferences() : super.empty();

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw Exception('write failed');
}
