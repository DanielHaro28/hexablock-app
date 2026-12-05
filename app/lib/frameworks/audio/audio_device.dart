import 'sound_id.dart';

/// What the `AudioFacade` needs from the device to make sound. The app uses
/// `AudioplayersDevice`; the tests, a fake.
abstract interface class AudioDevice {
  /// Gets [sound] ready, so its first play is not late.
  Future<void> loadEffect(SoundId sound);

  /// Plays [sound] once, over whatever is already playing.
  Future<void> playEffect(SoundId sound);

  /// Starts [music] from the beginning, in a loop.
  Future<void> startMusic(SoundId music);

  /// Stops the music where it is.
  Future<void> pauseMusic();

  /// Goes on with the paused music.
  Future<void> resumeMusic();

  /// Frees the players.
  Future<void> dispose();
}
