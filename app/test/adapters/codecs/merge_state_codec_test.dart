import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/codecs/merge_state_codec.dart';

import '../../support/cell_json_mother.dart';
import '../../support/saved_json.dart';

/// `MergeStateCodec` writes and reads a saved game of Hexa Merge
/// (ARQ-04 §8, D-37).
void main() {
  const codec = MergeStateCodec<HexCoord>(CellJsonMother.hex);

  group('RN-COM-42', () {
    test('should_read_the_same_state_when_it_was_written', () {
      // Arrange
      final state = MergeStateMother.alreadyWon().copyWith(
        score: 20480,
        targetAlreadyReached: true,
        random: Xorshift32(99),
      );

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      expect(read, state);
    });

    test('should_spawn_the_same_next_tile_when_it_was_written', () {
      // Arrange
      final state = MergeStateMother.exampleHm1();
      final source = RandomTileSource(percentOfFours: 50);

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      expect(spawnTile(source, read), spawnTile(source, state));
    });

    test('should_refuse_to_read_when_a_tile_is_not_a_power_of_two', () {
      // Arrange
      final json = asSaved(codec.encode(MergeStateMother.row([2, 2, 4, 4, 2])));
      final board = json['board']! as Map<String, Object?>;
      board['contents'] = [
        [
          [0, 0],
          3,
        ],
      ];

      // Act
      Object read() => codec.decode(json);

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
