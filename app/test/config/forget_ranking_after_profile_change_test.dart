import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../support/forget_ranking_after_profile_change_test_api.dart';

/// `ForgetRankingAfterProfileChange`: once the active profile changed, the
/// ranking kept for offline use no longer shows the position of the
/// previous account (H-04, RN-COM-106, RN-COM-107, D-246).
void main() {
  group('RN-COM-106', () {
    test(
      'should_not_show_the_previous_account_offline_when_the_profile_changed',
      () async {
        // Arrange
        final change = await ForgetRankingAfterProfileChangeTestApi()
            .givenTheAccountSawTheRanking(LeaderboardMother.ana);

        // Act
        await change.whenTheProfileChanges();

        // Assert
        await change.thenTheRankingShowsNoKeptPage();
        change.thenTheChangeAnswered(Right(ProfileMother.guest()));
      },
    );
  });

  group('D-246', () {
    test(
      'should_not_show_the_previous_account_offline_when_the_change_failed',
      () async {
        // Arrange
        const failure = PersistenceFailure();
        final change =
            (await ForgetRankingAfterProfileChangeTestApi()
                    .givenTheAccountSawTheRanking(LeaderboardMother.ana))
                .givenTheChangeFails(failure);

        // Act
        await change.whenTheProfileChanges();

        // Assert
        await change.thenTheRankingShowsNoKeptPage();
        change.thenTheChangeAnswered(const Left(failure));
      },
    );

    test('should_not_show_the_previous_account_offline_when_its_ranking_came_after_the_change', () async {
      // Arrange
      final change = ForgetRankingAfterProfileChangeTestApi()
          .givenTheAccountAskedForTheRanking(LeaderboardMother.ana);

      // Act
      await change.whenTheProfileChanges();

      // Assert
      await change.thenTheRankingShowsNoKeptPage();
    });
  });
}
