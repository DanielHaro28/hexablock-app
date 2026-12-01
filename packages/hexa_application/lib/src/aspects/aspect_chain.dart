import '../command_service.dart';
import '../ports/clock.dart';
import '../ports/delay.dart';
import '../ports/logger.dart';
import '../ports/metrics.dart';
import '../ports/session_store.dart';
import 'command_describer.dart';
import 'exception_aspect.dart';
import 'logging_aspect.dart';
import 'metrics_aspect.dart';
import 'retry_aspect.dart';
import 'retry_policy.dart';
import 'session_aspect.dart';

/// Wraps a use case with its aspects, always in the same order (D-41,
/// D-161, D-173): the `Decorate` method of chapter 10 of Seemann and van
/// Deursen.
///
/// The composition root calls [wrap] once per use case and chooses which
/// aspects it gets; the order is not a choice. From the outside in:
///
/// session → retries → logging → metrics → exceptions → use case
///
/// - Exceptions are innermost, so every other aspect gets an `Either`.
/// - Metrics are right outside them, so they measure the use case and not
///   the describing and redacting that logging does in development (D-173).
/// - Logging is outside metrics.
/// - Retries are outside logging and metrics, so each attempt is logged and
///   measured alone, and the wait between two attempts is not measured.
/// - The session is outermost: without an account there is nothing to
///   retry or log, so it logs what it rejects itself (D-175).
///
/// Each aspect appears at most once (`Aspect`), so a service that is
/// already wrapped cannot be wrapped again.
final class AspectChain {
  /// A chain that logs in [_logger], measures in [_metrics] with [_clock],
  /// waits between two attempts with [_delay] and, when [verbose]
  /// (development builds), logs the details of each command and result
  /// (SEC-MOB-05).
  ///
  /// The use cases that need an account check it in [_sessions]; a chain
  /// without one cannot wrap them.
  AspectChain(
    this._logger,
    this._metrics,
    this._clock, {
    required this.verbose,
    required this._delay,
    this._sessions,
  });

  /// The time of one frame at 60 fps: the budget of a move and of its
  /// preview (RNF-31).
  static const frameBudget = Duration(milliseconds: 16);

  /// Whether the details of the commands and results are logged.
  final bool verbose;

  final ILogger _logger;
  final IMetrics _metrics;
  final IClock _clock;
  final IDelay _delay;
  final ISessionStore? _sessions;

  /// [service] wrapped with its aspects, as [name] in the log.
  ///
  /// - It always gets `ExceptionAspect`.
  /// - It is [logged] unless told otherwise, with what [describe] says in
  ///   development.
  /// - It is measured if [measured] or if it has a [budget], which also
  ///   warns when a run goes over it.
  /// - It only runs with a valid account session if it [requiresSession]
  ///   (`SyncProgress` and `ImportGuestProgress`, D-40). What the session
  ///   rejects is logged even when the service is not [logged] (D-175).
  /// - It is tried again as its [retry] policy says, if it has one: only
  ///   the use cases that use the network (D-162). `Register` and `Login`
  ///   get `NetworkRetryPolicy.connectionOnly` (D-184) and the others a
  ///   `NetworkRetryPolicy`.
  ///
  /// Throws an [ArgumentError] if [service] already has one of these
  /// aspects, or if it [requiresSession] and the chain has no session
  /// store.
  ICommandService<TCommand, TResult> wrap<TCommand, TResult>(
    ICommandService<TCommand, TResult> service, {
    required String name,
    bool logged = true,
    bool measured = false,
    Duration? budget,
    bool requiresSession = false,
    RetryPolicy? retry,
    CommandDescriber<TCommand, TResult>? describe,
  }) {
    assert(logged || describe == null, 'describe is only used when logged');
    final sessions = _sessions;
    if (requiresSession && sessions == null) {
      throw ArgumentError.value(
        requiresSession,
        'requiresSession',
        'the chain has no session store',
      );
    }
    ICommandService<TCommand, TResult> wrapped = ExceptionAspect(
      service,
      _logger,
      name: name,
    );
    if (measured || budget != null) {
      wrapped = MetricsAspect(
        wrapped,
        _metrics,
        _clock,
        _logger,
        name: name,
        budget: budget,
      );
    }
    if (logged) {
      wrapped = LoggingAspect(
        wrapped,
        _logger,
        _clock,
        name: name,
        describe: describe,
        verbose: verbose,
      );
    }
    if (retry != null) {
      wrapped = RetryAspect(wrapped, retry, _delay, _logger, name: name);
    }
    if (sessions != null && requiresSession) {
      wrapped = SessionAspect(wrapped, sessions, _clock, _logger, name: name);
    }
    return wrapped;
  }
}
