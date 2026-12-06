import 'package:flutter_test/flutter_test.dart';

import '../support/leaderboard_wiring_test_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NAV-07', () {
    test(
      'should_show_the_last_page_with_a_notice_when_the_device_goes_offline',
      () async {
        // Arrange
        final ranking = LeaderboardWiringTestApi()
            .givenThePlayerSawTheRanking()
            .givenTheDeviceGoesOffline();

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenThePlayerSeesTheLastPageWithANotice();
      },
    );

    test(
      'should_tell_there_is_no_connection_when_no_page_was_downloaded',
      () async {
        // Arrange
        final ranking = LeaderboardWiringTestApi().givenTheDeviceGoesOffline();

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenThePlayerIsToldThereIsNoConnection();
      },
    );
  });
}
