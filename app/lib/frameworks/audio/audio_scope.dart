import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../adapters/presentation/settings/settings_cubit.dart';
import '../../adapters/presentation/settings/settings_state.dart';
import 'audio_facade.dart';

/// Gives the [AudioFacade] to the screens below it, and keeps it up to date
/// with the settings and with the app going to the background.
class AudioScope extends StatefulWidget {
  /// The audio of [audio] for [child], following [settings].
  const AudioScope({
    required this.audio,
    required this.settings,
    required this.child,
    super.key,
  });

  /// The audio of the app.
  final AudioFacade audio;

  /// What the player chose, or `null` to stay silent.
  final SettingsCubit? settings;

  /// The app.
  final Widget child;

  /// The audio above [context], or `null` if there is none, as in the test
  /// of a screen that is not about sound.
  static AudioFacade? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Audio>()?.audio;

  @override
  State<AudioScope> createState() => _AudioScopeState();
}

class _AudioScopeState extends State<AudioScope> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<SettingsState>? _settings;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    final cubit = widget.settings;
    if (cubit == null) return;
    _apply(cubit.state);
    _settings = cubit.stream.listen(_apply);
  }

  void _apply(SettingsState state) => unawaited(
    widget.audio.apply(
      soundEffectsOn: state.settings.soundEffectsOn,
      musicOn: state.settings.musicOn,
    ),
  );

  void _onLifecycle(AppLifecycleState state) {
    // `inactive` is a passing state, such as the notification shade.
    if (state == AppLifecycleState.inactive) return;
    unawaited(
      widget.audio.setForeground(
        inForeground: state == AppLifecycleState.resumed,
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_settings?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => unawaited(widget.audio.unlock()),
    child: _Audio(audio: widget.audio, child: widget.child),
  );
}

class _Audio extends InheritedWidget {
  const _Audio({required this.audio, required super.child});

  final AudioFacade audio;

  @override
  bool updateShouldNotify(_Audio oldWidget) => oldWidget.audio != audio;
}
