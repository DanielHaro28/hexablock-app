import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_merge_screen_driver.dart';

/// The modifiers of Hexa Merge on its screen (HM-07): the board draws the
/// stones, the tiles asleep and the flower the use case returns, and the
/// line under the markers says which ones there are.
void main() {
  group('E-HM-9', () {
    testWidgets(
      'should_keep_the_stone_between_the_tiles_when_the_player_swipes_east',
      (tester) async {
        // Arrange: 2 . S . 2 on the row r = 0
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm9());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert: the stone splits the row, so the 2 do not merge
        screen
          ..thenTheStonesShownAre({const HexCoord(0, 0)})
          ..thenTheCellShows(const HexCoord(-1, 0), 2)
          ..thenTheCellShows(const HexCoord(2, 0), 2)
          ..thenTheScoreReads('0');
      },
    );
  });

  group('E-HM-10', () {
    testWidgets(
      'should_score_16_and_take_the_flower_away_when_the_merge_lands_on_it',
      (tester) async {
        // Arrange: 4 4 on the east end of r = 0, the flower under the last
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm10());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert
        screen
          ..thenTheCellShows(const HexCoord(2, 0), 8)
          ..thenTheScoreReads('16')
          ..thenTheFlowerShownIs(null);
      },
    );

    testWidgets('should_show_the_flower_when_the_game_opens_with_it', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm10());

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenTheFlowerShownIs(const HexCoord(2, 0));
    });
  });

  group('RN-HM-102', () {
    testWidgets('should_mark_the_tile_asleep_when_the_game_has_one', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester).givenTheGame(
        MergeStateMother.state(
          tiles: {const HexCoord(0, 0): 4, const HexCoord(1, 0): 2},
          asleep: {const HexCoord(0, 0): 2},
        ),
      );

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenTheTilesShownAsleepAre({const HexCoord(0, 0)});
    });
  });

  group('RN-MOD-04', () {
    testWidgets('should_list_the_modifiers_on_the_board_when_there_are_some', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheLanguage('en')
          .givenTheGame(
            MergeStateMother.state(
              tiles: {const HexCoord(0, 0): 4},
              stones: {const HexCoord(-2, 0), const HexCoord(2, 0)},
              asleep: {const HexCoord(0, 0): 3},
              flower: const HexCoord(1, 0),
            ),
          );

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenTheModifiersLineReads('2 stones, 1 tile asleep, Flower ×2');
    });

    testWidgets(
      'should_say_the_modifiers_in_spanish_when_the_phone_is_in_spanish',
      (tester) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester)
            .givenTheLanguage('es')
            .givenTheGame(
              MergeStateMother.state(
                tiles: {const HexCoord(0, 0): 4},
                stones: {const HexCoord(2, 0)},
              ),
            );

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen.thenTheModifiersLineReads('1 piedra');
      },
    );

    testWidgets('should_not_show_the_line_when_the_board_has_no_modifier', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenThereIsNoModifiersLine()
        ..thenTheStonesShownAre(const {})
        ..thenTheFlowerShownIs(null);
    });
  });

  group('RN-HM-100', () {
    testWidgets(
      'should_not_show_the_line_when_the_configuration_has_no_modifiers',
      (tester) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester)
            .givenAConfigurationWithoutModifiers()
            .givenTheGame(MergeStateMother.exampleHm1());

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen.thenThereIsNoModifiersLine();
      },
    );
  });
}
