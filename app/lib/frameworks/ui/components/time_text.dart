/// [time] as the player reads it, minutes and seconds, such as `1:20`
/// (RN-COM-52).
String timeText(Duration time) =>
    '${time.inMinutes}:${'${time.inSeconds % 60}'.padLeft(2, '0')}';

/// [time] of a finished game, rounded up to the next second (D-255).
///
/// The stars compare milliseconds (RN-HF-62), so 40.5 s misses a limit of
/// 0:40: cut to `0:40` it would look as if it was within it.
String resultTimeText(Duration time) => timeText(
  Duration(
    seconds:
        (time.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond,
  ),
);
