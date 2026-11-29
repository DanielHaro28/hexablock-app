import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-171', () {
    test('should_end_the_unit_normally_when_work_returns_a_right', () async {
      // Arrange
      final unit = UnitOfWorkTestApi();

      // Act
      await unit.whenTheWorkReturns(const Right<AppFailure, int>(7));

      // Assert
      unit
        ..thenTheResultIs(const Right<AppFailure, int>(7))
        ..thenTheUnitIsKept();
    });

    test(
      'should_fail_the_unit_and_return_the_same_left_when_work_returns_a_left',
      () async {
        // Arrange
        final unit = UnitOfWorkTestApi();

        // Act
        await unit.whenTheWorkReturns(
          const Left<AppFailure, int>(RuleFailure('worse')),
        );

        // Assert
        unit
          ..thenTheResultIs(const Left<AppFailure, int>(RuleFailure('worse')))
          ..thenTheUnitIsUndone();
      },
    );

    test('should_let_the_exception_through_when_work_throws', () async {
      // Arrange
      final unit = UnitOfWorkTestApi();
      const error = PersistenceException();

      // Act
      await unit.whenTheWorkThrows(error);

      // Assert
      unit
        ..thenTheErrorComesThrough(error)
        ..thenTheUnitIsUndone();
    });

    test(
      'should_return_the_left_when_its_runtime_failure_type_is_narrower',
      () async {
        // Arrange: a Left built with its own failure type, as in D-170
        final unit = UnitOfWorkTestApi();

        // Act
        await unit.whenTheWorkReturns(
          const Left<RuleFailure, int>(RuleFailure('worse')),
        );

        // Assert
        unit
          ..thenTheResultIs(const Left<RuleFailure, int>(RuleFailure('worse')))
          ..thenTheUnitIsUndone();
      },
    );
  });
}
