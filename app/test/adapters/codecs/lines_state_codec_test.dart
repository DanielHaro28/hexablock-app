import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/codecs/lines_state_codec.dart';

import '../../support/cell_json_mother.dart';
import '../../support/saved_json.dart';

/// `LinesStateCodec` writes and reads a saved game of Hexa Lines
/// (ARQ-04 §8, D-37).
void main() {
  const codec = LinesStateCodec<HexCoord>(CellJsonMother.hex);

  group('RN-COM-42', () {
    test('should_read_the_same_state_when_it_was_written', () {
      // Arrange: a used slot, a score, a streak and a generator that moved.
      final state = LinesStateMother.exampleHl2(
        tray: [LinesPieceMother.triangle(), null, LinesPieceMother.lineOf3()],
        streak: 2,
      ).copyWith(score: 40, random: Xorshift32(7).next().$2);

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      expect(read, state);
    });

    test('should_draw_the_same_next_piece_when_it_was_written', () {
      // Arrange
      final state = LinesStateMother.state(random: Xorshift32(1234));
      final source = LinesPieceMother.source();

      // Act
      final read = codec.decode(asSaved(codec.encode(state)));

      // Assert
      expect(source.next(read.random), source.next(state.random));
    });

    for (final (name, change) in <(String, Map<String, Object?>)>[
      ('the board is missing', {'board': null}),
      (
        'a cell is not [q, r]',
        {
          'tray': [
            null,
            null,
            {
              'shape': [
                [1],
              ],
            },
          ],
        },
      ),
      ('the generator is out of range', {'random': 0}),
      ('the score is not a number', {'score': 'ten'}),
    ]) {
      test('should_refuse_to_read_when_$name'.replaceAll(' ', '_'), () {
        // Arrange
        final json = {...codec.encode(LinesStateMother.state()), ...change};

        // Act
        Object read() => codec.decode(asSaved(json));

        // Assert
        expect(read, throwsFormatException);
      });
    }
  });
}
