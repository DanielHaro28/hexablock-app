import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../../theme/ink_mapper.dart';
import '../board/board_geometry.dart';

/// Topology-aware board marks and screen-reader labels for RN-MOD-04.
final class LinesModifiersLayer<C extends Coord> extends StatelessWidget {
  const LinesModifiersLayer({
    required this.state,
    required this.geometry,
    required this.board,
    super.key,
  });

  final LinesState<C> state;
  final BoardGeometry<C> geometry;
  final Widget board;

  @override
  Widget build(BuildContext context) {
    if (state.flowers.isEmpty && state.wax.isEmpty && state.ice.isEmpty) {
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
                for (final cell in state.wax)
                  _icon(cell, LinesModifier.wax, texts.linesModifierWax, 0.68),
                for (final cell in state.ice)
                  _icon(cell, LinesModifier.ice, texts.linesModifierIce, 0.68),
                for (final cell in state.flowers)
                  state.isOccupied(cell)
                      ? _icon(
                          cell,
                          LinesModifier.flower,
                          texts.linesModifierFlower,
                          0.35,
                          offset: const Offset(-0.18, 0.18),
                        )
                      : _icon(
                          cell,
                          LinesModifier.flower,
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
    C cell,
    LinesModifier modifier,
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

  final List<(LinesModifier, bool)> changes;

  @override
  Widget build(BuildContext context) {
    if (changes.isEmpty) return const SizedBox.shrink();
    final texts = AppLocalizations.of(context);
    final notice = changes
        .map(
          (change) => switch (change) {
            (LinesModifier.flower, true) => texts.linesModifierFlowerAppeared,
            (LinesModifier.wax, true) => texts.linesModifierWaxAppeared,
            (LinesModifier.ice, true) => texts.linesModifierIceAppeared,
            (LinesModifier.flower, false) => texts.linesModifierFlowerRemoved,
            (LinesModifier.wax, false) => texts.linesModifierWaxRemoved,
            (LinesModifier.ice, false) => texts.linesModifierIceRemoved,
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
