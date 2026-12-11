import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Merge: two tiles merging (D-199). Sliding, the new
/// tile and the modifiers (RN-HM-100 to 103) are silent.
final class MergeEventSounds implements EventSounds {
  /// The sounds of Hexa Merge.
  const MergeEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => event is! MergeEvent<Coord>
      ? null
      : switch (event) {
          TilesMerged() => AppSounds.pop,
          TilesSlid() ||
          TileSpawned() ||
          StonePlaced() ||
          TileFellAsleep() ||
          TileWokeUp() ||
          FlowerPlaced() ||
          FlowerUsed() => null,
        };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.pop];
}
