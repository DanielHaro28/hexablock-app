import 'package:flutter/animation.dart';

/// The parts of the drawing of Abi with her tea, from back to front. Each one
/// is the SVG `assets/mascot/sip/<file>.svg`.
enum AbiSipPart {
  wingLeft('wing_left', pivot: Offset(100, 90)),
  wingRight('wing_right', pivot: Offset(140, 90)),
  antennaLeft('antenna_left', pivot: Offset(106, 82)),
  antennaRight('antenna_right', pivot: Offset(134, 82)),
  marks('marks'),
  body('body'),
  eyesClosed('eyes_closed'),
  eyesHappy('eyes_happy'),
  face('face'),
  cup('cup', pivot: Offset(121, 168)),
  steamLeft('steam_left'),
  steamRight('steam_right'),
  petal('petal', pivot: Offset(206, 48), isLoose: true),
  spark('spark', pivot: Offset(34, 56), isLoose: true);

  const AbiSipPart(
    this.file, {
    this.pivot = const Offset(120, 120),
    this.isLoose = false,
  });

  /// The name of its SVG.
  final String file;

  /// The point it turns and grows around, in the units of the drawing.
  final Offset pivot;

  /// Whether it floats around Abi, so it does not go up and down with her.
  final bool isLoose;

  /// Its asset.
  String get asset => 'assets/mascot/sip/$file.svg';
}

/// Where one part is and how much of it shows.
final class AbiSipPose {
  /// A part at rest, unless said otherwise.
  const AbiSipPose({
    this.dy = 0,
    this.degrees = 0,
    this.scale = 1,
    this.opacity = 1,
  });

  /// How far down it moved, in the units of the drawing.
  final double dy;

  /// How much it turned, clockwise.
  final double degrees;

  /// How much it grew.
  final double scale;

  /// From 0, gone, to 1.
  final double opacity;

  @override
  bool operator ==(Object other) =>
      other is AbiSipPose &&
      other.dy == dy &&
      other.degrees == degrees &&
      other.scale == scale &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hash(dy, degrees, scale, opacity);

  @override
  String toString() =>
      'AbiSipPose(dy: $dy, degrees: $degrees, scale: $scale, '
      'opacity: $opacity)';
}

/// One value of a track, at a fraction of the loop.
typedef _Key = (double at, double value);

/// Abi's sip (`pantalla-carga.md`, «Sorbo de Abi»): six frames of 200 ms that
/// repeat, with the key frames of the component `Splash`.
abstract final class AbiSipTimeline {
  /// How long she rests before the first loop.
  static const delay = Duration(milliseconds: 300);

  /// How long a loop takes.
  static const period = Duration(milliseconds: 1200);

  /// The second thread of steam starts later than the first.
  static const steamLag = Duration(milliseconds: 200);

  static const _hidden = AbiSipPose(opacity: 0);
  static const _rest = AbiSipPose();

  /// How [part] is after [elapsed] on the loading screen.
  static AbiSipPose poseOf(AbiSipPart part, Duration elapsed) {
    final start = part == AbiSipPart.steamRight ? delay + steamLag : delay;
    if (elapsed < start) return calmPoseOf(part);
    final at = _fraction(elapsed - start);
    final closed = at < .33 || at >= .67;
    return switch (part) {
      AbiSipPart.body || AbiSipPart.face => _rest,
      AbiSipPart.antennaLeft => AbiSipPose(degrees: -_antenna(at)),
      AbiSipPart.antennaRight => AbiSipPose(degrees: _antenna(at)),
      AbiSipPart.marks => AbiSipPose(
        opacity: _ease(at, const [
          (0, 0),
          (.17, 0),
          (.21, 1),
          (.29, 1),
          (.33, 0),
          (1, 0),
        ], Curves.easeOut),
      ),
      AbiSipPart.wingLeft => AbiSipPose(degrees: -_wing(at)),
      AbiSipPart.wingRight => AbiSipPose(degrees: _wing(at)),
      AbiSipPart.eyesClosed => closed ? _rest : _hidden,
      AbiSipPart.eyesHappy => closed ? _hidden : _rest,
      AbiSipPart.cup => AbiSipPose(degrees: _sip(at, -10), dy: _sip(at, -3)),
      AbiSipPart.steamLeft || AbiSipPart.steamRight => AbiSipPose(
        dy: _ease(at, const [(0, 6), (1, -10)], Curves.easeOut),
        opacity: _ease(at, const [
          (0, 0),
          (.3, 1),
          (.7, .8),
          (1, 0),
        ], Curves.easeOut),
      ),
      AbiSipPart.spark => AbiSipPose(
        scale: _ease(at, const [
          (0, .6),
          (.33, .6),
          (.5, 1.2),
          (.58, 1.2),
          (.75, 1),
          (1, .6),
        ]),
        opacity: _ease(at, const [
          (0, .4),
          (.33, .4),
          (.5, 1),
          (.75, 1),
          (1, .4),
        ]),
      ),
      AbiSipPart.petal => AbiSipPose(
        degrees: _ease(at, const [(0, 0), (.5, 18), (1, 0)]),
        dy: _ease(at, const [(0, 0), (.5, -4), (1, 0)]),
      ),
    };
  }

  /// How far down the whole of Abi is after [elapsed]: she rises 4 units when
  /// her antennae wiggle.
  static double bobAt(Duration elapsed) {
    if (elapsed < delay) return 0;
    return _ease(_fraction(elapsed - delay), const [
      (0, 0),
      (.17, 0),
      (.25, -4),
      (.33, -2),
      (.67, -2),
      (.83, 0),
      (1, 0),
    ]);
  }

  /// How [part] is on the read error: no steam, no sparkle, no petal.
  static AbiSipPose stillPoseOf(AbiSipPart part) => switch (part) {
    AbiSipPart.steamLeft ||
    AbiSipPart.steamRight ||
    AbiSipPart.petal ||
    AbiSipPart.spark => _hidden,
    _ => calmPoseOf(part),
  };

  /// How [part] is with «Reducir movimiento», and before the first loop:
  /// still, with her steam.
  static AbiSipPose calmPoseOf(AbiSipPart part) => switch (part) {
    AbiSipPart.marks || AbiSipPart.eyesHappy => _hidden,
    _ => _rest,
  };

  static double _fraction(Duration since) =>
      (since.inMicroseconds % period.inMicroseconds) / period.inMicroseconds;

  static double _antenna(double at) => _ease(at, const [
    (0, 0),
    (.17, 0),
    (.21, 8),
    (.27, -6),
    (.33, 0),
    (1, 0),
  ]);

  static double _wing(double at) => _ease(at, const [
    (0, 0),
    (.5, 0),
    (.58, 22),
    (.67, 6),
    (.75, 12),
    (.83, 0),
    (1, 0),
  ]);

  /// The cup goes to [peak] in the sip frame and back.
  static double _sip(double at, double peak) =>
      _ease(at, [(0, 0), (.67, 0), (.75, peak), (.83, 0), (1, 0)]);

  /// The value of [keys] at [at], easing each stretch with [curve].
  static double _ease(
    double at,
    List<_Key> keys, [
    Curve curve = Curves.easeInOut,
  ]) {
    for (var i = 1; i < keys.length; i++) {
      final (end, to) = keys[i];
      if (at > end) continue;
      final (begin, from) = keys[i - 1];
      return from + (to - from) * curve.transform((at - begin) / (end - begin));
    }
    return keys.last.$2;
  }
}
