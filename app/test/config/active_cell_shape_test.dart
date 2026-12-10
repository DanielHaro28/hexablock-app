import 'package:flutter_test/flutter_test.dart';

import '../support/active_cell_shape_test_api.dart';

void main() {
  group('RN-TOP-30', () {
    test('should_play_with_hexagons_when_the_player_never_chose', () async {
      // Arrange
      final shape = ActiveCellShapeTestApi();

      // Act
      await shape.whenTheShapeIsRead();

      // Assert
      shape.thenTheShapeIs('hex');
    });

    test('should_play_with_the_chosen_shape_when_there_is_one', () async {
      // Arrange
      final shape = ActiveCellShapeTestApi().givenThePlayerChose('square');

      // Act
      await shape.whenTheShapeIsRead();

      // Assert
      shape.thenTheShapeIs('square');
    });

    test('should_play_with_hexagons_when_the_chosen_shape_is_gone', () async {
      // Arrange
      final shape = ActiveCellShapeTestApi().givenThePlayerChose('cube');

      // Act
      await shape.whenTheShapeIsRead();

      // Assert
      shape.thenTheShapeIs('hex');
    });

    test('should_keep_hexagons_when_the_device_cannot_be_read', () async {
      // Arrange
      final shape = ActiveCellShapeTestApi().givenTheStorageFails();

      // Act
      await shape.whenTheShapeIsRead();

      // Assert
      shape.thenTheShapeIs('hex');
    });
  });

  group('RN-TOP-31', () {
    test(
      'should_play_with_the_saved_shape_when_a_game_is_in_progress',
      () async {
        // Arrange
        final shape = ActiveCellShapeTestApi()
            .givenThePlayerChose('hex')
            .givenAGameInProgressOn('square');

        // Act
        await shape.whenTheShapeIsRead();

        // Assert
        shape.thenTheShapeIs('square');
      },
    );
  });
}
