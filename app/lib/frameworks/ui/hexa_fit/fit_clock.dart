import 'dart:async';

import 'package:flutter/widgets.dart';

/// [time] as the player reads it, minutes and seconds, such as `1:20`
/// (RN-COM-52).
String fitTimeText(Duration time) =>
    '${time.inMinutes}:${'${time.inSeconds % 60}'.padLeft(2, '0')}';

/// [time] of a finished game, rounded up to the next second (D-255).
///
/// The stars compare milliseconds (RN-HF-62), so 40.5 s misses a limit of
/// 0:40: cut to `0:40` it would look as if it was within it.
String fitResultTimeText(Duration time) => fitTimeText(
  Duration(
    seconds:
        (time.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond,
  ),
);

/// The active time of the game on screen, redrawn each time its seconds
/// change.
///
/// The time is not part of the state of the screen: the timer of the game
/// computes it when it is read (D-106), so this reads it a few times a
/// second. While the game is paused it stays still, because the time does.
final class FitClock extends StatefulWidget {
  /// A clock that shows what [read] says, drawn by [builder].
  const FitClock({required this.read, required this.builder, super.key});

  /// The time played now.
  final Duration Function() read;

  /// Draws the time, already written.
  final Widget Function(BuildContext context, String time) builder;

  @override
  State<FitClock> createState() => _FitClockState();
}

final class _FitClockState extends State<FitClock> {
  static const _period = Duration(milliseconds: 200);

  late final Timer _ticks;
  String _shown = '';

  @override
  void initState() {
    super.initState();
    _ticks = Timer.periodic(_period, (_) {
      if (fitTimeText(widget.read()) != _shown) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticks.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _shown = fitTimeText(widget.read()));
}
