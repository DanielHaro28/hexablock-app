import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/in_memory_settings_repository.dart';
import '../application/in_memory_theme_repository.dart';

/// Reading the data of the device when the app opens, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1): `given…` says what the device keeps or
/// cannot read, `whenTheAppReadsTheDevice` runs the use case over in-memory
/// repositories (D-56) and `then…` checks what it found.
final class DeviceDataTestApi {
  final _settings = InMemorySettingsRepository();
  final _progress = FakeProgressRepository();
  final _profiles = FakeProfileRepository();
  final _savedGames = FakeSavedGameRepository<Object>();
  final _themes = InMemoryThemeRepository();

  Settings? _read;
  Object? _error;

  /// The device keeps [settings] from an earlier run.
  DeviceDataTestApi givenTheDeviceKeeps(Settings settings) {
    _settings.saved = settings;
    return this;
  }

  /// The settings of the device cannot be read.
  DeviceDataTestApi givenTheSettingsCannotBeRead() {
    _settings.failing = true;
    return this;
  }

  /// The progress of the device cannot be read.
  DeviceDataTestApi givenTheProgressCannotBeRead() {
    _progress.failLoads();
    return this;
  }

  /// The theme of the device cannot be read.
  DeviceDataTestApi givenTheThemeCannotBeRead() {
    _themes.failing = true;
    return this;
  }

  /// The app reads what it needs before the home screen.
  Future<void> whenTheAppReadsTheDevice() async {
    final useCase = ReadDeviceDataUseCase(
      _settings,
      _profiles,
      _progress,
      _savedGames,
      _themes,
    );
    try {
      switch (await useCase.execute(())) {
        case Right(:final value):
          _read = value;
        case Left(:final value):
          _error = value;
      }
    } on AppException catch (error) {
      _error = error;
    }
  }

  /// The read ended well with [settings].
  void thenItReads(Settings settings) {
    expect(_error, isNull);
    expect(_read, settings);
  }

  /// The read failed with the error of the storage (D-39).
  void thenTheReadFails() {
    expect(_read, isNull);
    expect(_error, isA<PersistenceException>());
  }
}
