import 'package:flutter_test/flutter_test.dart';

import '../../support/platform_test_api.dart';

/// `SystemClock` is the clock of the device: a monotonic time that never
/// goes back (RN-COM-52) and the date in UTC (D-46, ARQ-04 §2).
void main() {
  group('RN-COM-52', () {
    test('should_never_go_back_when_read_twice', () async {
      // Arrange
      final platform = PlatformTestApi();

      // Act
      await platform.whenTheClockIsReadTwice();

      // Assert
      platform.thenTheSecondReadingIsNotEarlier();
    });
  });

  group('D-46', () {
    test('should_give_the_date_in_utc_when_asked_for_now', () async {
      // Arrange
      final platform = PlatformTestApi();

      // Act
      await platform.whenTheDateIsRead();

      // Assert
      platform.thenTheDateIsInUtc();
    });
  });
}
