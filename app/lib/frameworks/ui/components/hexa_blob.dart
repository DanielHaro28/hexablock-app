import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';

/// The soft hexagon behind Abi on screen S01: pointy on top, of radius
/// [radius] with corners of 20 % of it, in the colour `blob`.
class HexaBlob extends StatelessWidget {
  /// A blob of [radius] in a box of [size], with [child] in its middle.
  const HexaBlob({
    required this.radius,
    required this.size,
    required this.child,
    super.key,
  });

  /// The radius of the hexagon.
  final double radius;

  /// The size of the box it is centred in.
  final Size size;

  /// What goes over it.
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BlobPainter(radius, HexaColors.of(context).blob),
    child: SizedBox.fromSize(
      size: size,
      child: Center(child: child),
    ),
  );
}

class _BlobPainter extends CustomPainter {
  const _BlobPainter(this.radius, this.color);

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final corners = [
      for (var i = 0; i < 6; i++)
        middle + Offset.fromDirection((-90 + 60 * i) * math.pi / 180, radius),
    ];
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final corner = corners[i];
      final start = Offset.lerp(corner, corners[(i + 5) % 6], .2)!;
      final end = Offset.lerp(corner, corners[(i + 1) % 6], .2)!;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(corner.dx, corner.dy, end.dx, end.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.radius != radius || old.color != color;
}
