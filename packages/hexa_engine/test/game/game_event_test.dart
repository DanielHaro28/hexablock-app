import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const playing = PlayingPhase();
  const resolving = ResolvingPhase();

  group('D-103', () {
    test('should_be_equal_when_two_state_restored_events_are_built', () {
      // Arrange: a tear-off builds it at run time, not as the constant.
      const make = StateRestored<FakeCoord>.new;
      final built = make();

      // Act
      final same = built == const StateRestored<FakeCoord>();

      // Assert
      expect(same, isTrue);
      expect(identical(built, const StateRestored<FakeCoord>()), isFalse);
      expect(built.hashCode, const StateRestored<FakeCoord>().hashCode);
      expect(built, isNot(const ScoreChanged<FakeCoord>(0, 0)));
    });
  });

  group('D-94', () {
    // Each event is built at run time, so it is not the same constant.
    final equalPairs =
        <String, (GameEvent<FakeCoord> Function(), GameEvent<FakeCoord>)>{
          'phase_changed': (
            () => PhaseChanged<FakeCoord>(playing, [resolving].single),
            const PhaseChanged<FakeCoord>(playing, resolving),
          ),
          'score_changed': (
            () => ScoreChanged<FakeCoord>(0, [10].single),
            const ScoreChanged<FakeCoord>(0, 10),
          ),
          'move_rejected': (
            () => MoveRejected<FakeCoord>([const InvalidMove()].single),
            const MoveRejected<FakeCoord>(InvalidMove()),
          ),
        };
    for (final MapEntry(key: name, value: (build, constant))
        in equalPairs.entries) {
      test(
        'should_have_equal_hash_codes_when_two_${name}_events_are_equal',
        () {
          // Arrange
          final built = build();

          // Act
          final equal = built == constant;
          final sameHash = built.hashCode == constant.hashCode;

          // Assert
          expect(equal, isTrue);
          expect(sameHash, isTrue);
        },
      );
    }

    test('should_differ_when_an_event_field_differs', () {
      // Arrange
      const event = ScoreChanged<FakeCoord>(0, 10);

      // Act
      final others = [
        const ScoreChanged<FakeCoord>(0, 20),
        const ScoreChanged<FakeCoord>(5, 10),
        const PhaseChanged<FakeCoord>(playing, resolving),
      ];

      // Assert
      expect(others.where((other) => other == event), isEmpty);
    });
  });

  group('D-95', () {
    test('should_name_the_engine_reason_when_printed', () async {
      // Arrange
      final engine = GameEngineTestApi().givenThePlayerPaused();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenTheReasonReads('NotAcceptingMoves()');
    });
  });
}
