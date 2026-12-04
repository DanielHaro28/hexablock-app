import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'hexa_icon.dart';
import 'hexa_tappable.dart';

/// Where a level stands, as its [HexaLevelBubble] draws it.
enum HexaLevelBubbleState {
  /// It cannot be played yet: `cell-locked` with a padlock and no number.
  locked,

  /// It can be played: `primary` (lilac) with an `ink` outline.
  available,

  /// It was completed: `success` (mint).
  done,
}

/// One level of the level selection of any game played by levels (component
/// LevelBubble): a 62×72 hexagon with its number.
///
/// The [selected] level, the one the play button opens, also has the `ink`
/// outline, so choosing a completed level shows. A locked level can be
/// tapped too: the screen says what opens it.
class HexaLevelBubble extends StatelessWidget {
  /// The bubble of the level number [level] in [state], announced as
  /// [label].
  const HexaLevelBubble({
    required this.level,
    required this.state,
    required this.label,
    required this.onTap,
    this.selected = false,
    super.key,
  });

  /// The number the player sees.
  final int level;

  /// Where the level stands.
  final HexaLevelBubbleState state;

  /// What a screen reader says, such as «Nivel 4, bloqueado»: neither the
  /// color nor the padlock is heard.
  final String label;

  /// What a tap does.
  final VoidCallback onTap;

  /// Whether it is the level to play.
  final bool selected;

  /// The size of the hexagon.
  static const size = Size(62, 72);

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    // A locked level is never outlined, even when selected: the design
    // draws it as `cell-locked` + padlock only.
    final outlined =
        state != HexaLevelBubbleState.locked &&
        (selected || state == HexaLevelBubbleState.available);
    // One node for the screen reader: a button that says its label and
    // whether it is the level to play.
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: SizedBox.fromSize(
          size: size,
          child: HexaTappable(
            onTap: onTap,
            borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
            elevated: false,
            label: label,
            child: CustomPaint(
              key: ComponentKeys.hexagon,
              painter: _HexagonPainter(
                fill: switch (state) {
                  HexaLevelBubbleState.locked => colors.cellLocked,
                  HexaLevelBubbleState.available => colors.primary,
                  HexaLevelBubbleState.done => colors.success,
                },
                outline: outlined ? colors.ink : null,
                cornerRadius: HexaRadii.of(context).cell,
              ),
              child: ExcludeSemantics(
                child: Center(
                  child: state == HexaLevelBubbleState.locked
                      ? const HexaIcon(HexaIconName.lock)
                      : Text('$level', style: HexaTypography.subtitle),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A hexagon with a vertex on top, filling the size, with rounded corners.
final class _HexagonPainter extends CustomPainter {
  const _HexagonPainter({
    required this.fill,
    required this.outline,
    required this.cornerRadius,
  });

  final Color fill;

  /// The color of the 3 dp outline, or `null` for none.
  final Color? outline;

  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawPath(_hexagon(bounds, cornerRadius), Paint()..color = fill);
    if (outline case final outline?) {
      // Inside the hexagon, so the outline does not make it bigger.
      const inset = HexaBorders.board / 2;
      canvas.drawPath(
        _hexagon(bounds.deflate(inset), cornerRadius - inset),
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = HexaBorders.board,
      );
    }
  }

  static Path _hexagon(Rect rect, double radius) {
    final quarter = rect.height / 4;
    final corners = [
      rect.topCenter,
      Offset(rect.right, rect.top + quarter),
      Offset(rect.right, rect.bottom - quarter),
      rect.bottomCenter,
      Offset(rect.left, rect.bottom - quarter),
      Offset(rect.left, rect.top + quarter),
    ];
    // Where a circle of the corner's radius touches the sides of its 120°
    // corner.
    final cut = radius * tan(pi / 6);
    final path = Path();
    for (final (index, corner) in corners.indexed) {
      final start = _towards(corner, corners[(index + 5) % 6], cut);
      final end = _towards(corner, corners[(index + 1) % 6], cut);
      if (index == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.arcToPoint(end, radius: Radius.circular(radius));
    }
    return path..close();
  }

  static Offset _towards(Offset from, Offset to, double distance) {
    final side = to - from;
    return from + side * (distance / side.distance);
  }

  @override
  bool shouldRepaint(_HexagonPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.outline != outline ||
      oldDelegate.cornerRadius != cornerRadius;
}
