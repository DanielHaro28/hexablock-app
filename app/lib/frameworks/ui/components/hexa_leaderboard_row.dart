import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';

/// One line of a leaderboard (component LeaderboardRow): rank, display name
/// and result.
///
/// At least 56 high, with the rank in `subtitle` and the name and result in
/// `body-strong`. A long name wraps; the result never does. The player's own
/// row ([you]) is `primary` (lilac) with `radius-chip`; the others sit in a
/// card and are split by a `track` line, except the [last] one.
class HexaLeaderboardRow extends StatelessWidget {
  /// The row of [name] in place [rank] with [result].
  const HexaLeaderboardRow({
    required this.rank,
    required this.name,
    required this.result,
    this.you = false,
    this.last = false,
    super.key,
  });

  /// The position, from 1.
  final int rank;

  /// The display name, or «You».
  final String name;

  /// The result, already written for its kind of ranking.
  final String result;

  /// Whether it is the player's own row.
  final bool you;

  /// Whether no line goes under it.
  final bool last;

  static const _minHeight = 56.0;
  static const _rankWidth = 44.0;

  /// The most of the row the result takes, so the name keeps some room.
  static const _resultShare = 0.55;

  /// From this rank on, the number takes four digits and is drawn smaller.
  static const _longRank = 1000;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final strong = HexaTypography.bodyStrong.copyWith(color: colors.ink);
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HexaSpacing.s16,
          vertical: HexaSpacing.s8,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: _rankWidth),
                child: Text(
                  '$rank',
                  style: rank < _longRank ? HexaTypography.subtitle : strong,
                ),
              ),
              const SizedBox(width: HexaSpacing.s12),
              Expanded(child: Text(name, style: strong)),
              const SizedBox(width: HexaSpacing.s12),
              // The result never wraps: with large text on a narrow screen
              // it shrinks instead of leaving the row.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * _resultShare,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(result, style: strong, softWrap: false),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // One node for the screen reader: rank, name and result together.
    return MergeSemantics(
      child: you
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
              ),
              child: row,
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                border: last
                    ? null
                    : Border(bottom: BorderSide(color: colors.track)),
              ),
              child: row,
            ),
    );
  }
}
