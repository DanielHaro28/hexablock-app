import 'dart:async';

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
  bool _unwrapped = false;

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
      updateSettings: _unwrapped
          ? UpdateSettingsUseCase(
              _repository,
              FakeSavedGameRepository<Object>(),
              FakeProfileRepository(),
            )
          : ExceptionAspect(
              UpdateSettingsUseCase(
                _repository,
                FakeSavedGameRepository<Object>(),
                FakeProfileRepository(),
              ),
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

  /// A change already threw out of the presenter, with no aspect to turn it
  /// into a failure, and the device works again.
  Future<SettingsCubitTestApi> givenAChangeThatThrew() async {
    _unwrapped = true;
    _repository.failing = true;
    await expectLater(
      _cubit.chooseLanguage(AppLanguage.es),
      throwsA(isA<PersistenceException>()),
    );
    _repository.failing = false;
    return this;
  }

  /// The player turns the music off while the settings are still loading.
  Future<void> whenTheMusicIsToggledWhileLoading() async {
    final gate = Completer<void>();
    _repository.readGate = gate;
    final load = _cubit.load();
    final change = _cubit.toggleMusic();
    await Future<void>.delayed(Duration.zero);
    gate.complete();
    await Future.wait([load, change]);
  }

  /// The app loads the settings.
  Future<void> whenTheSettingsAreLoaded() => _cubit.load();

  /// The player chooses [language].
  Future<void> whenTheLanguageIsChosen(AppLanguage language) =>
      _cubit.chooseLanguage(language);

  /// The player taps the switch of the sound effects.
  Future<void> whenTheSoundEffectsAreToggled() => _cubit.toggleSoundEffects();

  /// The player taps the switch of the music.
  Future<void> whenTheMusicIsToggled() => _cubit.toggleMusic();

  /// The player taps both switches without waiting in between.
  Future<void> whenBothSoundsAreToggledAtOnce() =>
      Future.wait([_cubit.toggleSoundEffects(), _cubit.toggleMusic()]);

  /// The player taps the switch of the music twice without waiting.
  Future<void> whenTheMusicIsToggledTwiceAtOnce() =>
      Future.wait([_cubit.toggleMusic(), _cubit.toggleMusic()]);

  /// The player shows the symbols on the tiles ([on]) or hides them.
  Future<void> whenTheTileSymbolsAreChosen({required bool on}) =>
      _cubit.chooseTileSymbols(on: on);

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
