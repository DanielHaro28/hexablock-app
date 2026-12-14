import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/avatar/avatar_cubit.dart';
import '../../../../adapters/presentation/cosmetic/cosmetic_state.dart';
import '../../../../adapters/presentation/home/home_cubit.dart';
import '../../../../adapters/presentation/home/home_state.dart';
import '../../../../adapters/presentation/wallet/wallet_cubit.dart';
import '../../../../adapters/presentation/wallet/wallet_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/avatar_drawings.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/grouped_number.dart';
import '../../components/hexa_abi.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_jar_counter.dart';
import '../../components/hexa_menu.dart';
import '../../components/hexa_notice_banner.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_stat_chip.dart';
import '../../components/hexa_top_bar.dart';
import '../../components/hexa_variant_card.dart';
import '../../navigation/app_navigator.dart';
import '../../navigation/app_route.dart';
import '../../sync/session_expired_notice.dart';
import '../../without_saving.dart';
import 'home_game.dart';
import 'home_keys.dart';

/// The home screen (NAV-01): the player's avatar beside the suite's name
/// (D-296), settings and one card per game of the catalog. A card with a saved game continues it, and offers a
/// new one in its menu (DIS-11). Otherwise a game without levels opens a
/// new game and one with levels opens its level selection (RN-COM-02). Under
/// the cards, a button opens the leaderboard (NAV-07); the account is reached
/// from the settings (D-154). Under the top bar, the jar counter shows the
/// honey of the active profile (RN-ECO-40).
///
/// It reads the footers from the [HomeCubit], the avatar from the
/// [AvatarCubit] and the counter from the [WalletCubit] in its context, and reads both again when the player comes
/// back, since a game may leave a new record or
/// be left unfinished. If the saved game it offered could not be opened, it
/// says so until the player opens another screen (D-222).
class HomeScreen extends StatefulWidget {
  /// The home screen of [games], moving with [navigator].
  const HomeScreen({required this.games, required this.navigator, super.key});

  /// The games, in the order of their cards.
  final List<HomeGame> games;

  /// Opens the other screens.
  final AppNavigator navigator;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

final class _HomeScreenState extends State<HomeScreen> {
  bool _unreadableSave = false;

  @override
  void initState() {
    super.initState();
    // The counter is one for the whole app: this home reads it again.
    context.read<WalletCubit>().load();
  }

