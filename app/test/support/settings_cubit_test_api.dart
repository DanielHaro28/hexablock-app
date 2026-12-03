import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';

/// The settings presenter as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1).
///
/// `given…` sets what the device keeps and returns this API so the calls
/// chain; `when…` loads or chooses; `then…` reads the last state the screen
/// shows. This class builds the cubit with its use cases, wrapped by the
/// exception aspect, over an in-memory repository (D-56).
final class SettingsCubitTestApi {
  final _repository = InMemorySettingsRepository();
  SettingsCubit? _built;

  SettingsCubit get _cubit {
    final built = _built;
    if (built != null) return built;
    final logger = FakeLogger();
    final cubit = _built = SettingsCubit(
      getSettings: ExceptionAspect(
        GetSettingsUseCase(_repository),
        logger,
        name: 'GetSettings',
      ),
      updateSettings: ExceptionAspect(
        UpdateSettingsUseCase(_repository),
        logger,
        name: 'UpdateSettings',
      ),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  /// The device keeps [settings] from an earlier run.
  SettingsCubitTestApi givenTheDeviceKeeps(Settings settings) {
    _repository.saved = settings;
    return this;
  }

  /// The device cannot be read nor written.
  SettingsCubitTestApi givenTheStorageFails() {
    _repository.failing = true;
    return this;
  }

  /// A change already failed, and the device works again.
  Future<SettingsCubitTestApi> givenAFailedChange() async {
    _repository.failing = true;
    await _cubit.chooseLanguage(AppLanguage.es);
    _repository.failing = false;
    return this;
  }

  /// The app loads the settings.
  Future<void> whenTheSettingsAreLoaded() => _cubit.load();

  /// The player chooses [language].
  Future<void> whenTheLanguageIsChosen(AppLanguage language) =>
      _cubit.chooseLanguage(language);

  /// The player turns the sound effects [on] or off.
  Future<void> whenTheSoundEffectsAreTurned({required bool on}) =>
      _cubit.turnSoundEffects(on: on);

  /// The player turns the music [on] or off.
  Future<void> whenTheMusicIsTurned({required bool on}) =>
      _cubit.turnMusic(on: on);

  /// The player turns both sounds off without waiting in between.
  Future<void> whenBothSoundsAreTurnedOffAtOnce() => Future.wait([
    _cubit.turnSoundEffects(on: false),
    _cubit.turnMusic(on: false),
  ]);

  /// The screen shows [settings].
  void thenTheScreenShows(Settings settings) {
    expect(_cubit.state.settings, settings);
  }

  /// The screen reports no failure.
  void thenNoFailureIsShown() {
    expect(_cubit.state.failure, isNull);
  }

  /// The screen reports that the device failed.
  void thenAStorageFailureIsShown() {
    expect(_cubit.state.failure, const PersistenceFailure());
  }
}
