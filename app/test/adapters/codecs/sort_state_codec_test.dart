import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/codecs/sort_state_codec.dart';

import '../../support/cell_json_mother.dart';
import '../../support/saved_json.dart';

/// `SortStateCodec` writes and reads a saved game of Hexa Sort, with the
/// level it plays (ARQ-04 §8, D-37, D-165, RN-COM-115).
void main() {
  const codec = SortStateCodec<HexCoord>(CellJsonMother.hex);
  final level = SortLevelMother.level(
    goals: 3,
    initialStacks: {const HexCoord(0, 0): ColorStackMother.of('RRG')},
  );

  group('RN-COM-115', () {
    test('should_read_the_same_state_when_it_was_written', () {
      // Arrange: the board already differs from the one of the level.
      final state = SortStateMother.state(
        level: level,
        stacks: {const HexCoord(1, 0): ColorStackMother.of('BBBR')},
        tray: ColorStackMother.of('GGR'),
        random: Xorshift32(55),
        goalsMet: 1,
        score: 30,
        moves: 4,
        lastPlaced: const HexCoord(1, 0),
      );

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      expect(read, state);
    });

    test('should_read_no_last_placed_cell_when_nothing_was_placed', () {
      // Arrange
      final state = SortStateMother.state(level: level);

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      expect(read.lastPlaced, isNull);
    });

    test('should_offer_the_same_next_stack_when_it_was_written', () {
      // Arrange
      final state = SortStateMother.state(level: level);

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      final source = RandomStackSource(level.palette, level.generation);
      expect(source.next(read.random), source.next(state.random));
    });

    test('should_refuse_to_read_when_the_level_is_not_playable', () {
      // Arrange
      final json = asSaved(codec.encode(SortStateMother.state(level: level)));
      (json['level']! as Map<String, Object?>)['goals'] = 0;

      // Act
      Object read() => codec.decode(json);

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
