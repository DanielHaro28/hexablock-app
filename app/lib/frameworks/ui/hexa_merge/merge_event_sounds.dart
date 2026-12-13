import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Merge: two tiles merging (D-199), and each power
/// (RN-POD-42, T-35).
final class MergeEventSounds implements EventSounds<MergeEventVisual> {
  /// The sounds of Hexa Merge.
  const MergeEventSounds();

  @override
  SoundId? soundOf(GameEventViewModel<MergeEventVisual> event) =>
      switch (event) {
        VariantEventViewModel(:final visual) => switch (visual) {
          MergeTilesMergedVisual() ||
          MergeCellHammeredVisual() ||
          MergeTilesSweptVisual() => AppSounds.pop,
          MergeTilesSwappedVisual() => AppSounds.place,
          MergeTilesSlidVisual() ||
          MergeTileSpawnedVisual() ||
          MergeStonePlacedVisual() ||
          MergeTileFellAsleepVisual() ||
          MergeTileWokeUpVisual() ||
          MergeFlowerPlacedVisual() ||
          MergeFlowerUsedVisual() => null,
        },
        _ => null,
      };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.pop, AppSounds.place];
}
