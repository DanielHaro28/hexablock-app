import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/game/game_presenter.dart';
import '../../../adapters/presentation/wallet/wallet_cubit.dart';
import '../../../adapters/presentation/wallet/wallet_state.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../components/failure_text.dart';
import '../components/hexa_power_bar.dart';
import '../without_saving.dart';
import 'rescue_sheet.dart';

/// The name of a power and what to tap once it is marked.
typedef PowerText = ({String name, String instruction});

/// What each power of a variant is called, by its catalog id.
typedef PowerTexts = PowerText Function(AppLocalizations texts, String id);

/// Lets the tray of a variant give its piece to a marked power that needs
/// one (RN-POD-41).
final class PowerTargeting extends InheritedWidget {
  /// The targeting for [child]; [onTrayPiece] is `null` unless a marked
  /// power waits for a piece of the tray.
  const PowerTargeting({
    required this.onTrayPiece,
    required super.child,
    super.key,
  });

  /// Uses the marked power on the piece tapped, or `null`.
  final ValueChanged<int>? onTrayPiece;

  /// The targeting above [context], or `null` if the game has no powers.
  static PowerTargeting? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PowerTargeting>();

  @override
  bool updateShouldNotify(PowerTargeting oldWidget) =>
      (onTrayPiece == null) != (oldWidget.onTrayPiece == null);
}

/// What the game screen draws for the powers of the game.
final class PowerUi<C> {
  /// The parts to draw; all `null` in a game without powers.
  const PowerUi({this.bar, this.rescueSheet, this.cellTap, this.trayPiece});

  /// The bar under the board, or `null`.
  final Widget? bar;

  /// The rescue over the game, or `null` if there is none (RN-POD-20).
  final Widget? rescueSheet;

  /// What tapping a cell does while a marked power waits for one.
  final ValueChanged<C>? cellTap;

  /// What tapping a piece of the tray does while a marked power waits for
  /// one.
  final ValueChanged<int>? trayPiece;
}

/// The powers of a game on screen: which one is marked, its targets and the
/// rescue (RN-POD-20, 40, 41). The rules of the variant decide what each
/// target does; it only passes what the player tapped.
final class GamePowersHost<C> extends StatefulWidget {
  /// The host of a game in [phase], whose powers are named by [texts].
  const GamePowersHost({
    required this.phase,
    required this.powers,
    required this.failure,
    required this.texts,
    required this.powerPresenter,
    required this.onShop,
    required this.builder,
    super.key,
  });

  /// The phase of the game on screen.
  final GamePhaseViewModel phase;

  /// The powers available on the active game, or `null` when absent.
  final GamePowersViewModel? powers;

  /// Why the last action failed, or `null` (RNF-35).
  final AppFailure? failure;

  /// The names of the powers, or `null` for a game without them.
  final PowerTexts? texts;

  /// Capability presenter executing powers and ending rescue.
  final IPowerGamePresenter<C>? powerPresenter;

  /// Opens the shop, or `null` if it cannot be opened from here.
  final VoidCallback? onShop;

  /// Draws the game with what the powers add to it.
  final Widget Function(BuildContext context, PowerUi<C> powers) builder;

  @override
  State<GamePowersHost<C>> createState() => _GamePowersHostState<C>();
}

final class _GamePowersHostState<C> extends State<GamePowersHost<C>> {
  /// The marked power, and the uses the game had when it was marked: once a
  /// use is spent, the mark is gone.
  String? _marked;
  int _markedAt = 0;

  /// The first cell of a power that needs two.
  C? _first;

  WalletCubit? _wallet;

  @override
  void initState() {
    super.initState();
    if (widget.texts == null) return;
    _wallet = context.read<WalletCubit?>();
    _wallet?.load();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = _wallet;
    if (wallet == null) return widget.builder(context, PowerUi<C>());
    return BlocBuilder<WalletCubit, WalletState>(
      bloc: wallet,
      builder: (context, state) => widget.builder(context, _ui(context, state)),
    );
  }

