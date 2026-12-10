import 'dart:math';

import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_typography.dart';
import 'leaderboard_keys.dart';
import 'leaderboard_result_text.dart';

/// The first three of a ranking, as `clasificacion-lines` draws them: the
/// first in the middle and higher, the second on its left and the third on
/// its right, each with its rank in a hexagon.
class LeaderboardPodium extends StatelessWidget {
  /// The podium of the first [entries] (at most three) of a ranking of
  /// [kind].
  const LeaderboardPodium({
    required this.kind,
    required this.entries,
    super.key,
  });

  /// How the ranking is ordered.
  final LeaderboardKind kind;

  /// The first entries, in order.
  final List<LeaderboardEntry> entries;

  /// How many places the podium has.
  static const places = 3;

  /// How much lower the second and third stand.
  static const _step = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    Widget place(int index, Color color) => Expanded(
      child: index < entries.length
          ? Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : _step),
              child: _Place(kind: kind, entry: entries[index], color: color),
            )
          : const SizedBox.shrink(),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        place(1, colors.sky),
        place(0, colors.butter),
        place(2, colors.peach),
      ],
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.kind, required this.entry, required this.color});

  final LeaderboardKind kind;
  final LeaderboardEntry entry;
  final Color color;

  static const _size = 64.0;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return MergeSemantics(
      key: LeaderboardKeys.position(entry.rank),
      child: Column(
        children: [
          CustomPaint(
            painter: _Hexagon(color),
            child: SizedBox.square(
              dimension: _size,
              child: Center(
                child: Text('${entry.rank}', style: HexaTypography.subtitle),
              ),
            ),
          ),
          const SizedBox(height: HexaSpacing.s8),
          Text(
            entry.displayName,
            textAlign: TextAlign.center,
            style: HexaTypography.bodyStrong,
          ),
          Text(
            leaderboardResultText(texts, kind, entry),
            textAlign: TextAlign.center,
            style: HexaTypography.noteStrong,
          ),
        ],
      ),
    );
  }
}

/// A hexagon with a point up, filled with [color].
class _Hexagon extends CustomPainter {
  const _Hexagon(this.color);

  final Color color;

  static const _corners = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final path = Path()
      ..addPolygon([
        for (var i = 0; i < _corners; i++)
          center + Offset.fromDirection(2 * pi * i / _corners - pi / 2, radius),
      ], true);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Hexagon old) => old.color != color;
}
