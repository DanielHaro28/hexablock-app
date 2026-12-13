import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../../theme/ink_mapper.dart';
import '../board/board_geometry.dart';
import '../board/board_surface.dart';

/// Topology-aware board marks and screen-reader labels for RN-MOD-04 (T-35).
final class LinesModifiersLayer extends StatelessWidget {
  const LinesModifiersLayer({
    required this.extra,
    required this.boardSurface,
    required this.geometry,
    required this.board,
    super.key,
  });

  final LinesExtraVisual extra;
  final BoardSurface<String, LinesColorVisual> boardSurface;
  final BoardGeometry<String> geometry;
  final Widget board;

  @override
  Widget build(BuildContext context) {
    if (extra.flowers.isEmpty && extra.wax.isEmpty && extra.ice.isEmpty) {
      return board;
    }
    final texts = AppLocalizations.of(context);
    return Stack(
      children: [
        board,
        Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                for (final cell in extra.wax)
                  _icon(
                    cell,
                    LinesModifierVisual.wax,
                    texts.linesModifierWax,
                    0.68,
                  ),
                for (final cell in extra.ice)
                  _icon(
                    cell,
                    LinesModifierVisual.ice,
                    texts.linesModifierIce,
                    0.68,
                  ),
                for (final cell in extra.flowers)
                  (boardSurface.cell(cell) != null || extra.wax.contains(cell))
                      ? _icon(
                          cell,
                          LinesModifierVisual.flower,
                          texts.linesModifierFlower,
                          0.35,
                          offset: const Offset(-0.18, 0.18),
                        )
                      : _icon(
                          cell,
                          LinesModifierVisual.flower,
                          texts.linesModifierFlower,
                          0.6,
                        ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _icon(
    String cell,
    LinesModifierVisual modifier,
    String label,
    double share, {
    Offset offset = Offset.zero,
  }) {
    final bounds = geometry.outlineOf(cell).getBounds();
    final diameter = bounds.shortestSide;
    final size = diameter * share;
    final center = geometry.centerOf(cell) + offset * diameter;
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size,
      child: Builder(
        builder: (context) => SvgPicture.asset(
          'assets/modifiers/${modifier.name}.svg',
          key: ValueKey((modifier, cell)),
          semanticsLabel: label,
          colorMapper: inkMapperOf(context),
        ),
      ),
    );
  }
}

/// Changes in the last turn, read aloud as they happen.
final class LinesModifierNotice extends StatelessWidget {
  const LinesModifierNotice({required this.changes, super.key});

  final List<LinesModifierChangeVisual> changes;

  @override
  Widget build(BuildContext context) {
    if (changes.isEmpty) return const SizedBox.shrink();
    final texts = AppLocalizations.of(context);
    final notice = changes
        .map(
          (change) => switch ((change.modifier, change.appeared)) {
            (LinesModifierVisual.flower, true) =>
              texts.linesModifierFlowerAppeared,
            (LinesModifierVisual.wax, true) => texts.linesModifierWaxAppeared,
            (LinesModifierVisual.ice, true) => texts.linesModifierIceAppeared,
            (LinesModifierVisual.flower, false) =>
              texts.linesModifierFlowerRemoved,
            (LinesModifierVisual.wax, false) => texts.linesModifierWaxRemoved,
            (LinesModifierVisual.ice, false) => texts.linesModifierIceRemoved,
          },
        )
        .join(' ');
    return Padding(
      padding: const EdgeInsets.only(top: HexaSpacing.s8),
      child: Semantics(
        liveRegion: true,
        child: Text(
          notice,
          style: HexaTypography.body.copyWith(
            color: HexaColors.of(context).ink,
          ),
        ),
      ),
    );
  }
}
