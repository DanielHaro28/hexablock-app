import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../../theme/ink_mapper.dart';
import '../board/board_geometry.dart';
import '../board/board_surface.dart';
import 'merge_keys.dart';

/// The modifiers of Hexa Merge drawn over the board (RN-HM-101 to 103,
/// RN-MOD-04, T-35).
final class MergeModifiersLayer extends StatelessWidget {
  const MergeModifiersLayer({
    required this.extra,
    required this.boardSurface,
    required this.geometry,
    required this.board,
    super.key,
  });

  static const stoneAsset = 'assets/modifiers/stone.svg';
  static const asleepAsset = 'assets/modifiers/asleep.svg';
  static const flowerAsset = 'assets/modifiers/flower.svg';

  static const fill = 0.62;
  static const mark = 0.3;
  static const corner = 0.3;

  final MergeExtraVisual extra;
  final BoardSurface<String, MergeTileVisual> boardSurface;
  final BoardGeometry<String> geometry;
  final Widget board;

  @override
  Widget build(BuildContext context) {
    final flower = extra.flower;
    return Stack(
      children: [
        board,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final cell in extra.stones)
                    _icon(cell, stoneAsset, MergeKeys.stone(cell), fill),
                  if (flower != null)
                    boardSurface.cell(flower) == null
                        ? _icon(
                            flower,
                            flowerAsset,
                            MergeKeys.flower(flower),
                            fill,
                          )
                        : _icon(
                            flower,
                            flowerAsset,
                            MergeKeys.flower(flower),
                            mark,
                            offset: const Offset(-corner, corner),
                          ),
                  for (final cell in extra.asleep.keys)
                    _icon(
                      cell,
                      asleepAsset,
                      MergeKeys.asleep(cell),
                      mark,
                      offset: const Offset(corner, -corner),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _icon(
    String cell,
    String asset,
    Key key,
    double share, {
    Offset offset = Offset.zero,
  }) {
    final bounds = geometry.outlineOf(cell).getBounds();
    final size = bounds.height * share;
    final center = bounds.center + offset * bounds.height;
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size,
      child: Builder(
        builder: (context) => SvgPicture.asset(
          asset,
          key: key,
          colorMapper: inkMapperOf(context),
        ),
      ),
    );
  }
}

/// The line under the markers of Hexa Merge that says which modifiers are
/// on the board, with their icons (RN-HM-101 to 103, RN-MOD-04, T-35).
final class MergeModifiersStatus extends StatelessWidget {
  const MergeModifiersStatus({
    required this.extra,
    required this.flowerMultiplier,
    super.key,
  });

  static const iconSize = 20.0;

  final MergeExtraVisual extra;
  final int flowerMultiplier;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final items = [
      if (extra.stones.isNotEmpty)
        (
          MergeModifiersLayer.stoneAsset,
          texts.mergeStones(extra.stones.length),
        ),
      if (extra.asleep.isNotEmpty)
        (
          MergeModifiersLayer.asleepAsset,
          texts.mergeTilesAsleep(extra.asleep.length),
        ),
      if (extra.flower != null)
        (MergeModifiersLayer.flowerAsset, texts.mergeFlower(flowerMultiplier)),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HexaColors.of(context).surface,
          borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
          border: Border.all(
            color: HexaColors.of(context).gameMerge,
            width: HexaBorders.chip,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HexaSpacing.s16,
            vertical: HexaSpacing.s8,
          ),
          child: Semantics(
            key: MergeKeys.modifiers,
            container: true,
            label: items.map((item) => item.$2).join(', '),
            child: ExcludeSemantics(
              child: Wrap(
                spacing: HexaSpacing.s16,
                runSpacing: HexaSpacing.s8,
                children: [
                  for (final (asset, text) in items)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          asset,
                          width: iconSize,
                          height: iconSize,
                          colorMapper: inkMapperOf(context),
                        ),
                        const SizedBox(width: HexaSpacing.s4),
                        Text(text, style: HexaTypography.bodyStrong),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
