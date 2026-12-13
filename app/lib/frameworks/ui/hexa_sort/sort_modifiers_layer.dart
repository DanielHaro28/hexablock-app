import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../../theme/ink_mapper.dart';
import '../board/board_geometry.dart';
import '../board/board_surface.dart';

/// Draws the level's modifiers and the notice of the current cascade step
/// (T-35).
final class SortModifiersLayer extends StatelessWidget {
  const SortModifiersLayer({
    required this.geometry,
    required this.board,
    required this.stacks,
    required this.wasps,
    required this.covered,
    required this.honeyCells,
    this.notice,
    super.key,
  });

  static const _waspAsset = 'assets/modifiers/wasp.svg';
  static const _coveredAsset = 'assets/modifiers/covered-comb.svg';
  static const _honeyAsset = 'assets/modifiers/flower.svg';

  static const _countdownSize = .9;
  static const _honeyCenterSize = .68;
  static const _honeyCornerSize = .4;
  static const _honeyCorner = Offset(-.33, .22);
  static const _waspCorner = Offset(.29, -.44);

  final BoardGeometry<String> geometry;
  final Widget board;
  final BoardSurface<String, SortStackVisual> stacks;
  final Map<String, int> wasps;
  final Map<String, int> covered;
  final Set<String> honeyCells;
  final SortCountdownChangedVisual? notice;

  @override
  Widget build(BuildContext context) {
    if (wasps.isEmpty &&
        covered.isEmpty &&
        honeyCells.isEmpty &&
        notice == null) {
      return board;
    }
    final texts = AppLocalizations.of(context);
    return Stack(
      children: [
        board,
        Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final cell in honeyCells)
                  _marker(
                    context,
                    cell,
                    _honeyAsset,
                    texts.sortHoneyCell,
                    offset: stacks.cell(cell) == null
                        ? Offset.zero
                        : _honeyCorner,
                    share: stacks.cell(cell) == null
                        ? _honeyCenterSize
                        : _honeyCornerSize,
                  ),
                for (final MapEntry(key: cell, value: remaining)
                    in covered.entries)
                  _marker(
                    context,
                    cell,
                    _coveredAsset,
                    texts.sortCoveredRemaining(remaining),
                    remaining: remaining,
                  ),
                for (final MapEntry(key: cell, value: remaining)
                    in wasps.entries)
                  _marker(
                    context,
                    cell,
                    _waspAsset,
                    texts.sortWaspRemaining(remaining),
                    remaining: remaining,
                    offset: _waspCorner,
                  ),
                if (notice case final change?)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Semantics(
                      liveRegion: true,
                      child: DecoratedBox(
                        decoration: _labelDecoration(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: HexaSpacing.s12,
                            vertical: HexaSpacing.s4,
                          ),
                          child: Text(switch ((change.kind, change.remaining)) {
                            (SortCountdownKindVisual.wasp, 0) =>
                              texts.sortWaspLeft,
                            (SortCountdownKindVisual.wasp, final n) =>
                              texts.sortWaspRemaining(n),
                            (SortCountdownKindVisual.coveredComb, 0) =>
                              texts.sortCombOpened,
                            (SortCountdownKindVisual.coveredComb, final n) =>
                              texts.sortCoveredRemaining(n),
                          }, style: HexaTypography.bodyStrong),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _marker(
    BuildContext context,
    String cell,
    String asset,
    String label, {
    Offset offset = Offset.zero,
    double share = _countdownSize,
    int? remaining,
  }) {
    final bounds = geometry.outlineOf(cell).getBounds();
    final size = bounds.height * share;
    final center = bounds.center + offset * bounds.height;
    return Positioned(
      key: ValueKey((asset, cell)),
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size,
      child: Semantics(
        label: label,
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              SvgPicture.asset(asset, colorMapper: inkMapperOf(context)),
              if (remaining != null)
                Align(
                  alignment: Alignment.bottomRight,
                  child: DecoratedBox(
                    decoration: _labelDecoration(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: HexaSpacing.s4,
                      ),
                      child: Text(
                        '$remaining',
                        style: HexaTypography.bodyStrong,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _labelDecoration(BuildContext context) => BoxDecoration(
    color: HexaColors.of(context).surface,
    borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
  );
}
