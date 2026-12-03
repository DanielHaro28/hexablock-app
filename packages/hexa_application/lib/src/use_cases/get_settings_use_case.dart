import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/settings_repository.dart';
import '../settings.dart';

/// Reads what the player chose in the settings, so the app opens in their
/// language (RF-03, RN-COM-110).
final class GetSettingsUseCase implements ICommandService<(), Settings> {
  /// Reads the settings from [_settings].
  GetSettingsUseCase(this._settings);

  final ISettingsRepository _settings;

  @override
  Future<Either<AppFailure, Settings>> execute(() command) async =>
      Right(await _settings.read());
}
