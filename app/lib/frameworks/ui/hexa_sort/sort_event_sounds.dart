import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Sort: placing a stack, each transfer of the cascade
/// and each goal met (D-199, T-35).
final class SortEventSounds implements EventSounds<SortEventVisual> {
  /// The sounds of Hexa Sort.
  const SortEventSounds();

  @override
  SoundId? soundOf(GameEventViewModel<SortEventVisual> event) =>
      switch (event) {
        VariantEventViewModel(:final visual) => switch (visual) {
          SortStackPlacedVisual() ||
          SortStacksSwappedVisual() ||
          SortStackDiscardedVisual() => AppSounds.place,
          SortStackTransferredVisual() ||
          SortGoalCompletedVisual() ||
          SortStackRemovedVisual() => AppSounds.pop,
          SortStackOfferedVisual() || SortCountdownChangedVisual() => null,
        },
        _ => null,
      };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place, AppSounds.pop];
}
