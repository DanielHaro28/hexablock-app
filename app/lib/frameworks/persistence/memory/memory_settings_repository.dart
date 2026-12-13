import 'package:hexa_application/hexa_application.dart';

/// The settings while the app does not save (RN-COM-114): they start as
/// what the device said, and a change lasts until the app closes.
final class MemorySettingsRepository implements ISettingsRepository {
  /// Starts with [_kept].
  MemorySettingsRepository(this._kept);

  Settings _kept;

  @override
  Future<Settings> read() async => _kept;

  @override
  Future<void> write(Settings settings) async => _kept = settings;
}
