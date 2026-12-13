import '../../adapters/presentation/game/game_presentation_models.dart';
import 'app_sounds.dart';
import 'sound_id.dart';

/// Collection of sound assets declared by a variant or shared sound resolver,
/// so startup can preload all effects without depending on event generics
/// (D-166, T-35).
abstract interface class SoundBundle {
  /// Every sound this bundle can play, to load them beforehand.
  Iterable<SoundId> get sounds;
}

/// Which sound each presentation event of a game plays (Strategy, D-166, T-35).
///
/// Each variant has its own, given by its `VariantModule`; the events of
/// the engine are answered by [CommonEventSounds].
abstract interface class EventSounds<TEventVisual> implements SoundBundle {
  /// The sound of [event], or `null` if it plays none.
  SoundId? soundOf(GameEventViewModel<TEventVisual> event);
}

/// The sounds of the events of the engine: the end of a game, won or lost
/// (D-199). The other events of the engine are silent.
final class CommonEventSounds implements EventSounds<Object?> {
  /// The sounds shared by every variant.
  const CommonEventSounds();

  @override
  SoundId? soundOf(GameEventViewModel<Object?> event) => switch (event) {
    PhaseChangedViewModel(to: VictoryViewModel()) => AppSounds.victory,
    PhaseChangedViewModel(to: GameOverViewModel()) => AppSounds.defeat,
    _ => null,
  };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.victory, AppSounds.defeat];
}
