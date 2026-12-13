import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../../theme/ink_mapper.dart';
import '../board/board_geometry.dart';
import 'merge_keys.dart';

/// The modifiers of Hexa Merge drawn over the board (RN-HM-101 to 103,
/// RN-MOD-04), with the icons of `assets/modifiers/` from the prototype of
/// powers and honey: a stone fills its cell; a tile asleep has a lilac mark
/// in its corner; and the flower fills its cell while it is empty, and is a
/// mark in the corner of the tile that sits on it.
///
/// It only draws: it takes no touch, so the swipes reach the board, and a
/// screen reader skips it, because the line under the markers says the
/// same in words ([MergeModifiersStatus]).
final class MergeModifiersLayer<C extends Coord> extends StatelessWidget {
  /// The modifiers of [state] over [board], placed with [geometry].
  const MergeModifiersLayer({
    required this.state,
    required this.geometry,
    required this.board,
    super.key,
  });

  /// The icon of a stone.
  static const stoneAsset = 'assets/modifiers/stone.svg';

  /// The mark of a tile asleep.
  static const asleepAsset = 'assets/modifiers/asleep.svg';

  /// The icon of the flower.
  static const flowerAsset = 'assets/modifiers/flower.svg';

  /// The size of an icon that fills its cell, as a share of its height.
  static const fill = 0.62;

  /// The size of a mark in the corner of a tile, as a share of its height.
  static const mark = 0.3;

  /// Where a mark goes from the center of its tile, as a share of its
  /// height: up and to the end for a tile asleep, down and to the start
  /// for the flower under a tile.
  static const corner = 0.3;

  /// The game whose modifiers are drawn.
  final MergeState<C> state;

  /// Where each cell is.
  final BoardGeometry<C> geometry;

  /// The board drawn under the modifiers.
  final Widget board;

  @override
  Widget build(BuildContext context) {
    final flower = state.flower;
    return Stack(
      children: [
        board,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final cell in state.stones)
                    _icon(cell, stoneAsset, MergeKeys.stone(cell), fill),
                  if (flower != null)
                    state.board.cell(flower) == null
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
                  for (final cell in state.asleep.keys)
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

  /// The icon [asset] on [cell], [share] of its height, moved by [offset]
  /// (in shares of its height) from its center.
  Widget _icon(
    C cell,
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
/// on the board, with their icons (RN-HM-101 to 103, RN-MOD-04): the
/// notice of a modifier that appears, and what a screen reader reads about
/// them, since [MergeModifiersLayer] only draws. It is empty while the
/// board has none.
final class MergeModifiersStatus<C extends Coord> extends StatelessWidget {
  /// The modifiers of [state], played with [modifiers].
  const MergeModifiersStatus({
    required this.state,
    required this.modifiers,
    super.key,
  });

  /// The size of an icon of the line.
  static const iconSize = 20.0;

  /// The game whose modifiers are listed.
  final MergeState<C> state;

  /// The modifiers of the game, which say how many times its points a merge
  /// on the flower scores (RN-HM-103).
  final MergeModifiers modifiers;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final items = [
      if (state.stones.isNotEmpty)
        (
          MergeModifiersLayer.stoneAsset,
          texts.mergeStones(state.stones.length),
        ),
      if (state.asleep.isNotEmpty)
        (
          MergeModifiersLayer.asleepAsset,
          texts.mergeTilesAsleep(state.asleep.length),
        ),
      if (state.flower != null)
        (
          MergeModifiersLayer.flowerAsset,
          texts.mergeFlower(modifiers.flowerMultiplier),
        ),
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
