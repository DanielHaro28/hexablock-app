import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Fit: placing a piece or putting a placed one in a new
/// place (D-199, T-35); taking one back and turning one are silent.
final class FitEventSounds implements EventSounds<FitEventVisual> {
  /// The sounds of Hexa Fit.
  const FitEventSounds();

  @override
  SoundId? soundOf(GameEventViewModel<FitEventVisual> event) => switch (event) {
    VariantEventViewModel(:final visual) => switch (visual) {
      FitPiecePlacedVisual() || FitPieceMovedVisual() => AppSounds.place,
      FitPieceRemovedVisual() || FitPieceRotatedVisual() => null,
      FitPowerAppliedVisual() => AppSounds.pop,
    },
    _ => null,
  };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place, AppSounds.pop];
}
