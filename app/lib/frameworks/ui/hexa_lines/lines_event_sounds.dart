import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Lines: placing a piece and clearing lines (D-199).
final class LinesEventSounds implements EventSounds {
  /// The sounds of Hexa Lines.
  const LinesEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => event is! LinesEvent<Coord>
      ? null
      : switch (event) {
          PiecePlaced() => AppSounds.place,
          LinesCleared() => AppSounds.pop,
          TrayRefilled() ||
          LinesPowerApplied() ||
          LinesModifierChanged() => null,
        };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place, AppSounds.pop];
}
