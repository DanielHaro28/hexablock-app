import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'settings_state.dart';

/// The presenter of the settings (ARQ-03 §4): it shows what
/// [GetSettingsUseCase] returns and changes it with [UpdateSettingsUseCase].
///
/// The whole app listens to it for the language (RN-COM-110): it holds no
/// rules, and the language of the device is resolved by [Settings] when the
/// player never chose one.
final class SettingsCubit extends Cubit<SettingsState> {
  /// A presenter over [getSettings], [updateSettings] and [getCellShape],
  /// already wrapped by their aspects. Without [getCellShape] it knows no
  /// cell shape.
  SettingsCubit({
    required this._getSettings,
    required this._updateSettings,
    this._getCellShape,
  }) : super(const SettingsState());

  final ICommandService<(), Settings> _getSettings;
  final ICommandService<SettingsChange, Settings> _updateSettings;
  final ICommandService<(), CellShapeChoice>? _getCellShape;

  /// The last task asked for that is not done yet, or `null`.
  Future<void>? _queue;

  /// Reads what the player chose before. If the device cannot be read, the
  /// app keeps following the language of the device and shows no failure:
  /// the player did not try to change anything.
  Future<void> load() => _inOrder(() async {
    final result = await _getSettings.execute(());
    if (!isClosed && result is Right<AppFailure, Settings>) {
      emit(_after(result));
    }
  });

  /// The player chooses [language]; every text changes with the new state,
  /// without restarting (RN-COM-110).
  Future<void> chooseLanguage(AppLanguage language) =>
      _inOrder(() => _make(LanguageChange(language)));

  /// The player taps the switch of the sound effects (RN-COM-111).
  Future<void> toggleSoundEffects() => _inOrder(
    () => _make(SoundEffectsChange(on: !state.settings.soundEffectsOn)),
  );

  /// The player taps the switch of the music (RN-COM-111).
  Future<void> toggleMusic() =>
      _inOrder(() => _make(MusicChange(on: !state.settings.musicOn)));

  /// The player shows the symbols on the tiles or hides them (RN-COM-117).
  Future<void> chooseTileSymbols({required bool on}) =>
      _inOrder(() => _make(TileSymbolsChange(on: on)));

  /// Reads the cell shape and whether it can change, which depends on the
  /// games of the active profile, so the settings ask each time they open
  /// (RN-TOP-31).
  Future<void> loadCellShape() => _inOrder(_readCellShape);

  /// The player chooses the cell shape [shape] (RN-TOP-30). It is read
  /// again afterwards, so the screen also shows it locked if it was refused.
  Future<void> chooseCellShape(String shape) => _inOrder(() async {
    await _make(CellShapeChange(shape));
    await _readCellShape();
  });

  /// Runs [task] once the ones asked for before are done: each change reads
  /// and writes all the settings, so two at once would lose one, and a late
  /// [load] would show what was there before a change. What a switch asks
  /// for is decided when its turn comes, so two quick taps undo each other.
  /// A task that throws gives its error to its caller and does not stop the
  /// ones after it.
  Future<void> _inOrder(Future<void> Function() task) {
    final before = _queue;
    final done = before == null ? task() : before.then((_) => task());
    late final Future<void> settled;
    settled = done.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_queue, settled)) _queue = null;
    });
    _queue = settled;
    return done;
  }

  /// Makes [change]. If it cannot be kept, the settings stay as they were
  /// and the state carries the failure and the change that failed.
  Future<void> _make(SettingsChange change) async {
    final result = await _updateSettings.execute(change);
    if (!isClosed) emit(_after(result, change));
  }

  /// If it cannot be read, the screen keeps what it showed.
  Future<void> _readCellShape() async {
    final result = await _getCellShape?.execute(());
    if (isClosed) return;
    if (result case Right(:final value)) {
      emit(
        SettingsState(
          settings: state.settings,
          cellShape: value,
          failure: state.failure,
          failedChange: state.failedChange,
        ),
      );
    }
  }

  SettingsState _after(
    Either<AppFailure, Settings> result, [
    SettingsChange? change,
  ]) => switch (result) {
    Right(:final value) => SettingsState(
      settings: value,
      cellShape: state.cellShape,
    ),
    Left(:final value) => SettingsState(
      settings: state.settings,
      cellShape: state.cellShape,
      failure: value,
      failedChange: change,
    ),
  };
}
