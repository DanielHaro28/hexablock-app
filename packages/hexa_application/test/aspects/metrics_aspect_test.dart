import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `MetricsAspect` measures a use case and warns when it goes over its
/// budget (RNF-31), seen through `AspectChain`. The use case is not logged,
/// so the warning over the budget is the only line of the log.
void main() {
  group('RNF-31', () {
    test('should_record_the_duration_when_the_service_finishes', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 9))
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItIsMeasuredAs(const Duration(milliseconds: 9));
    });

    test('should_log_nothing_when_the_service_is_within_budget', () async {
      // Arrange: exactly the 16 ms of the budget.
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(AspectChain.frameBudget)
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenNothingIsLogged();
    });

    test('should_log_a_warning_when_the_service_goes_over_budget', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 17))
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenTheLogShows(['Login over budget'])
        ..thenTheBudgetWarningIs({'ms': 17, 'budgetMs': 16});
    });

    test('should_measure_without_warning_when_there_is_no_budget', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(seconds: 2))
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseIsMeasured();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenItIsMeasuredAs(const Duration(seconds: 2))
        ..thenNothingIsLogged();
    });

    test('should_return_what_the_service_returned_when_measuring', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseFailsWith(const NetworkFailure())
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseIsMeasured();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItFailsWith(const NetworkFailure());
    });
  });
}
