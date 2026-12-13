import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/avatar/avatar_cubit.dart';
import '../../../../adapters/presentation/cosmetic/cosmetic_state.dart';
import '../../../../adapters/presentation/shop/shop_cubit.dart';
import '../../../../adapters/presentation/shop/shop_state.dart';
import '../../../../adapters/presentation/theme/theme_cubit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/avatar_drawings.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_radii.dart';
import '../../../theme/hexa_typography.dart';
import '../../../theme/ink_mapper.dart';
import '../../components/grouped_number.dart';
import '../../components/hexa_choice_chips.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_jar_counter.dart';
import '../../components/hexa_notice_banner.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_top_bar.dart';
import 'shop_keys.dart';

/// The shop (TND-01, RN-TND-01, 02): reads the [ShopCubit] in its context
/// and shows what [ShopView] draws. A purchase is asked of the presenter,
/// which holds the rules.
class ShopScreen extends StatelessWidget {
  /// The shop. With [canSpend] false, nothing can be bought (RN-ECO-37).
  /// With [cosmeticsOn], a bought theme or avatar can be used from here, and
  /// a [ThemeCubit] and an [AvatarCubit] must be above the screen
  /// (RN-TND-12, 20, 21).
  const ShopScreen({
    required this.onBack,
    this.canSpend = true,
    this.cosmeticsOn = false,
    super.key,
  });

  /// Leaves the screen.
  final VoidCallback onBack;

  /// Whether the spend can be written: it cannot when playing without
  /// saving (RN-ECO-37).
  final bool canSpend;

  /// Whether a bought theme or avatar can be chosen here.
  final bool cosmeticsOn;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShopCubit>();
    return BlocBuilder<ShopCubit, ShopState>(
      builder: (context, state) {
        ShopView view({
          Set<String> inUse = const {},
          void Function(ShopItem item)? onUse,
          bool useFailed = false,
        }) => ShopView(
          state: state,
          canSpend: canSpend,
          onBuy: cubit.buy,
          onBack: onBack,
          onRetry: cubit.load,
          inUse: inUse,
          onUse: onUse,
          useFailed: useFailed,
        );
        if (!cosmeticsOn) return view();
        return BlocBuilder<ThemeCubit, CosmeticState>(
          builder: (context, theme) => BlocBuilder<AvatarCubit, CosmeticState>(
            builder: (context, avatar) => view(
              inUse: {?theme.choice.selected?.id, ?avatar.choice.selected?.id},
              onUse: (item) => switch (item.kind) {
                ShopItemKind.theme => context.read<ThemeCubit>().choose(
                  item.id,
                ),
                ShopItemKind.avatar => context.read<AvatarCubit>().choose(
                  item.id,
                ),
                // Powers are spent in a game, not used from here.
                ShopItemKind.power || ShopItemKind.pack => null,
              },
              useFailed: theme.failed || avatar.failed,
            ),
          ),
        );
      },
    );
  }
}

/// What the shop draws for a [state]: separate from [ShopScreen] so each
/// state can be shown and tested on its own.
class ShopView extends StatelessWidget {
  /// The shop in [state].
  const ShopView({
    required this.state,
    required this.canSpend,
    required this.onBuy,
    required this.onBack,
    required this.onRetry,
    this.inUse = const {},
    this.onUse,
    this.useFailed = false,
    super.key,
  });

  /// The `id` of the theme and of the avatar in use.
  final Set<String> inUse;

  /// Uses the theme or the avatar; `null` disables «Use».
  final void Function(ShopItem item)? onUse;

  /// Whether the last «Use» could not be kept.
  final bool useFailed;

  /// What the shop shows.
  final ShopState state;

  /// Whether the spend can be written (RN-ECO-37).
  final bool canSpend;

  /// Buys the item with this `id`.
  final void Function(String id) onBuy;

  /// Leaves the screen.
  final VoidCallback onBack;

