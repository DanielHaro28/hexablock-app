import 'dart:collection';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'audio_device.dart';
import 'sound_id.dart';

/// The [AudioDevice] on `audioplayers` (D-150). It is the only place of the
/// app that calls the library, and it only plays files of the app
/// (`AssetSource`, SEC-MOB-03).
///
/// Nothing is created until the first call.
final class AudioplayersDevice implements AudioDevice {
  /// A device with no players yet.
  AudioplayersDevice();

  /// How many plays of one effect may overlap.
  static const _voices = 3;

  /// `AssetSource` adds this prefix by itself.
  static const _assetPrefix = 'assets/';

  final Map<SoundId, Future<AudioPool>> _pools = {};
  final Map<SoundId, Queue<StopFunction>> _playing = {};

  /// The last play of each sound still starting.
  final Map<SoundId, Future<void>> _starting = {};
  AudioPlayer? _music;
  Future<void>? _context;

  /// The sound of the game mixes with the one of other apps, so it does not
  /// cut their music (D-150). A failure is not kept: the next call retries.
  Future<void> _configured() {
    if (kIsWeb) return Future.value();
    return _context ??= _forgettingFailure(
      AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      ),
      () => _context = null,
    );
  }

  Future<AudioPool> _poolOf(SoundId sound) => _pools[sound] ??=
      _forgettingFailure(_newPool(sound), () => _pools.remove(sound));

  Future<AudioPool> _newPool(SoundId sound) async {
    await _configured();
    return AudioPool.create(
      source: _sourceOf(sound),
      maxPlayers: _voices,
      playerMode: kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
    );
  }

  @override
  Future<void> loadEffect(SoundId sound) => _poolOf(sound);

  @override
  Future<void> playEffect(SoundId sound) {
    Future<void> play(Object? _) async {
      final pool = await _poolOf(sound);
      final playing = _playing[sound] ??= Queue();
      // A low latency player does not tell when it ends, so the pool never
      // takes it back by itself: the oldest play is stopped here, or each
      // play would create one more player.
      while (playing.length >= _voices) {
        await playing.removeFirst()();
      }
      playing.add(await pool.start());
    }

    final before = _starting[sound];
    final started = before == null
        ? play(null)
        // A play that failed does not stop the next one.
        : before.then(play, onError: play);
    return _starting[sound] = started;
  }

  @override
  Future<void> startMusic(SoundId music) async {
    await _configured();
    final player = _music ??= AudioPlayer();
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(_sourceOf(music));
  }

  @override
  Future<void> pauseMusic() async => _music?.pause();

  @override
  Future<void> resumeMusic() async => _music?.resume();

  @override
  Future<void> dispose() async {
    await _music?.dispose();
    for (final pool in _pools.values.toList()) {
      await (await pool).dispose();
    }
    _music = null;
    _pools.clear();
    _playing.clear();
    _starting.clear();
  }

  /// [work], calling [forget] if it fails.
  static Future<T> _forgettingFailure<T>(
    Future<T> work,
    void Function() forget,
  ) => work.onError<Object>((error, stackTrace) {
    forget();
    Error.throwWithStackTrace(error, stackTrace);
  });

  static AssetSource _sourceOf(SoundId sound) =>
      AssetSource(sound.asset.substring(_assetPrefix.length));
}
