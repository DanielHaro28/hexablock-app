import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Merge: two tiles merging (D-199). Sliding and the
/// new tile are silent.
final class MergeEventSounds implements EventSounds {
  /// The sounds of Hexa Merge.
  const MergeEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => event is! MergeEvent<Coord>
      ? null
      : switch (event) {
          TilesMerged() => AppSounds.pop,
          TilesSlid() || TileSpawned() => null,
        };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.pop];
}
