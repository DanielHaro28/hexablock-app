import '../either.dart';
import '../errors.dart';
import '../ports/delay.dart';
import '../ports/logger.dart';
import 'aspect.dart';
import 'retry_policy.dart';

/// Tries a use case that uses the network again when it fails, as its
/// [RetryPolicy] says (Decorator, D-162, ARQ-03 §5.1).
///
/// After each attempt that ends in a [Left], it asks the policy how long to
/// wait; it waits through [IDelay] and runs the use case again, or returns
/// the [Left] when the policy says to stop. A [Right] goes out at once.
///
/// It sits inside the session, since without an account there is nothing to
/// retry, and outside logging and metrics, so each attempt is logged and
/// measured alone (D-173). Being outside `ExceptionAspect`, it only gets an
/// [Either] and needs no `try`. Each retry is logged as `<name> retrying`, a
/// debug line with the number of the attempt that failed and the wait.
///
/// Only the use cases that use the network have it: `SyncProgress`,
/// `DownloadLevels`, `GetLeaderboard`, `Register` and `Login`.
final class RetryAspect<TCommand, TResult> extends Aspect<TCommand, TResult> {
  /// Retries [inner] as [_policy] says, waiting through [_delay] and logging
  /// each retry as [name] in [_logger].
  RetryAspect(
    super.inner,
    this._policy,
    this._delay,
    this._logger, {
    required this.name,
  });

  /// The name of the use case, as `LoggingAspect` logs it.
  final String name;

  final RetryPolicy _policy;
  final IDelay _delay;
  final ILogger _logger;

  @override
  Type get kind => RetryAspect;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    for (var attempt = 1; ; attempt++) {
      final result = await inner.execute(command);
      if (result case Left(:final value)) {
        if (_policy.waitAfter(attempt, value) case final wait?) {
          _logger.log(
            LogEntry.debug('$name retrying', {
              'attempt': attempt,
              'waitMs': wait.inMilliseconds,
            }),
          );
          await _delay.wait(wait);
          continue;
        }
      }
      return result;
    }
  }
}
