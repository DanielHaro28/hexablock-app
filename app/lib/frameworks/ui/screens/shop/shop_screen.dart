import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/shop/shop_cubit.dart';
import '../../../../adapters/presentation/shop/shop_state.dart';
import '../../../../adapters/presentation/theme/theme_cubit.dart';
import '../../../../adapters/presentation/theme/theme_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_radii.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/grouped_number.dart';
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
  /// With [themesOn], a bought theme can be used from here and a
  /// [ThemeCubit] must be above the screen (RN-TND-12, 20).
  const ShopScreen({
    required this.onBack,
    this.canSpend = true,
    this.themesOn = false,
    super.key,
  });

  /// Whether a bought theme can be chosen here.
  final bool themesOn;

  /// Leaves the screen.
  final VoidCallback onBack;

  /// Whether the spend can be written: it cannot when playing without
  /// saving (RN-ECO-37).
  final bool canSpend;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShopCubit>();
    return BlocBuilder<ShopCubit, ShopState>(
      builder: (context, state) {
        ShopView view(
          String? inUse,
          void Function(String id)? onUse, {
          bool failed = false,
        }) => ShopView(
          state: state,
          canSpend: canSpend,
          onBuy: cubit.buy,
          onBack: onBack,
          onRetry: cubit.load,
          themeInUse: inUse,
          onUseTheme: onUse,
          themeFailed: failed,
        );
        if (!themesOn) return view(null, null);
        return BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, theme) => view(
            theme.choice.selected?.id,
            context.read<ThemeCubit>().choose,
            failed: theme.failed,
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
    this.themeInUse,
    this.onUseTheme,
    this.themeFailed = false,
    super.key,
  });

  /// The `id` of the theme in use, or `null` for the default one.
  final String? themeInUse;

  /// Plays with the theme of this `id`; `null` disables «Use».
  final void Function(String id)? onUseTheme;

  /// Whether the last «Use» could not be kept.
  final bool themeFailed;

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
                  themeInUse: themeInUse,
                  onUseTheme: onUseTheme,
                  themeFailed: themeFailed,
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

final class _Items extends StatelessWidget {
  const _Items({
    required this.ready,
    required this.canSpend,
    required this.onBuy,
    required this.themeInUse,
    required this.onUseTheme,
    required this.themeFailed,
  });

  final ShopReady ready;
  final bool canSpend;
  final void Function(String id) onBuy;
  final String? themeInUse;
  final void Function(String id)? onUseTheme;
  final bool themeFailed;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final notice = themeFailed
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HexaSpacing.s16,
        0,
        HexaSpacing.s16,
        HexaSpacing.s24,
      ),
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: HexaJarCounter(
            key: ShopKeys.jarCounter,
            balance: ready.balance,
            negative: ready.balance < 0,
          ),
        ),
        if (notice != null) ...[
          const SizedBox(height: HexaSpacing.s12),
          Semantics(
            liveRegion: true,
            child: HexaNoticeBanner(
              key: ShopKeys.notice,
              text: notice,
              borderColor: colors.coral,
            ),
          ),
        ],
        const SizedBox(height: HexaSpacing.s12),
        for (final entry in ready.entries) ...[
          _Row(
            entry: entry,
            enabled: canSpend && entry.affordable,
            onBuy: onBuy,
            inUse: entry.item.id == themeInUse,
            onUse: entry.item.kind == ShopItemKind.theme ? onUseTheme : null,
          ),
          const SizedBox(height: HexaSpacing.s8),
        ],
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
  final void Function(String id)? onUse;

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
                      Text(price, style: HexaTypography.numberSm),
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
              (true, final use?) when !inUse => () => use(item.id),
              _ => null,
            },
          ),
        ],
      ),
    );
  }
}