  PowerUi<C> _ui(BuildContext context, WalletState state) {
    final powers = widget.powers;
    final powerPresenter = widget.powerPresenter;
    final names = widget.texts;
    final inRescue = widget.phase is RescueViewModel;
    if (powers == null ||
        powerPresenter == null ||
        names == null ||
        (widget.phase is! PlayingViewModel && !inRescue)) {
      return PowerUi<C>();
    }
    final texts = AppLocalizations.of(context);
    final wallet = state is WalletReady ? state.wallet : null;
    if (wallet == null) {
      // Without a wallet nothing can be paid, but a rescue can still end.
      return PowerUi<C>(
        rescueSheet: inRescue
            ? _sheet(context, const [], powers, powerPresenter, null)
            : null,
      );
    }
    // The spend could not be written, so nothing is offered (RN-ECO-37).
    final blocked = WithoutSaving.of(context);
    final specs = inRescue ? powers.rescue : powers.available;
    final marked = _markedAt == powers.used
        ? specs.where((spec) => spec.id == _marked).firstOrNull
        : null;
    final choices = [
      for (final spec in specs)
        PowerChoice(
          id: spec.id,
          name: names(texts, spec.id).name,
          units: wallet.units(spec.id),
          price: wallet.priceOfPower(spec.id) ?? 0,
          available: !blocked && wallet.powerCost(spec.id) != null,
          blocked: blocked,
        ),
    ];
    if (inRescue && marked == null) {
      return PowerUi<C>(
        rescueSheet: _sheet(
          context,
          choices,
          powers,
          powerPresenter,
          wallet.balance,
        ),
      );
    }
    final failure = widget.failure;
    return PowerUi<C>(
      bar: HexaPowerBar(
        powers: choices,
        usesLeft: powers.max - powers.used,
        maxUses: powers.max,
        balance: wallet.balance,
        selectedId: marked?.id,
        instruction: switch ((marked, failure)) {
          _ when blocked => texts.powersWithoutSaving,
          (_, final failure?) => failureText(texts, failure),
          (null, null) => null,
          (final spec?, null)
              when spec.target == PowerTargetViewModel.twoCells =>
            _first == null
                ? names(texts, spec.id).instruction
                : texts.powerSecondTarget,
          (final spec?, null) => names(texts, spec.id).instruction,
        },
        onPower: (id) => _choose(specs, id, powers.used, powerPresenter),
        onShop: blocked ? null : widget.onShop,
        compact:
            MediaQuery.sizeOf(context).height < AppSizes.powerBarShortScreen,
      ),
      cellTap: switch (marked) {
        PowerSpecViewModel(:final id, target: PowerTargetViewModel.cell) => (
          cell,
        ) => powerPresenter.usePower(id, CellPowerTarget(cell)),
        PowerSpecViewModel(:final id, target: PowerTargetViewModel.twoCells) =>
          (cell) => _pick(id, cell, powerPresenter),
        _ => null,
      },
      trayPiece: switch (marked) {
        PowerSpecViewModel(:final id, target: PowerTargetViewModel.trayPiece) =>
          (piece) => powerPresenter.usePower(id, TrayPiecePowerTarget(piece)),
        _ => null,
      },
    );
  }

  Widget _sheet(
    BuildContext context,
    List<PowerChoice> choices,
    GamePowersViewModel powers,
    IPowerGamePresenter<C> powerPresenter,
    int? balance,
  ) {
    final failure = widget.failure;
    return RescueSheet(
      powers: choices,
      usesLeft: powers.max - powers.used,
      maxUses: powers.max,
      balance: balance,
      notice: failure == null
          ? null
          : failureText(AppLocalizations.of(context), failure),
      onPower: (id) => _choose(powers.rescue, id, powers.used, powerPresenter),
      onFinish: powerPresenter.endRescue,
      onShop: widget.onShop,
    );
  }

  /// A power without a target is used at once; one with a target is marked,
  /// and tapping it again cancels it without charging (RN-POD-41).
  void _choose(
    List<PowerSpecViewModel> specs,
    String id,
    int used,
    IPowerGamePresenter<C> powerPresenter,
  ) {
    final spec = specs.where((spec) => spec.id == id).firstOrNull;
    if (spec == null) return;
    if (spec.target == PowerTargetViewModel.none) {
      powerPresenter.usePower(id);
      return;
    }
    setState(() {
      final cancels = _marked == id && _markedAt == used;
      _marked = cancels ? null : id;
      _markedAt = used;
      _first = null;
    });
  }

  /// The first cell is kept; tapping it again lets it go.
  void _pick(String id, C cell, IPowerGamePresenter<C> powerPresenter) {
    final first = _first;
    if (first == null || first == cell) {
      setState(() => _first = first == null ? cell : null);
      return;
    }
    setState(() => _first = null);
    powerPresenter.usePower(id, TwoCellsPowerTarget(first, cell));
  }
}
