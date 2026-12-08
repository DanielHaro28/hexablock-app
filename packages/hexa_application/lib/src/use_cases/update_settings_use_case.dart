import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/settings_repository.dart';
import '../settings.dart';

/// Makes one change in the settings and keeps it for the next time the app
/// opens (RF-03, RF-04, RN-COM-110, 111). It returns the settings as they
/// are now.
///
/// It knows the language and the audio so far: the shape of the cells comes
/// with its own story (NAV-08).
final class UpdateSettingsUseCase
    implements ICommandService<SettingsChange, Settings> {
  /// Changes the settings kept in [_settings].
  UpdateSettingsUseCase(this._settings);

  final ISettingsRepository _settings;

  @override
  Future<Either<AppFailure, Settings>> execute(SettingsChange command) async {
    final updated = command.applyTo(await _settings.read());
    await _settings.write(updated);
    return Right(updated);
  }
}
