import '../errors.dart';

/// When `RetryAspect` tries a use case again, and how long it waits first
/// (Strategy, D-162, ARQ-03 §5.1).
///
/// The composition root gives each use case that uses the network its
/// policy through `AspectChain.wrap`; a new way of retrying is a new class,
/// and the aspect does not change.
abstract interface class RetryPolicy {
  /// How long to wait before trying again, after attempt number [attempt]
  /// (the first run is 1) ended with [failure]; or `null` to stop and give
  /// [failure] to the screen.
  ///
  /// A policy must return `null` after some attempt: `RetryAspect` retries
  /// for as long as it gets a wait.
  Duration? waitAfter(int attempt, AppFailure failure);
}

/// Retries a [NetworkFailure], and nothing else, with the waits of ARQ-03
/// §5.1 (D-162, D-182 to D-184).
///
/// - It retries [waits]`.length` times, waiting each of [waits] in turn: by
///   default 2 retries, after 0.5 s and after 1 s.
/// - On a 429 it waits what the server asked, and at least the usual wait
///   (D-182). If the server asked for more than [maxRetryAfter], 5 s by
///   default, it does not retry: the screen says there were too many
///   attempts instead of keeping the player waiting (D-183).
/// - A request that timed out may have reached the server, so it is only
///   retried if [retriesTimeouts]. `Register` and `Login` use
///   [connectionOnly] (D-184).
final class NetworkRetryPolicy implements RetryPolicy {
  /// A policy that waits [waits] between the attempts and at most
  /// [maxRetryAfter] for a 429, retrying a timeout if [retriesTimeouts].
  const NetworkRetryPolicy({
    this.waits = const [Duration(milliseconds: 500), Duration(seconds: 1)],
    this.maxRetryAfter = const Duration(seconds: 5),
    this.retriesTimeouts = true,
  });

  /// The policy of `Register` and `Login`: it never retries a timeout
  /// (D-184). A sign-up that timed out may have created the account, and a
  /// sign-in that timed out still counts towards the server's limit of
  /// about 5 a minute (SEC-API-04).
  static const connectionOnly = NetworkRetryPolicy(retriesTimeouts: false);

  /// The wait before each retry, in order; there is one retry per wait.
  final List<Duration> waits;

  /// The longest wait a 429 may ask for and still be retried (D-183).
  final Duration maxRetryAfter;

  /// Whether a request that timed out is retried (D-184).
  final bool retriesTimeouts;

  @override
  Duration? waitAfter(int attempt, AppFailure failure) {
    if (attempt > waits.length) return null;
    final wait = waits[attempt - 1];
    return switch (failure) {
      NetworkFailure(retryAfter: final asked?) =>
        asked > maxRetryAfter ? null : (asked > wait ? asked : wait),
      NetworkFailure(timeout: true) when !retriesTimeouts => null,
      NetworkFailure() => wait,
      _ => null,
    };
  }
}
