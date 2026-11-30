import 'package:flutter_test/flutter_test.dart';

import '../../support/platform_test_api.dart';

/// `LogMetrics` writes each measured run to the log as a debug line, so it
/// shows in development and not in release (D-163).
void main() {
  group('D-163', () {
    test('should_log_the_duration_as_debug_when_a_run_is_recorded', () async {
      // Arrange
      final platform = PlatformTestApi();

      // Act
      await platform.whenARunIsMeasured(
        'ApplyMove',
        const Duration(milliseconds: 7),
      );

      // Assert
      platform.thenTheRunIsLoggedAsADebugLine('ApplyMove took', {'ms': 7});
    });
  });
}
