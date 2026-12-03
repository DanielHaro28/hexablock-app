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
  /// A presenter over [getSettings] and [updateSettings], already wrapped
  /// by their aspects.
  SettingsCubit({required this._getSettings, required this._updateSettings})
    : super(const SettingsState());

  final ICommandService<(), Settings> _getSettings;
  final ICommandService<SettingsChange, Settings> _updateSettings;

  /// Reads what the player chose before. If the device cannot be read, the
  /// app keeps following the language of the device and shows no failure:
  /// the player did not try to change anything.
  Future<void> load() async {
    final result = await _getSettings.execute(());
    if (!isClosed && result is Right<AppFailure, Settings>) {
      emit(_after(result));
    }
  }

  /// The player chooses [language]; every text changes with the new state,
  /// without restarting (RN-COM-110). If it cannot be kept, the language
  /// stays as it was and the state carries the failure.
  Future<void> chooseLanguage(AppLanguage language) async {
    final result = await _updateSettings.execute(LanguageChange(language));
    if (!isClosed) emit(_after(result));
  }

  SettingsState _after(Either<AppFailure, Settings> result) => switch (result) {
    Right(:final value) => SettingsState(settings: value),
    Left(:final value) => SettingsState(
      settings: state.settings,
      failure: value,
    ),
  };
}
