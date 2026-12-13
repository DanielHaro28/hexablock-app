import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../../theme/ink_mapper.dart';
import 'component_keys.dart';
import 'grouped_number.dart';
import 'hexa_icon.dart';
import 'hexa_jar_counter.dart';
import 'hexa_quiet_link.dart';
import 'hexa_tappable.dart';

/// One power as the bar draws it. The presenter says whether it can be used:
/// the bar holds no rules.
final class PowerChoice {
  /// The power [id], named [name] in the player's language.
  const PowerChoice({
    required this.id,
    required this.name,
    required this.units,
    required this.price,
    required this.available,
    this.blocked = false,
  });

  /// Its catalog id, which also names its drawing.
  final String id;

  /// Its name.
  final String name;

  /// The units in the inventory.
  final int units;

  /// What a use costs in jars without inventory.
  final int price;

  /// Whether the inventory or the honey pays for a use (RN-POD-11).
  final bool available;

  /// Whether nothing can be spent at all (RN-ECO-37), which is what a screen
  /// reader then says instead of the price.
  final bool blocked;
}

/// The bar of the powers of a game (RN-POD-40): each button shows the units
/// of the inventory or, without any, the price, and under the buttons the
/// uses left in the game.
///
/// A marked power ([selectedId]) shows its [instruction] and tapping it
/// again asks for it once more, which the screen reads as cancelling
/// (RN-POD-41). Without uses left every button is disabled and the bar says
/// why (RN-POD-10); with a power that cannot be paid it offers the shop
/// (RN-POD-11). With a [balance] it shows the jar counter (RN-ECO-40, 41).
///
/// It knows no variant: a game with other powers gives other [powers].
final class HexaPowerBar extends StatelessWidget {
  /// A bar of [powers] with [usesLeft] of [maxUses].
  const HexaPowerBar({
    required this.powers,
    required this.usesLeft,
    required this.maxUses,
    required this.onPower,
    this.balance,
    this.selectedId,
    this.instruction,
    this.onShop,
    this.compact = false,
    super.key,
  });

  /// Whether the bar takes a single row, without the names on screen, for a
  /// phone too short for the whole bar (RNF-51). A screen reader still says
  /// them.
  final bool compact;

  /// The powers, in the order of the variant.
  final List<PowerChoice> powers;

  /// The uses left in this game.
  final int usesLeft;

  /// The uses a game allows.
  final int maxUses;

  /// What tapping a power does.
  final ValueChanged<String> onPower;

  /// The jars of the profile, or `null` to draw no counter.
  final int? balance;

  /// The power that waits for its target, or `null`.
  final String? selectedId;

  /// What to tap next for [selectedId].
  final String? instruction;

  /// Opens the shop, or `null` if it cannot be opened from here.
  final VoidCallback? onShop;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final spent = usesLeft <= 0;
    final missing = !spent && powers.any((power) => !power.available);
    final buttons = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(HexaSpacing.s8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final power in powers)
              Expanded(
                child: _PowerButton(
                  power: power,
                  compact: compact,
                  selected: power.id == selectedId,
                  onTap: !spent && power.available
                      ? () => onPower(power.id)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
    final counter = switch (balance) {
      final balance? => HexaJarCounter(balance: balance, negative: balance < 0),
      null => null,
    };
    final uses = Text(
      spent ? texts.powerLimitReached(maxUses) : texts.powerUsesLeft(usesLeft),
      textAlign: TextAlign.center,
      style: HexaTypography.label.copyWith(color: colors.inkSoft),
    );
    final shop = switch (onShop) {
      final onShop? when missing => HexaQuietLink(
        key: ComponentKeys.powerShop,
        text: texts.powerShopLink,
        onTap: onShop,
      ),
      _ => null,
    };
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: texts.powerBarLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (instruction case final instruction?) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                instruction,
                textAlign: TextAlign.center,
                style: HexaTypography.bodyStrong,
              ),
            ),
            const SizedBox(height: HexaSpacing.s8),
          ],
          if (compact)
            Row(
              children: [
                Expanded(flex: 3, child: buttons),
                const SizedBox(width: HexaSpacing.s8),
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [?counter, uses, ?shop],
                  ),
                ),
              ],
            )
          else ...[
            buttons,
            const SizedBox(height: HexaSpacing.s8),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: HexaSpacing.s12,
              runSpacing: HexaSpacing.s4,
              children: [?counter, uses],
            ),
            ?shop,
          ],
        ],
      ),
    );
  }
}

/// A round button with the drawing of a power and, when the inventory has
/// it, its units on a badge; under it, its name and, when it does not, its
/// price (RN-POD-40).
final class _PowerButton extends StatelessWidget {
  const _PowerButton({
    required this.power,
    required this.selected,
    required this.onTap,
    required this.compact,
  });

  final bool compact;

  double get _diameter => compact ? HexaSizes.touch : HexaSpacing.s64;

  final PowerChoice power;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final price = groupedNumber(power.price, texts.homeNumberGroupSeparator);
    return Column(
      children: [
        HexaTappable(
          selected: selected,
          key: ComponentKeys.powerButton(power.id),
          onTap: onTap,
          borderRadius: BorderRadius.circular(_diameter / 2),
          color: colors.bg,
          label: switch (power) {
            PowerChoice(blocked: true) => texts.powerBlockedSpoken(power.name),
            PowerChoice(units: > 0) => texts.powerUnitsSpoken(
              power.name,
              power.units,
            ),
            PowerChoice(available: true) => texts.powerPriceSpoken(
              power.name,
              price,
            ),
            _ => texts.powerUnavailableSpoken(power.name, price),
          },
          child: ExcludeSemantics(child: _face(context, colors)),
        ),
        const SizedBox(height: HexaSpacing.s4),
        ExcludeSemantics(
          child: Column(
            children: [
              if (!compact)
                Text(
                  power.name,
                  textAlign: TextAlign.center,
                  style: HexaTypography.label,
                ),
              if (power.units <= 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HexaIcon(HexaIconName.jar, size: HexaSizes.chipIcon),
                    const SizedBox(width: HexaSpacing.s4),
                    Text(
                      price,
                      style: HexaTypography.label.copyWith(
                        color: colors.inkSoft,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _face(BuildContext context, HexaColors colors) => SizedBox.square(
    dimension: _diameter,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: CircleBorder(
          side: selected
              ? BorderSide(color: colors.coral, width: HexaBorders.board)
              : BorderSide.none,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SvgPicture(
            SvgAssetLoader(
              'assets/powers/${power.id}.svg',
              colorMapper: inkMapperOf(context),
            ),
            width: compact ? HexaSpacing.s32 : HexaSpacing.s32 + HexaSpacing.s8,
            height: compact
                ? HexaSpacing.s32
                : HexaSpacing.s32 + HexaSpacing.s8,
            excludeFromSemantics: true,
          ),
          if (power.units > 0)
            PositionedDirectional(
              top: -HexaSpacing.s4,
              end: -HexaSpacing.s4,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: colors.coral,
                  shape: const StadiumBorder(),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: HexaSizes.badge,
                    minHeight: HexaSizes.badge,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: HexaSpacing.s4,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        '${power.units}',
                        style: HexaTypography.label,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
