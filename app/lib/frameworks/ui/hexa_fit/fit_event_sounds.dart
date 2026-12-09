import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../audio/app_sounds.dart';
import '../../audio/event_sounds.dart';
import '../../audio/sound_id.dart';

/// What sounds in Hexa Fit: placing a piece (D-199); turning one is silent.
final class FitEventSounds implements EventSounds {
  /// The sounds of Hexa Fit.
  const FitEventSounds();

  @override
  SoundId? soundOf(GameEvent<Coord> event) => event is! FitEvent<Coord>
      ? null
      : switch (event) {
          FitPiecePlaced() => AppSounds.place,
          // Turning a piece in the tray is exploring: it makes no sound.
          FitPieceRotated() => null,
        };

  @override
  Iterable<SoundId> get sounds => const [AppSounds.place];
}
