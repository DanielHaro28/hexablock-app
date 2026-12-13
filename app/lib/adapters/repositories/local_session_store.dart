import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';

import 'stores/secure_key_value_store.dart';

/// Account [Session] persisted over [SecureKeyValueStore] (ARQ-03 §4,
/// SEC-MOB-01).
///
/// [read] never throws (D-174): a corrupt stored value is cleared, whereas
/// a transient platform failure leaves it untouched for the next read.
final class LocalSessionStore implements ISessionStore {
  /// Creates a session store backed by [_storage].
  const LocalSessionStore(this._storage);

  /// Key of the session in secure storage.
  static const sessionKey = 'account.session';

  final SecureKeyValueStore _storage;

  @override
  Future<Session?> read() async {
    final String? stored;
    try {
      stored = await _storage.read(sessionKey);
    } on PersistenceException {
      return null;
    }
    if (stored == null) return null;
    final session = _decode(stored);
    if (session == null) await _clearIfItCan();
    return session;
  }

  @override
  Future<void> write(Session session) => _storage.write(
    sessionKey,
    jsonEncode({
      'accessToken': session.accessToken,
      'expiresAt': session.expiresAt.toUtc().toIso8601String(),
    }),
  );

  @override
  Future<void> clear() => _storage.delete(sessionKey);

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
      // Not JSON or not a valid ISO-8601 date.
    }
    return null;
  }

  Future<void> _clearIfItCan() async {
    try {
      await _storage.delete(sessionKey);
    } on PersistenceException {
      // Next read will observe and attempt to clear the same corrupt value.
    }
  }
}