  /// Reads the shop again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    return ColoredBox(
      color: colors.bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HexaTopBar(
              title: texts.shopTitle,
              leading: HexaTopBarAction(
                icon: HexaIconName.back,
                label: texts.navigationBack,
                onPressed: onBack,
              ),
            ),
            Expanded(
              child: switch (state) {
                ShopLoading() => const SizedBox.shrink(),
                ShopUnavailable() => _Unavailable(onRetry: onRetry),
                final ShopReady ready => _Items(
                  ready: ready,
                  canSpend: canSpend,
                  onBuy: onBuy,
                  inUse: inUse,
                  onUse: onUse,
                  useFailed: useFailed,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

final class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(texts.shopUnavailable, style: HexaTypography.body),
          const SizedBox(height: HexaSpacing.s16),
          HexaPillButton(
            key: ShopKeys.retry,
            text: texts.retryAction,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// The categories the shop is split into (D-286).
enum ShopCategory {
  /// The powers, one use at a time or in packs.
  powers,

  /// The themes.
  themes,

  /// The avatars.
  avatars;

  /// The category of an item of this [kind].
  static ShopCategory of(ShopItemKind kind) => switch (kind) {
    ShopItemKind.power || ShopItemKind.pack => powers,
    ShopItemKind.theme => themes,
    ShopItemKind.avatar => avatars,
  };
}

final class _Items extends StatefulWidget {
  const _Items({
    required this.ready,
    required this.canSpend,
    required this.onBuy,
    required this.inUse,
    required this.onUse,
    required this.useFailed,
  });

  final ShopReady ready;
  final bool canSpend;
  final void Function(String id) onBuy;
  final Set<String> inUse;
  final void Function(ShopItem item)? onUse;
  final bool useFailed;

  @override
  State<_Items> createState() => _ItemsState();
}

final class _ItemsState extends State<_Items> {
  var _category = ShopCategory.powers;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final ready = widget.ready;
    final canSpend = widget.canSpend;
    final notice = widget.useFailed
        ? texts.settingsSaveFailed
        : !canSpend
        ? texts.shopWithoutSaving
        : switch (ready.rejected) {
            null => null,
            ShopRejection.retired => texts.shopRejectedRetired,
            ShopRejection.unknown => texts.shopRejectedUnknown,
            ShopRejection.alreadyOwned => texts.shopRejectedAlreadyOwned,
            ShopRejection.cannotPay => texts.shopRejectedCannotPay,
            ShopRejection.failed => texts.shopRejectedFailed,
          };
    // The counter and the categories stay in place while the items scroll.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: HexaJarCounter(
                  key: ShopKeys.jarCounter,
                  balance: ready.balance,
                  negative: ready.balance < 0,
                ),
              ),
              const SizedBox(height: HexaSpacing.s12),
              HexaChoiceChips<ShopCategory>(
                key: ShopKeys.categories,
                label: texts.shopCategories,
                wrap: true,
                options: [
                  HexaChoice(
                    value: ShopCategory.powers,
                    label: texts.shopCategoryPowers,
                  ),
                  HexaChoice(
                    value: ShopCategory.themes,
                    label: texts.shopCategoryThemes,
                  ),
                  HexaChoice(
                    value: ShopCategory.avatars,
                    label: texts.shopCategoryAvatars,
                  ),
                ],
                value: _category,
                onChange: (category) => setState(() => _category = category),
              ),
              const SizedBox(height: HexaSpacing.s12),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            // Each category starts at its first item.
            key: ValueKey(_category),
            padding: const EdgeInsets.fromLTRB(
              HexaSpacing.s16,
              0,
              HexaSpacing.s16,
              HexaSpacing.s24,
            ),
            children: [
              if (notice != null) ...[
                Semantics(
                  liveRegion: true,
                  child: HexaNoticeBanner(
                    key: ShopKeys.notice,
                    text: notice,
                    borderColor: colors.coral,
                  ),
                ),
                const SizedBox(height: HexaSpacing.s12),
              ],
              for (final entry in ready.entries)
                if (ShopCategory.of(entry.item.kind) == _category) ...[
                  _Row(
                    entry: entry,
                    enabled: canSpend && entry.affordable,
                    onBuy: widget.onBuy,
                    inUse: widget.inUse.contains(entry.item.id),
                    onUse: widget.onUse,
                  ),
                  const SizedBox(height: HexaSpacing.s8),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

final class _Row extends StatelessWidget {
  const _Row({
    required this.entry,
    required this.enabled,
    required this.onBuy,
    required this.inUse,
    required this.onUse,
  });

  final ShopEntry entry;
  final bool enabled;
  final void Function(String id) onBuy;
  final bool inUse;
  final void Function(ShopItem item)? onUse;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final item = entry.item;
    final language = Localizations.localeOf(context).languageCode;
    final name = item.name[language] ?? item.name['en'] ?? item.id;
    final price = groupedNumber(item.price, texts.homeNumberGroupSeparator);
    return Container(
      key: ShopKeys.item(item.id),
      padding: const EdgeInsets.all(HexaSpacing.s12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
        border: Border.all(color: colors.tileStroke),
      ),
      child: Row(
        children: [
          if (_Thumbnail.assetOf(item) case final asset?) ...[
            _Thumbnail(
              key: ShopKeys.thumbnail(item.id),
              asset: asset,
              inked: item.kind != ShopItemKind.avatar,
            ),
            const SizedBox(width: HexaSpacing.s12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(name, style: HexaTypography.bodyStrong),
                ),
                const SizedBox(height: HexaSpacing.s4),
                Semantics(
                  label: texts.walletJars(price),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HexaIcon(
                        HexaIconName.jar,
                        size: HexaSizes.chipIcon,
                      ),
                      const SizedBox(width: HexaSpacing.s4),
                      Flexible(
                        child: Text(price, style: HexaTypography.numberSm),
                      ),
                    ],
                  ),
                ),
                if (!item.isUnique && entry.units > 0) ...[
                  const SizedBox(height: HexaSpacing.s4),
                  Text(
                    texts.shopUnitsOwned(entry.units),
                    style: HexaTypography.body.copyWith(color: colors.inkSoft),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: HexaSpacing.s12),
          // A theme or an avatar already bought is not sold again
          // (RN-TND-12): it is used from here (RN-TND-20).
          HexaPillButton(
            key: ShopKeys.action(item.id),
            text: !entry.owned
                ? texts.shopBuy
                : inUse
                ? texts.shopInUse
                : texts.shopUse,
            variant: entry.owned
                ? HexaPillVariant.secondary
                : HexaPillVariant.primary,
            onPressed: switch ((entry.owned, onUse)) {
              (false, _) => enabled ? () => onBuy(item.id) : null,
              (true, final use?) when !inUse => () => use(item),
              _ => null,
            },
          ),
        ],
      ),
    );
  }
}

/// The drawing beside an item: the icon of the power of a power or a pack,
/// or the avatar (D-291). A theme has none. It adds nothing to what a screen
/// reader says, since the name is beside it.
final class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.asset, required this.inked, super.key});

  static const _size = 48.0;

  final String asset;

  /// Whether its lines follow the ink of the theme, as the icons do. An
  /// avatar is never recoloured.
  final bool inked;

  static String? assetOf(ShopItem item) => switch (item.kind) {
    ShopItemKind.power ||
    ShopItemKind.pack => 'assets/powers/${item.power}.svg',
    ShopItemKind.avatar => avatarAssets[item.look],
    ShopItemKind.theme => null,
  };

  @override
  Widget build(BuildContext context) => SvgPicture(
    SvgAssetLoader(asset, colorMapper: inked ? inkMapperOf(context) : null),
    width: _size,
    height: _size,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox.square(dimension: _size),
  );
}
