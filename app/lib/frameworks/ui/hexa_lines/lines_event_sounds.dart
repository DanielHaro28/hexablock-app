import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Lines: placing a piece and clearing lines (D-199, T-35).
final class LinesEventSounds implements EventSounds<LinesEventVisual> {
  /// The sounds of Hexa Lines.
  const LinesEventSounds();

  @override
  SoundId? soundOf(GameEventViewModel<LinesEventVisual> event) =>
      switch (event) {
        VariantEventViewModel(:final visual) => switch (visual) {
          LinesPiecePlacedVisual() => AppSounds.place,
          LinesLinesClearedVisual() => AppSounds.pop,
          LinesTrayRefilledVisual() ||
          LinesPowerAppliedVisual() ||
          LinesModifierChangedVisual() => null,
        },
        _ => null,
      };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place, AppSounds.pop];
}
