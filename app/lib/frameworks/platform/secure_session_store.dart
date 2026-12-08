import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hexa_application/hexa_application.dart';

/// The account [Session], kept in the secure storage of the device: the
/// Keystore on Android and the Keychain on iOS (ARQ-03 §4, SEC-MOB-01).
///
/// The token is never written to the preferences nor to Drift. The stored
/// value is a small JSON with the token and when it expires, which the
/// gateway that logged in computed (D-174).
///
/// [read] never throws (D-174): a stored value that does not decode can
/// never be read again, so it is cleared; a failure of the platform, such
/// as a locked keychain, may pass, so the value stays for the next read.
/// [write] and [clear] throw a [PersistenceException] when the platform
/// fails (D-39).
final class SecureSessionStore implements ISessionStore {
  /// Keeps the session in [_storage].
  SecureSessionStore(this._storage);

  /// The key of the session in the secure storage.
  static const sessionKey = 'account.session';

  final FlutterSecureStorage _storage;

  @override
  Future<Session?> read() async {
    final String? stored;
    try {
      stored = await _storage.read(key: sessionKey);
    } on Exception {
      return null;
    }
    if (stored == null) return null;
    final session = _decode(stored);
    if (session == null) await _clearIfItCan();
    return session;
  }

  @override
  Future<void> write(Session session) => _guard(
    () => _storage.write(
      key: sessionKey,
      value: jsonEncode({
        'accessToken': session.accessToken,
        'expiresAt': session.expiresAt.toUtc().toIso8601String(),
      }),
    ),
  );

  @override
  Future<void> clear() => _guard(() => _storage.delete(key: sessionKey));

  /// The session in [stored], or `null` if it is not one: an empty token
  /// would send `Authorization: Bearer ` with nothing after it.
  static Session? _decode(String stored) {
    try {
      if (jsonDecode(stored)
          case {
            'accessToken': final String accessToken,
            'expiresAt': final String expiresAt,
          }
          when accessToken.trim().isNotEmpty) {
        return Session(
          accessToken: accessToken,
          expiresAt: DateTime.parse(expiresAt).toUtc(),
        );
      }
    } on FormatException {
      // Not JSON, or not a date: it is not a session.
    }
    return null;
  }

  /// Clears a value that is not a session; if the platform fails now, the
  /// next [read] tries again.
  Future<void> _clearIfItCan() async {
    try {
      await _storage.delete(key: sessionKey);
    } on Exception {
      // Still no session: the next read finds the same value.
    }
  }

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Exception {
      throw const PersistenceException();
    }
  }
}
