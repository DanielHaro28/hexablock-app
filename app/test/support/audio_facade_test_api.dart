import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/frameworks/audio/audio_facade.dart';
import 'package:hexablock_app/frameworks/audio/sound_id.dart';

import 'fake_audio_device.dart';

/// The audio of the app as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1),
/// over a fake device.
final class AudioFacadeTestApi {
  final _device = FakeAudioDevice();
  final _logger = FakeLogger();
  late final _audio = AudioFacade(_device, _logger);

  /// The device cannot play [sound].
  AudioFacadeTestApi givenABrokenSound(SoundId sound) {
    _device.broken.add(sound);
    return this;
  }

  /// The next `startMusic` call fails (simulating browser autoplay block).
  AudioFacadeTestApi givenStartMusicFailsOnce() {
    _device.failNextStartMusic = true;
    return this;
  }

  /// The player has the effects and the music on or off.
  Future<void> whenThePlayerChooses({bool effects = true, bool music = true}) =>
      _audio.apply(soundEffectsOn: effects, musicOn: music);

  /// The app goes to the background.
  Future<void> whenTheAppIsHidden() =>
      _audio.setForeground(inForeground: false);

  /// The app comes back to the front.
  Future<void> whenTheAppComesBack() =>
      _audio.setForeground(inForeground: true);

  /// A user interaction tries to unlock blocked audio.
  Future<void> whenUnlockingAudio() => _audio.unlock();

  /// [sound] happens.
  Future<void> whenPlaying(SoundId sound) async {
    _audio.play(sound);
    await pumpEventQueue();
  }

  /// The app loads [sounds].
  Future<void> whenPreloading(List<SoundId> sounds) => _audio.preload(sounds);

  /// The effects heard were exactly [sounds].
  void thenTheEffectsHeardAre(List<SoundId> sounds) =>
      expect(_device.effects, sounds);

  /// The music was asked exactly [calls].
  void thenTheMusicDid(List<String> calls) => expect(_device.music, calls);

  /// [sound] was loaded.
  void thenIsLoaded(SoundId sound) =>
      expect(_device.calls, contains('load ${sound.asset}'));

  /// A failure was logged as an error.
  void thenTheFailureIsLogged() =>
      expect(_logger.entries.map((entry) => entry.level), [LogLevel.error]);
}
