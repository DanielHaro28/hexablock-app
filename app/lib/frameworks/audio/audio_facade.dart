import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

import 'app_sounds.dart';
import 'audio_device.dart';
import 'sound_id.dart';

/// The audio of the app behind one object (Facade, ARQ-03 §9): the screens
/// only say which sound happened, and it decides whether it is heard.
///
/// Music and effects are silenced apart (RN-COM-111), and nothing sounds
/// while the app is in the background (D-199). Both start silent until
/// [apply] gives what the player chose. A failure of the device is logged
/// and never reaches the game.
final class AudioFacade {
  /// The audio of [_device], logging its failures in [_logger].
  AudioFacade(this._device, this._logger);

  final AudioDevice _device;
  final ILogger _logger;

  bool _effectsOn = false;
  bool _musicOn = false;
  bool _inForeground = true;
  bool _musicStarted = false;
  bool _musicPlaying = false;

  /// The last change of the music, which the next one waits for, or `null`
  /// before the first. It is kept once it ends.
  Future<void>? _musicQueue;

  /// Gets [sounds] ready to be played. One that fails does not stop the
  /// others.
  Future<void> preload(Iterable<SoundId> sounds) async {
    for (final sound in sounds.toSet()) {
      await _safely(() => _device.loadEffect(sound));
    }
  }

  /// Plays [sound], unless the effects are off or the app is not in front.
  void play(SoundId sound) {
    if (!_effectsOn || !_inForeground) return;
    unawaited(_safely(() => _device.playEffect(sound)));
  }

  /// Follows what the player chose (RN-COM-111).
  Future<void> apply({required bool soundEffectsOn, required bool musicOn}) {
    _effectsOn = soundEffectsOn;
    _musicOn = musicOn;
    return _syncMusic();
  }

  /// Follows whether the app is in front of the player.
  Future<void> setForeground({required bool inForeground}) {
    _inForeground = inForeground;
    return _syncMusic();
  }

  /// Retries starting the music after a user interaction when a browser
  /// autoplay policy blocked the initial start (WEB-01).
  Future<void> unlock() {
    if (!_musicOn || !_inForeground || _musicPlaying) {
      return Future.value();
    }
    return _syncMusic();
  }

  /// Frees the device.
  Future<void> dispose() => _safely(_device.dispose);

  /// Starts, pauses or resumes the music, one change after the other, so two
  /// quick taps do not leave it the wrong way.
  Future<void> _syncMusic() {
    Future<void> task() => _safely(() async {
      final wanted = _musicOn && _inForeground;
      if (wanted == _musicPlaying) return;
      if (!wanted) {
        await _device.pauseMusic();
      } else if (_musicStarted) {
        await _device.resumeMusic();
      } else {
        await _device.startMusic(AppSounds.music);
        _musicStarted = true;
      }
      _musicPlaying = wanted;
    });

    final before = _musicQueue;
    return _musicQueue = before == null ? task() : before.then((_) => task());
  }

  Future<void> _safely(Future<void> Function() task) async {
    try {
      await task();
    } on Object catch (error, stackTrace) {
      _logger.log(
        LogEntry.error(
          'Audio failed',
          const {},
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
