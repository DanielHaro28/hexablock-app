import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// A service that counts its runs and returns its command.
final class _SpyService implements ICommandService<int, int> {
  int runs = 0;

  @override
  Future<Either<AppFailure, int>> execute(int command) async {
    runs++;
    return Right(command);
  }
}

void main() {
  const token = 'a-secret-jwt';

  /// A session that expires [after] the start of [clock].
  Session sessionOn(FakeClock clock, Duration after) =>
      Session(accessToken: token, expiresAt: clock.now().add(after));

  SessionAspect<int, int> aspectOf(
    ICommandService<int, int> inner,
    ISessionStore sessions,
    FakeClock clock, {
    FakeLogger? logger,
  }) => SessionAspect(
    inner,
    sessions,
    clock,
    logger ?? FakeLogger(),
    name: 'SyncProgress',
  );

  group('D-40', () {
    test('should_run_the_use_case_when_the_session_is_valid', () async {
      // Arrange
      final clock = FakeClock();
      final service = _SpyService();
      final sessions = InMemorySessionStore(
        sessionOn(clock, const Duration(hours: 1)),
      );
      final aspect = aspectOf(service, sessions, clock);

      // Act
      final result = await aspect.execute(7);

      // Assert
      expect(result, const Right<AppFailure, int>(7));
      expect(service.runs, 1);
    });

    test('should_not_run_the_use_case_when_there_is_no_session', () async {
      // Arrange
      final clock = FakeClock();
      final service = _SpyService();
      final aspect = aspectOf(service, InMemorySessionStore(), clock);

      // Act
      await aspect.execute(7);

      // Assert
      expect(service.runs, 0);
    });

    test('should_not_run_the_use_case_when_the_session_expired', () async {
      // Arrange
      final clock = FakeClock();
      final service = _SpyService();
      final sessions = InMemorySessionStore(
        sessionOn(clock, const Duration(hours: 1)),
      );
      final aspect = aspectOf(service, sessions, clock);
      clock.advance(const Duration(hours: 1));

      // Act
      await aspect.execute(7);

      // Assert
      expect(service.runs, 0);
    });

    test('should_see_a_session_written_after_wrapping_when_it_runs', () async {
      // Arrange
      final clock = FakeClock();
      final service = _SpyService();
      final sessions = InMemorySessionStore();
      final aspect = aspectOf(service, sessions, clock);
      await sessions.write(sessionOn(clock, const Duration(hours: 1)));

      // Act
      final result = await aspect.execute(7);

      // Assert
      expect(result, const Right<AppFailure, int>(7));
    });
  });

  group('D-174', () {
    test(
      'should_return_a_session_failure_not_expired_when_there_is_no_session',
      () async {
        // Arrange
        final clock = FakeClock();
        final aspect = aspectOf(_SpyService(), InMemorySessionStore(), clock);

        // Act
        final result = await aspect.execute(7);

        // Assert
        expect(
          result,
          const Left<AppFailure, int>(SessionFailure(expired: false)),
        );
      },
    );

    test(
      'should_return_a_session_failure_expired_when_the_session_expired',
      () async {
        // Arrange
        final clock = FakeClock();
        final sessions = InMemorySessionStore(
          sessionOn(clock, const Duration(hours: 1)),
        );
        final aspect = aspectOf(_SpyService(), sessions, clock);
        clock.advance(const Duration(hours: 2));

        // Act
        final result = await aspect.execute(7);

        // Assert
        expect(
          result,
          const Left<AppFailure, int>(SessionFailure(expired: true)),
        );
      },
    );

    test('should_keep_an_expired_session_when_it_rejects_it', () async {
      // Arrange
      final clock = FakeClock();
      final expired = sessionOn(clock, const Duration(hours: 1));
      final sessions = InMemorySessionStore(expired);
      final aspect = aspectOf(_SpyService(), sessions, clock);
      clock.advance(const Duration(hours: 2));

      // Act
      await aspect.execute(7);

      // Assert
      expect(sessions.session, expired);
    });
  });

  group('D-175', () {
    for (final expired in [false, true]) {
      test(
        'should_log_a_skipped_warning_when_the_session_is_${expired ? 'expired' : 'missing'}',
        () async {
          // Arrange
          final clock = FakeClock();
          final logger = FakeLogger();
          final sessions = InMemorySessionStore(
            expired ? sessionOn(clock, Duration.zero) : null,
          );
          final aspect = aspectOf(
            _SpyService(),
            sessions,
            clock,
            logger: logger,
          );

          // Act
          await aspect.execute(7);

          // Assert
          final entry = logger.entries.single;
          expect(entry.message, 'SyncProgress skipped');
          expect(entry.level, LogLevel.warning);
          expect(entry.data, {'failure': 'session', 'expired': expired});
        },
      );
    }

    test('should_log_nothing_when_the_session_is_valid', () async {
      // Arrange
      final clock = FakeClock();
      final logger = FakeLogger();
      final sessions = InMemorySessionStore(
        sessionOn(clock, const Duration(hours: 1)),
      );
      final aspect = aspectOf(_SpyService(), sessions, clock, logger: logger);

      // Act
      await aspect.execute(7);

      // Assert
      expect(logger.entries, isEmpty);
    });
  });

  group('SEC-WEB-06', () {
    test('should_not_log_the_token_when_it_rejects_the_session', () async {
      // Arrange
      final clock = FakeClock();
      final logger = FakeLogger();
      final sessions = InMemorySessionStore(sessionOn(clock, Duration.zero));
      final aspect = aspectOf(_SpyService(), sessions, clock, logger: logger);

      // Act
      await aspect.execute(7);

      // Assert
      final entry = logger.entries.single;
      expect('${entry.message} ${entry.data}', isNot(contains(token)));
    });
  });
}
