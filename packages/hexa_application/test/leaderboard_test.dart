import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `LeaderboardQuery` is a value object: it is built directly (§5.1).
void main() {
  group('RF-74', () {
    for (final (name, limit, offset) in [
      ('the_limit_is_0', 0, 0),
      ('the_limit_is_over_100', 101, 0),
      ('the_offset_is_negative', 20, -1),
      ('the_offset_is_over_100000', 20, 100001),
    ]) {
      test('should_refuse_the_query_when_$name', () {
        // Arrange
        LeaderboardQuery build() => LeaderboardQuery(
          LeaderboardMother.game,
          limit: limit,
          offset: offset,
        );

        // Act + Assert
        expect(build, throwsRangeError);
      });
    }
  });
}
