import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'abi_sip_timeline.dart';

/// What Abi does with her tea.
enum AbiSipMotion {
  /// The loop of the loading screen.
  sipping,

  /// Without steam nor sparkle: the read error.
  still,

  /// Quiet with her steam: «Reducir movimiento».
  calm,
}

/// Abi with her cup of tea (component `Splash`): the drawing of the design
/// system in layers, which move as [AbiSipTimeline] says. She is not redrawn.
class HexaAbiSip extends StatefulWidget {
  /// Abi doing [motion], [size] wide and high, described by [label].
  const HexaAbiSip({
    required this.motion,
    required this.label,
    required this.size,
    super.key,
  });

  /// What she does.
  final AbiSipMotion motion;

  /// What a screen reader says.
  final String label;

  /// Width and height.
  final double size;

  @override
  State<HexaAbiSip> createState() => _HexaAbiSipState();
}

class _HexaAbiSipState extends State<HexaAbiSip>
    with SingleTickerProviderStateMixin {
  final _elapsed = ValueNotifier<Duration>(Duration.zero);
  late final Ticker _ticker = createTicker((value) => _elapsed.value = value);

  @override
  void initState() {
    super.initState();
    _followTheMotion();
  }

  @override
  void didUpdateWidget(HexaAbiSip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _followTheMotion();
  }

  void _followTheMotion() {
    final loops = widget.motion == AbiSipMotion.sipping;
    if (loops && !_ticker.isActive) {
      _ticker.start();
    } else if (!loops && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    image: true,
    child: SizedBox.square(
      dimension: widget.size,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [for (final part in AbiSipPart.values) _layer(part)],
      ),
    ),
  );

  Widget _layer(AbiSipPart part) => ValueListenableBuilder<Duration>(
    valueListenable: _elapsed,
    child: SvgPicture.asset(part.asset, excludeFromSemantics: true),
    builder: (context, elapsed, drawing) {
      final sipping = widget.motion == AbiSipMotion.sipping;
      return AbiSipLayer(
        key: AbiSipLayer.keyOf(part),
        part: part,
        size: widget.size,
        pose: switch (widget.motion) {
          AbiSipMotion.sipping => AbiSipTimeline.poseOf(part, elapsed),
          AbiSipMotion.still => AbiSipTimeline.stillPoseOf(part),
          AbiSipMotion.calm => AbiSipTimeline.calmPoseOf(part),
        },
        bob: sipping && !part.isLoose ? AbiSipTimeline.bobAt(elapsed) : 0,
        child: drawing!,
      );
    },
  );
}

/// One part of the drawing in its [pose].
class AbiSipLayer extends StatelessWidget {
  /// The [part] of an Abi [size] wide.
  const AbiSipLayer({
    required this.part,
    required this.pose,
    required this.bob,
    required this.size,
    required this.child,
    super.key,
  });

  /// The key of the layer of [part].
  static Key keyOf(AbiSipPart part) => ValueKey('abi-sip-${part.file}');

  /// The width and height of the drawing, in its own units.
  static const units = 240.0;

  /// Which part.
  final AbiSipPart part;

  /// Where it is.
  final AbiSipPose pose;

  /// How far down the whole of Abi is, in the units of the drawing.
  final double bob;

  /// The width and height on the screen.
  final double size;

  /// Its drawing.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final unit = size / units;
    final pivot = Alignment(
      part.pivot.dx / units * 2 - 1,
      part.pivot.dy / units * 2 - 1,
    );
    return Opacity(
      opacity: pose.opacity.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, bob * unit),
        child: Transform.rotate(
          angle: pose.degrees * math.pi / 180,
          alignment: pivot,
          child: Transform.translate(
            offset: Offset(0, pose.dy * unit),
            child: Transform.scale(
              scale: pose.scale,
              alignment: pivot,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
