import '../settings.dart';

/// Where the choices of the player are kept on the device (ARQ-03 §4,
/// ADR-001: preferences, never tokens).
///
/// The adapters throw a `PersistenceException` if the device cannot be read
/// or written (D-39).
abstract interface class ISettingsRepository {
  /// What the player chose; nothing chosen yet reads as `const Settings()`.
  Future<Settings> read();

  /// Keeps [settings] for the next time the app opens.
  Future<void> write(Settings settings);
}
