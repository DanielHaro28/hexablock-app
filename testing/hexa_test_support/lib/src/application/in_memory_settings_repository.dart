import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

/// A settings repository in memory for tests (D-56).
///
/// Starts with nothing chosen, or with [saved]. While [failing], every read
/// and write throws a [PersistenceException], as the real adapter does when
/// the device cannot be read or written (D-39).
final class InMemorySettingsRepository implements ISettingsRepository {
  /// A repository that already holds [saved].
  InMemorySettingsRepository({this.saved = const Settings()});

  /// The settings kept right now.
  Settings saved;

  /// Whether the storage fails.
  bool failing = false;

  /// While set, the next read answers what was kept when it was asked, but
  /// only once the gate completes: a slow device.
  Completer<void>? readGate;

  @override
  Future<Settings> read() async {
    _failIfAsked();
    final kept = saved;
    final gate = readGate;
    readGate = null;
    if (gate != null) await gate.future;
    return kept;
  }

  @override
  Future<void> write(Settings settings) async {
    _failIfAsked();
    saved = settings;
  }

  void _failIfAsked() {
    if (failing) throw const PersistenceException();
  }
}
