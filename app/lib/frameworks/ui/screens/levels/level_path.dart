import 'dart:math';

import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../components/hexa_abi.dart';
import '../../components/hexa_level_bubble.dart';
import '../../components/hexa_star_row.dart';
import 'level_select_keys.dart';

/// The levels in a path that goes up from the first one, joined by dots
/// (`niveles-sort`): each one is in the center, at the right, in the center
/// or at the left, in turn. Abi celebrates above the last one if every level
/// is completed (`niveles-completo`). A completed level of a game with stars
/// shows them under its bubble (RN-HF-72, component LevelBubble): the best
/// attempt keeps how many, so the first ones are filled.
///
/// It scrolls, and opens with the [selected] level in view.
class LevelPath extends StatelessWidget {
  /// The path of [levels], with [selected] as the one to play.
  const LevelPath({
    required this.levels,
    required this.selected,
    required this.celebrating,
    required this.onTap,
    super.key,
  });

  /// The levels, in order.
  final List<LevelSummary> levels;

  /// The level the play button opens.
  final LevelSummary selected;

  /// Whether Abi celebrates above the last level.
  final bool celebrating;

  /// What tapping a level does, locked or not.
  final ValueChanged<LevelSummary> onTap;

  /// The column of each level in turn: center, right, center, left.
  static const _columns = [0, 1, 0, -1];

  /// The room the stars take under a bubble.
  static const double _starsRoom = HexaSpacing.s8 + HexaStarRow.levelSize;

  /// The center of the level at [index], from the bottom center of the path.
  static Offset _centerOf(int index) => Offset(
    _columns[index % _columns.length] * AppSizes.levelStep.width,
    HexaLevelBubble.size.height / 2 + index * AppSizes.levelStep.height,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _ScrollFromBottom(
      // The level to play in the middle of the view, if there is room below.
      initialOffset: max(
        0,
        HexaSpacing.s24 +
            _centerOf(levels.indexOf(selected)).dy -
            constraints.maxHeight / 2,
      ),
      child: Column(
        children: [
          if (celebrating) ...[
            HexaAbi(
              key: LevelSelectKeys.abi,
              pose: AbiPose.celebrate,
              size: HexaAbi.dialogSize,
              label: AppLocalizations.of(context).levelsAbiLabel,
            ),
            const SizedBox(height: HexaSpacing.s32),
          ],
          _path(context),
        ],
      ),
    ),
  );

  Widget _path(BuildContext context) {
    final texts = AppLocalizations.of(context);
    // The lowest level needs room under it for its stars.
    final below = levels.any((level) => level.stars != null) ? _starsRoom : 0.0;
    final size = Size(
      HexaLevelBubble.size.width + 2 * AppSizes.levelStep.width,
      HexaLevelBubble.size.height +
          (levels.length - 1) * AppSizes.levelStep.height +
          below,
    );
    final centers = [
      for (var index = 0; index < levels.length; index++)
        Offset(
          size.width / 2 + _centerOf(index).dx,
          size.height - below - _centerOf(index).dy,
        ),
    ];
    return SizedBox.fromSize(
      size: size,
      child: CustomPaint(
        painter: _DotsPainter(
          centers: centers,
          color: HexaColors.of(context).cellLocked,
        ),
        child: Stack(
          children: [
            for (final (index, level) in levels.indexed)
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: centers[index],
                  width: HexaLevelBubble.size.width,
                  height: HexaLevelBubble.size.height,
                ),
                child: _bubble(texts, level),
              ),
            for (final (index, level) in levels.indexed)
              if (level.stars case final stars?)
                Positioned(
                  left: centers[index].dx - HexaLevelBubble.size.width / 2,
                  width: HexaLevelBubble.size.width,
                  top:
                      centers[index].dy +
                      HexaLevelBubble.size.height / 2 +
                      HexaSpacing.s8,
                  // The bubble above says them.
                  child: ExcludeSemantics(
                    child: HexaStarRow(
                      key: LevelSelectKeys.stars(level.level.id),
                      earned: [
                        for (var star = 0; star < LevelSummary.maxStars; star++)
                          star < stars,
                      ],
                      label: texts.levelStarsLabel(
                        stars,
                        LevelSummary.maxStars,
                      ),
                      size: HexaStarRow.levelSize,
                      gap: HexaSpacing.s4,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(AppLocalizations texts, LevelSummary level) {
    final number = level.level.order;
    final (state, label) = switch (level.status) {
      LevelStatus.locked => (
        HexaLevelBubbleState.locked,
        texts.levelLocked(number),
      ),
      LevelStatus.available => (
        HexaLevelBubbleState.available,
        texts.levelAvailable(number),
      ),
      LevelStatus.completed => (
        HexaLevelBubbleState.done,
        switch (level.stars) {
          null => texts.levelCompleted(number),
          final stars => texts.levelCompletedWithStars(
            number,
            stars,
            LevelSummary.maxStars,
          ),
        },
      ),
    };
    return HexaLevelBubble(
      key: LevelSelectKeys.level(level.level.id),
      level: number,
      state: state,
      label: label,
      selected: level == selected,
      onTap: () => onTap(level),
    );
  }
}

/// A vertical scroll that starts at the bottom, [initialOffset] above it.
final class _ScrollFromBottom extends StatefulWidget {
  const _ScrollFromBottom({required this.initialOffset, required this.child});

  /// How far above the bottom it opens; more than there is opens at the top.
  final double initialOffset;

  final Widget child;

  @override
  State<_ScrollFromBottom> createState() => _ScrollFromBottomState();
}

final class _ScrollFromBottomState extends State<_ScrollFromBottom> {
  late final _controller = ScrollController(
    initialScrollOffset: widget.initialOffset,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: LevelSelectKeys.path,
    controller: _controller,
    reverse: true,
    physics: const ClampingScrollPhysics(),
    padding: const EdgeInsets.symmetric(vertical: HexaSpacing.s24),
    child: Center(child: widget.child),
  );
}

/// The dots that join the centers of the levels, under their bubbles.
final class _DotsPainter extends CustomPainter {
  const _DotsPainter({required this.centers, required this.color});

  final List<Offset> centers;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var index = 1; index < centers.length; index++) {
      final from = centers[index - 1];
      final side = centers[index] - from;
      final dots = side.distance ~/ AppSizes.levelDotGap;
      for (var dot = 0; dot <= dots; dot++) {
        canvas.drawCircle(
          from + side * (dot / dots),
          AppSizes.levelDotRadius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.centers != centers;
}
