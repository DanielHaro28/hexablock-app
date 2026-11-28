/// The account session kept on the device: the JWT and when it expires
/// (ARQ-03 §4, D-174).
///
/// The gateway that logs in sets [expiresAt] from the `expiresIn` of the
/// response, so this layer never reads the token itself: whether a session
/// is still valid is a date comparison on the device, without network. The
/// server still has the last word: a token it rejects is a 401, which
/// becomes `SessionFailure(expired: true)` (SEC-MOB-04).
final class Session {
  /// A session with [accessToken] that is valid until [expiresAt].
  const Session({required this.accessToken, required this.expiresAt});

  /// The JWT sent to the API. Never logged: [toString] leaves it out.
  final String accessToken;

  /// When the token stops being valid, in UTC.
  final DateTime expiresAt;

  /// Whether the session is still valid at [now]: a token is already
  /// expired at the instant of [expiresAt].
  bool isValidAt(DateTime now) => now.isBefore(expiresAt);

  @override
  bool operator ==(Object other) =>
      other is Session &&
      other.accessToken == accessToken &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode => Object.hash(accessToken, expiresAt);

  @override
  String toString() => 'Session(expiresAt: ${expiresAt.toIso8601String()})';
}
