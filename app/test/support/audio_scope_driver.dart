import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/frameworks/audio/audio_facade.dart';
import 'package:hexablock_app/frameworks/audio/sound_id.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_pill_button.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';

import 'fake_audio_device.dart';
import 'mouse_gestures.dart';

/// The app with its audio as the player uses it (D-176): a screen with one
/// button, over a fake device.
final class AudioScopeDriver {
  /// A driver of the app on the screen of [_tester].
  AudioScopeDriver(this._tester);

  final WidgetTester _tester;
  final _device = FakeAudioDevice();
  final _repository = InMemorySettingsRepository();
  late final SettingsCubit _settings = SettingsCubit(
    getSettings: GetSettingsUseCase(_repository),
    updateSettings: UpdateSettingsUseCase(
      _repository,
      FakeSavedGameRepository<Object>(),
      FakeProfileRepository(),
    ),
  );

  static const _button = 'Tap';

  /// The first `startMusic` call fails (browser autoplay block).
  AudioScopeDriver givenStartMusicFailsOnce() {
    _device.failNextStartMusic = true;
    return this;
  }

  /// The app starts with what the device keeps.
  Future<void> whenTheAppStarts() async {
    addTearDown(_settings.close);
    await _settings.load();
    await _tester.pumpWidget(
      HexaBlockApp(
        settings: _settings,
        audio: AudioFacade(_device, FakeLogger()),
        home: Center(
          child: HexaPillButton(text: _button, onPressed: () {}),
        ),
      ),
    );
    await _tester.pump();
  }

  /// The player taps a button.
  Future<void> whenThePlayerTapsAButton() async {
    await _tester.tap(find.text(_button));
    await _tester.pump();
  }

  /// The player clicks anywhere on the app with a mouse pointer.
  Future<void> whenThePlayerClicksWithMouse() =>
      _tester.clickWithMouse(const Offset(10, 10));

  /// The player silences or brings back the music.
  Future<void> whenThePlayerTogglesTheMusic() async {
    await _settings.toggleMusic();
    await _tester.pump();
  }

  /// The system puts the app in [state].
  Future<void> whenTheAppBecomes(AppLifecycleState state) async {
    _tester.binding.handleAppLifecycleStateChanged(state);
    await _tester.pump();
  }

  /// The effects heard were exactly [sounds].
  void thenTheEffectsHeardAre(List<SoundId> sounds) =>
      expect(_device.effects, sounds);

  /// The music was asked exactly [calls].
  void thenTheMusicDid(List<String> calls) => expect(_device.music, calls);
}
