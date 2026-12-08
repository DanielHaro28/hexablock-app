import 'package:hexa_engine/hexa_engine.dart';

import 'app_sounds.dart';
import 'sound_id.dart';

/// Which sound each event of a game plays (Strategy, D-166).
///
/// Each variant has its own, given by its `VariantModule`; the events of
/// the engine are answered by [CommonEventSounds].
abstract interface class EventSounds {
  /// The sound of [event], or `null` if it plays none.
  SoundId? soundOf(GameEvent<Coord> event);

  /// Every sound [soundOf] can answer, to load them beforehand.
  Iterable<SoundId> get sounds;
}

/// The sounds of the events of the engine: the end of a game, won or lost
/// (D-199). The other events of the engine are silent.
final class CommonEventSounds implements EventSounds {
  /// The sounds shared by every variant.
  const CommonEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => switch (event) {
    PhaseChanged(to: VictoryPhase()) => AppSounds.victory,
    PhaseChanged(to: GameOverPhase()) => AppSounds.defeat,
    _ => null,
  };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.victory, AppSounds.defeat];
}
