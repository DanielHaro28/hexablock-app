import 'package:flutter_test/flutter_test.dart';

import '../../support/platform_test_api.dart';

/// `SystemDelay` is the wait of the device between two attempts of a use
/// case that uses the network (D-162): one timer of the time it is asked.
void main() {
  group('D-162', () {
    test('should_start_a_timer_of_the_wait_when_the_device_waits', () async {
      // Arrange
      final platform = PlatformTestApi();

      // Act
      await platform.whenTheDeviceWaits(const Duration(seconds: 1));

      // Assert
      platform.thenTheDeviceStartedATimerOf(const Duration(seconds: 1));
    });
  });
}
