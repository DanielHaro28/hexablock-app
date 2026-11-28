import '../either.dart';
import '../errors.dart';
import '../ports/clock.dart';
import '../ports/logger.dart';
import '../ports/session_store.dart';
import 'aspect.dart';

/// Lets a use case run only with a valid account session (protection
/// Proxy, D-40, ARQ-03 §5.1).
///
/// Before each run it reads the session from [ISessionStore] and checks its
/// expiry date against [IClock], on the device and without network. With no
/// session it returns `SessionFailure(expired: false)`; with one that
/// expired, `SessionFailure(expired: true)` (D-174). Either way the use case
/// does not run, and the stored session is left as it is: this aspect only
/// reads, and needs no `try`: the store never throws (D-174). The server
/// still checks the token: a 401 becomes
/// `SessionFailure(expired: true)` in `ExceptionAspect`.
///
/// It is the outermost aspect, since without an account there is nothing to
/// retry (D-41, D-173). Being outside `LoggingAspect`, it logs what it
/// rejects itself, as `<name> skipped` with the fields of a failure and
/// never the token (D-175).
///
/// Only `SyncProgress` and `ImportGuestProgress` have it. Playing, saving
/// the progress or saving the game never do (RN-COM-81, 82, 85).
final class SessionAspect<TCommand, TResult> extends Aspect<TCommand, TResult> {
  /// Runs [inner] only when [_sessions] holds a session that is valid on
  /// [_clock], logging what it rejects as [name] in [_logger].
  SessionAspect(
    super.inner,
    this._sessions,
    this._clock,
    this._logger, {
    required this.name,
  });

  /// The name of the use case, as `LoggingAspect` logs it.
  final String name;

  final ISessionStore _sessions;
  final IClock _clock;
  final ILogger _logger;

  @override
  Type get kind => SessionAspect;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final session = await _sessions.read();
    if (session != null && session.isValidAt(_clock.now())) {
      return inner.execute(command);
    }
    final expired = session != null;
    _logger.log(
      LogEntry.warning('$name skipped', {
        'failure': 'session',
        'expired': expired,
      }),
    );
    return Left(SessionFailure(expired: expired));
  }
}