  Future<void> _open(BuildContext context, AppRoute route) async {
    // A second tap before the transition ends would open a second screen,
    // and Back would return to the first one instead of the home.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final cubit = context.read<HomeCubit>();
    final wallet = context.read<WalletCubit>();
    setState(() => _unreadableSave = false);
    final result = await widget.navigator.push(context, route);
    if (!cubit.isClosed) await cubit.load();
    // A game, the shop or a sign-in may have changed the honey.
    if (!wallet.isClosed) await wallet.load();
    // The notice comes with the cards read again, so it never shows beside a
    // card that still offers to continue that game (D-222).
    if (result == RouteResult.savedGameUnreadable &&
        context.mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      setState(() => _unreadableSave = true);
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeCubit, HomeState>(
    builder: (context, state) => BlocBuilder<WalletCubit, WalletState>(
      builder: (context, wallet) => BlocBuilder<AvatarCubit, CosmeticState>(
        builder: (context, avatar) =>
            _view(context, state, wallet, avatar.choice.selected),
      ),
    ),
  );

  Widget _view(
    BuildContext context,
    HomeState state,
    WalletState wallet,
    ShopItem? avatar,
  ) => HomeView(
    games: widget.games,
    state: state,
    wallet: wallet,
    avatar: avatar,
    showsUnreadableSave: _unreadableSave,
    onSettings: () => _open(context, const SettingsRoute()),
    onLeaderboard: () => _open(context, const LeaderboardRoute()),
    onShop: () => _open(context, const ShopRoute()),
    onSignIn: () => _open(context, const AccountRoute()),
    onPlay: (game) => _open(
      context,
      game.byLevels ? LevelSelectRoute(game.gameId) : GameRoute(game.gameId),
    ),
    // The saved game comes back paused (RN-COM-34).
    onContinue: (game) => _open(context, GameRoute(game.gameId, resume: true)),
  );
}

/// What the home screen draws for a [state]: separate from [HomeScreen] so
/// each state can be shown and tested on its own.
class HomeView extends StatelessWidget {
  /// The home screen of [games] in [state].
  const HomeView({
    required this.games,
    required this.state,
    required this.onSettings,
    required this.onLeaderboard,
    required this.onShop,
    required this.onPlay,
    required this.onContinue,
    this.wallet = const WalletLoading(),
    this.avatar,
    this.onSignIn,
    this.showsUnreadableSave = false,
    super.key,
  });

  /// The games, in the order of their cards.
  final List<HomeGame> games;

  /// What the footers say.
  final HomeState state;

  /// What the jar counter shows: nothing until the wallet is read.
  final WalletState wallet;

  /// The avatar the player chose (RN-TND-21), or `null` to show Abi.
  final ShopItem? avatar;

  /// Opens the settings.
  final VoidCallback onSettings;

  /// Opens the leaderboard.
  final VoidCallback onLeaderboard;

  /// Opens the shop (TND-01).
  final VoidCallback onShop;

  /// Opens the account screen when the expired-session notice is tapped.
  final VoidCallback? onSignIn;

  /// Starts [game]: a new game, or its level selection.
  final void Function(HomeGame game) onPlay;

  /// Resumes the saved game of [game].
  final void Function(HomeGame game) onContinue;

  /// Whether to say that a saved game could not be opened (D-222).
  final bool showsUnreadableSave;

  static const _noticePadding = EdgeInsets.symmetric(
    horizontal: HexaSpacing.s16,
    vertical: HexaSpacing.s8,
  );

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
              leading: HexaTopBarAction(
                icon: HexaIconName.bag,
                label: texts.homeShop,
                onPressed: onShop,
              ),
              trailing: HexaTopBarAction(
                icon: HexaIconName.settings,
                label: texts.homeSettings,
                onPressed: onSettings,
              ),
            ),
            if (wallet case WalletReady(:final balance, :final isNegative)) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HexaSpacing.s16,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: HexaJarCounter(
                    key: HomeKeys.jarCounter,
                    balance: balance,
                    negative: isNegative,
                  ),
                ),
              ),
              if (isNegative)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HexaSpacing.s16,
                    vertical: HexaSpacing.s8,
                  ),
                  child: Center(
                    // The counter already says it to a screen reader
                    // (RN-ECO-41): it is not heard twice.
                    child: ExcludeSemantics(
                      child: HexaStatChip(
                        key: HomeKeys.negativeBalance,
                        text: texts.walletNegative,
                        color: colors.coral,
                      ),
                    ),
                  ),
                ),
            ],
            SessionExpiredNotice(onSignIn: onSignIn, padding: _noticePadding),
            if (WithoutSaving.of(context))
              Padding(
                padding: _noticePadding,
                child: Semantics(
                  liveRegion: true,
                  child: HexaNoticeBanner(
                    key: HomeKeys.withoutSavingNotice,
                    text: texts.loadErrorNotSaved,
                    borderColor: colors.coral,
                  ),
                ),
              ),
            if (showsUnreadableSave)
              Padding(
                padding: _noticePadding,
                child: Center(
                  child: Semantics(
                    key: HomeKeys.unreadableSave,
                    liveRegion: true,
                    child: HexaStatChip(
                      text: texts.homeUnreadableSave,
                      color: colors.coral,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                key: HomeKeys.scroll,
                padding: const EdgeInsets.fromLTRB(
                  HexaSpacing.s16,
                  0,
                  HexaSpacing.s16,
                  HexaSpacing.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(avatar: avatar),
                    const SizedBox(height: HexaSpacing.s24),
                    Semantics(
                      header: true,
                      child: Text(
                        texts.homeChooseGame,
                        style: HexaTypography.label.copyWith(
                          color: colors.inkSoft,
                        ),
                      ),
                    ),
                    const SizedBox(height: HexaSpacing.s12),
                    _Grid(
                      children: [for (final game in games) _card(texts, game)],
                    ),
                    const SizedBox(height: HexaSpacing.s16),
                    HexaPillButton(
                      key: HomeKeys.leaderboard,
                      text: texts.homeLeaderboard,
                      icon: HexaIconName.trophy,
                      variant: HexaPillVariant.secondary,
                      onPressed: onLeaderboard,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(AppLocalizations texts, HomeGame game) {
    final title = game.titleOf(texts);
    final status = switch (state) {
      HomeReady() && final ready => ready.statusOf(game.gameId),
      HomeLoading() => null,
    };
    final saved = status is HomeSavedGame;
    return HexaVariantCard(
      key: HomeKeys.card(game.gameId),
      title: title,
      description: game.descriptionOf(texts),
      artwork: game.artwork,
      onTap: () {
        // Until the cards are read, a saved game would not be known of, and
        // a tap would replace it with a new one.
        if (state is HomeLoading || status is HomeUnavailableShape) return;
        saved ? onContinue(game) : onPlay(game);
      },
      footer: switch (status) {
        null || HomeUnknownStatus() => null,
        HomeNewGame() => HexaCardNew(texts.homeNew),
        HomeUnavailableShape() => HexaCardMeta(texts.homeShapeUnavailable),
        HomeRecord(:final score) => HexaCardMeta(
          texts.homeRecord(
            groupedNumber(score, texts.homeNumberGroupSeparator),
          ),
        ),
        HomeSavedGame() => HexaCardMeta(
          texts.homeContinue,
          icon: HexaIconName.play,
        ),
      },
      menu: saved
          ? HexaMenu(
              label: texts.homeMoreOptions(title),
              elevated: false,
              align: _isStartColumn(game)
                  ? HexaMenuAlign.start
                  : HexaMenuAlign.end,
              items: [
                HexaMenuItem(
                  label: texts.homeNewGame,
                  icon: HexaIconName.retry,
                  onSelected: () => onPlay(game),
                ),
              ],
            )
          : null,
    );
  }

  /// Cards in the start column open their menu towards the end (Menu.md).
  bool _isStartColumn(HomeGame game) =>
      games.indexOf(game) % _Grid.columns == 0;
}

/// The avatar of the player, or Abi while none is chosen, beside the suite's
/// name and tagline (D-296).
final class _Header extends StatelessWidget {
  const _Header({required this.avatar});

  final ShopItem? avatar;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final drawing = avatarAssets[avatar?.look];
    return Row(
      children: [
        if (drawing == null)
          HexaAbi(
            pose: AbiPose.wave,
            label: texts.homeAbiLabel,
            size: HexaAbi.dialogSize,
          )
        else
          SvgPicture.asset(
            drawing,
            key: HomeKeys.avatar,
            width: HexaAbi.dialogSize,
            height: HexaAbi.dialogSize,
            semanticsLabel: avatar?.name[language] ?? avatar?.name['en'],
          ),
        const SizedBox(width: HexaSpacing.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: _Title(texts.appTitle)),
              const SizedBox(height: HexaSpacing.s8),
              Text(
                texts.homeTagline,
                style: HexaTypography.body.copyWith(
                  color: HexaColors.of(context).inkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The suite's name. Beside the picture there may be no room for a long word
/// at the size of the design, on a narrow phone or with large text: the name
/// then gets smaller, so that no word is split.
final class _Title extends StatelessWidget {
  const _Title(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = DefaultTextStyle.of(context).style
          .merge(HexaTypography.display);
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      var widest = 0.0;
      for (final word in name.split(' ')) {
        painter
          ..text = TextSpan(text: word, style: style)
          ..layout();
        if (painter.width > widest) widest = painter.width;
      }
      painter.dispose();
      // A hair under the exact ratio, for the rounding of the layout.
      final fit = widest > constraints.maxWidth
          ? constraints.maxWidth / widest * 0.98
          : 1.0;
      return Text(
        name,
        key: HomeKeys.title,
        style: style.copyWith(fontSize: HexaTypography.display.fontSize! * fit),
      );
    },
  );
}

/// Two columns of cards; the cards of a row share the tallest height, so a
/// longer text in English grows the whole row and never cuts it.
final class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  /// The cards of a row: two at every width from 360 (README, «Tamaños de
  /// pantalla»).
  static const columns = 2;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var row = 0; row < children.length; row += columns) ...[
        if (row > 0) const SizedBox(height: HexaSpacing.s8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[row]),
              const SizedBox(width: HexaSpacing.s8),
              Expanded(
                child: row + 1 < children.length
                    ? children[row + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
