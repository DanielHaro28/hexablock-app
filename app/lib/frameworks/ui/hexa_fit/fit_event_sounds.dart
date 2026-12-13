import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Fit: placing a piece or putting a placed one in a new
/// place (D-199); taking one back and turning one are silent.
final class FitEventSounds implements EventSounds {
  /// The sounds of Hexa Fit.
  const FitEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => event is! FitEvent<Coord>
      ? null
      : switch (event) {
          FitPiecePlaced() || FitPieceMoved() => AppSounds.place,
          // Taking a piece back to the tray is correcting: it makes no sound.
          FitPieceRemoved() => null,
          // Turning a piece in the tray is exploring: it makes no sound.
          FitPieceRotated() => null,
          // Each power sounds when it is used (RN-POD-42).
          FitPowerApplied() => AppSounds.pop,
        };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place, AppSounds.pop];
}
