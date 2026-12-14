import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/in_memory_settings_repository.dart';
import '../mothers/profile_mother.dart';

/// Reading and changing the settings as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the device keeps and
/// returns this API so the calls chain; `when…` opens the app or changes a
/// setting; `then…` checks the language the app shows and what is saved.
/// This class builds the use cases over in-memory repositories (D-56).
final class SettingsTestApi {
  final _repository = InMemorySettingsRepository();

  final _savedGames = FakeSavedGameRepository<Object>();
  final _profiles = FakeProfileRepository();
  ProfileId _profile = ProfileId.guest;

  Settings? _result;
  CellShapeChoice? _cellShape;
  AppFailure? _failure;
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

  /// The active profile left a game unfinished on [shape].
  SettingsTestApi givenAGameInProgressOn(String shape) =>
      _givenAGameOf(_profile, shape);

  /// The guest left a game unfinished on [shape].
  SettingsTestApi givenTheGuestHasAGameOn(String shape) =>
      _givenAGameOf(ProfileId.guest, shape);

  /// An account signed in, so it is the active profile.
  SettingsTestApi givenAnAccountSignedIn() {
    final account = ProfileMother.account();
    _profiles.keep(account);
    _profile = account.id;
    return this;
  }

  /// The app asks which cell shape to play with.
  Future<void> whenTheCellShapeIsRead() async {
    _cellShape = await GetCellShapeUseCase(
      _repository,
      _savedGames,
      _profiles,
    ).execute(()).right;
  }

  /// The player chooses the cell shape [shape].
  Future<void> whenTheCellShapeIsChosen(String shape) async {
    switch (await _update().execute(CellShapeChange(shape))) {
      case Right(:final value):
        _result = value;
      case Left(:final value):
        _failure = value;
    }
  }

  /// The app plays with [shape] (`null` while none was chosen), and the
  /// player can change it unless [locked].
  void thenTheCellShapeIs(String? shape, {required bool locked}) {
    expect(_cellShape, CellShapeChoice(shape, locked: locked));
  }

  /// The change was refused because a game is in progress (RN-TOP-31).
  void thenTheCellShapeCannotChange() {
    expect(_failure, const RuleFailure(UpdateSettingsUseCase.cellShapeLocked));
  }

  /// The app opens on a device whose language is [systemLanguageCode]
  /// (`null` if the device names none).
  Future<void> whenTheAppOpens({String? systemLanguageCode}) => _run(() async {
    final settings = await GetSettingsUseCase(_repository).execute(()).right;
    _shown = settings.languageOn(systemLanguageCode);
    return settings;
  });

  /// The player chooses [language].
  Future<void> whenTheLanguageIsChosen(AppLanguage language) =>
      _run(() => _update().execute(LanguageChange(language)).right);

  /// The player turns the sound effects [on] or off.
  Future<void> whenTheSoundEffectsAreTurned({required bool on}) =>
      _change(SoundEffectsChange(on: on));

  /// The player turns the music [on] or off.
  Future<void> whenTheMusicIsTurned({required bool on}) =>
      _change(MusicChange(on: on));

  /// The player shows the symbols on the tiles ([on]) or hides them.
  Future<void> whenTheTileSymbolsAreTurned({required bool on}) =>
      _change(TileSymbolsChange(on: on));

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
      _run(() => _update().execute(change).right);

  UpdateSettingsUseCase _update() =>
      UpdateSettingsUseCase(_repository, _savedGames, _profiles);

  SettingsTestApi _givenAGameOf(ProfileId profile, String shape) {
    _savedGames.scheduleSave(
      SavedGameKey(profile, GameKey('fake-game', shape)),
      const SavedGame(Object()),
    );
    return this;
  }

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
