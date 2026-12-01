import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// The same slide rules on another cell shape (RNF-04, D-25): the rules
/// only use the lines and directions the topology gives, so they need no
/// change to play on squares.
void main() {
  group('RNF-04', () {
    test('should_fuse_the_pair_behind_the_front_tile_when_the_row_of_squares_slides_east', () {
      // Arrange: the top row is 2 2 4 .
      final game = HexaMergeTestApi.onSquares().givenTheGame(
        MergeStateMother.onSquares(
          tiles: {
            const FakeCoord(0, 0): 2,
            const FakeCoord(1, 0): 2,
            const FakeCoord(2, 0): 4,
          },
        ),
      );

      // Act
      game.whenThePlayerSlides(FakeTopology.east);

      // Assert
      game.thenTheTilesAre({
        const FakeCoord(3, 0): 4,
        const FakeCoord(2, 0): 4,
      });
    });

    test(
      'should_list_the_four_directions_when_one_square_is_in_the_middle',
      () {
        // Arrange
        final game = HexaMergeTestApi.onSquares().givenTheGame(
          MergeStateMother.onSquares(tiles: {const FakeCoord(1, 1): 2}),
        );

        // Act
        game.whenTheValidMovesAreListed();

        // Assert
        game.thenTheValidSlidesAre(const [
          FakeTopology.north,
          FakeTopology.east,
          FakeTopology.south,
          FakeTopology.west,
        ]);
      },
    );
  });
}
