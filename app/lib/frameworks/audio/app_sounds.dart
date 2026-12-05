import 'sound_id.dart';

/// The audio files of `assets/audio/` (D-199). Their origin and license are
/// in `assets/audio/LICENSES.md`.
abstract final class AppSounds {
  /// The music of the whole app, played in a loop.
  static const music = SoundId('assets/audio/music.ogg');

  /// A control of the interface was tapped.
  static const click = SoundId('assets/audio/click.ogg');

  /// A piece or a stack was placed on the board.
  static const place = SoundId('assets/audio/place.ogg');

  /// Something was cleared or merged.
  static const pop = SoundId('assets/audio/pop.wav');

  /// The player won.
  static const victory = SoundId('assets/audio/victory.ogg');

  /// The game is over without a win.
  static const defeat = SoundId('assets/audio/defeat.ogg');
}
