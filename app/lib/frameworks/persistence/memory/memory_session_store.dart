import 'package:hexa_application/hexa_application.dart';

/// The session while the app does not save (RN-COM-114): the secure storage
/// of the device is neither read nor written.
final class MemorySessionStore implements ISessionStore {
  Session? _session;

  @override
  Future<Session?> read() async => _session;

  @override
  Future<void> write(Session session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}
