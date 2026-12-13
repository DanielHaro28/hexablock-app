import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Sort: placing a stack, each transfer of the cascade
/// and each goal met (D-199).
final class SortEventSounds implements EventSounds {
  /// The sounds of Hexa Sort.
  const SortEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => event is! SortEvent<Coord>
      ? null
      : switch (event) {
          StackPlaced() => AppSounds.place,
          StackTransferred() ||
          GoalCompleted() ||
          StackRemoved() => AppSounds.pop,
          StacksSwapped() || StackDiscarded() => AppSounds.place,
          StackOffered() || SortCountdownChanged() => null,
        };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place, AppSounds.pop];
}
