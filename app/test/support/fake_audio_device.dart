import 'package:hexablock_app/frameworks/audio/audio_device.dart';
import 'package:hexablock_app/frameworks/audio/sound_id.dart';

/// A device that writes down what it is asked to do, in order, instead of
/// making sound (D-56).
final class FakeAudioDevice implements AudioDevice {
  /// What was asked so far, such as `effect assets/audio/pop.wav`.
  final List<String> calls = [];

  /// The sounds whose calls throw.
  final Set<SoundId> broken = {};

  /// Whether the next `startMusic` call throws (e.g. browser autoplay block).
  bool failNextStartMusic = false;

  /// The effects played so far.
  List<SoundId> get effects => [
    for (final call in calls)
      if (call.startsWith('effect ')) SoundId(call.substring(7)),
  ];

  /// What was asked of the music so far.
  List<String> get music => [
    for (final call in calls)
      if (call.startsWith('music ')) call.substring(6),
  ];

  @override
  Future<void> loadEffect(SoundId sound) => _call('load', sound);

  @override
  Future<void> playEffect(SoundId sound) => _call('effect', sound);

  @override
  Future<void> startMusic(SoundId music) async {
    if (failNextStartMusic) {
      failNextStartMusic = false;
      throw StateError('autoplay blocked');
    }
    calls.add('music start');
  }

  @override
  Future<void> pauseMusic() async => calls.add('music pause');

  @override
  Future<void> resumeMusic() async => calls.add('music resume');

  @override
  Future<void> dispose() async => calls.add('dispose');

  Future<void> _call(String what, SoundId sound) async {
    if (broken.contains(sound)) throw StateError('cannot play');
    calls.add('$what ${sound.asset}');
  }
}
