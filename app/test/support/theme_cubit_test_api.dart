import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/cosmetic/cosmetic_state.dart';
import 'package:hexablock_app/adapters/presentation/theme/theme_cubit.dart';

/// The presenter of the theme as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets what each profile bought and chose, a single `when…` acts,
/// and `then…` checks what the app shows. The use cases are real, with the
/// doubles of D-56; the account is the active profile and the catalog the
/// one of [ShopMother].
final class ThemeCubitTestApi {
  static final _account = ProfileMother.account();

  final _profiles = FakeProfileRepository(active: ProfileMother.account());
  final _ledger = FakeSpendLedgerRepository();
  final _themes = InMemoryThemeRepository();
  final _catalog = FakeShopCatalog(ShopMother.catalog());
  Completer<void>? _slowRead;
  ThemeCubit? _cubit;
  final _shown = <String?>[];

  /// The account bought the item [id].
  ThemeCubitTestApi givenTheAccountBought(String id) {
    _ledger.keep(_account.id, [SpendEntryMother.purchase(id, jars: 100)]);
    return this;
  }

  /// The account had chosen the theme [id].
  ThemeCubitTestApi givenTheAccountChose(String id) {
    _themes.seed(_account.id, id);
    return this;
  }

  /// The guest of the device bought the item [id] too.
  ThemeCubitTestApi givenTheGuestBought(String id) {
    _ledger.keep(ProfileId.guest, [SpendEntryMother.purchase(id, jars: 100)]);
    return this;
  }

  /// The device cannot keep the choice (D-39).
  ThemeCubitTestApi givenTheDeviceCannotKeepTheTheme() {
    _themes.failing = true;
    return this;
  }

  /// The app reads the theme.
  Future<void> whenTheThemeIsLoaded() => _create().load();

  /// The app reads the theme and then the player chooses [id].
  Future<void> whenThePlayerChooses(String? id) async {
    final cubit = _create();
    await cubit.load();
    await cubit.choose(id);
  }

  /// The app shows the account's theme and then the guest plays, while a
  /// read asked for the account is still out (RN-ECO-36).
  Future<void> whenTheGuestPlaysDuringASlowRead() async {
    final cubit = _create();
    await cubit.load();
    final gate = _slowRead = Completer<void>();
    final late = cubit.load();
    await Future<void>.delayed(Duration.zero);
    _profiles.keep(ProfileMother.guest());
    _shown.clear();
    final reset = cubit.profileChanged();
    gate.complete();
    await Future.wait([late, reset]);
  }

  /// The account chooses [id] while a read is still out, and the guest
  /// plays before the choice runs.
  Future<void> whenTheGuestPlaysBeforeTheChoiceRuns(String id) async {
    final cubit = _create();
    await cubit.load();
    final gate = _slowRead = Completer<void>();
    final late = cubit.load();
    await Future<void>.delayed(Duration.zero);
    final choice = cubit.choose(id);
    _profiles.keep(ProfileMother.guest());
    final reset = cubit.profileChanged();
    gate.complete();
    await Future.wait([late, choice, reset]);
  }

  /// The guest keeps no theme.
  void thenTheGuestKeepsNoTheme() {
    expect(_themes.kept(ProfileId.guest), isNull);
  }

  /// The app shows the theme [id], or the default one with `null`.
  void thenTheThemeShownIs(String? id) {
    expect(_state.choice.selected?.id, id);
  }

  /// From the change of profile on, the theme [id] was never shown.
  void thenItNeverShowedAgain(String id) {
    expect(_shown, isNot(contains(id)));
  }

  /// The settings can offer [ids], apart from the default theme.
  void thenTheOfferedThemesAre(List<String> ids) {
    expect([for (final item in _state.choice.owned) item.id], ids);
  }

  /// The screen says the choice could not be kept.
  void thenTheChoiceFailed() {
    expect(_state.failed, isTrue);
  }

  ThemeCubit _create() {
    if (_cubit != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    final wallet = GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _ledger,
      FakeWalletSnapshotRepository(),
      FakeEconomyConfig(EconomyMother.config()),
      _catalog,
    );
    final cubit = _cubit = ThemeCubit(
      getTheme: _Slow(
        ExceptionAspect(
          GetThemeUseCase(_profiles, wallet, _catalog, _themes),
          FakeLogger(),
          name: 'GetTheme',
        ),
        () {
          final gate = _slowRead;
          _slowRead = null;
          return gate?.future;
        },
      ),
      selectTheme: ExceptionAspect(
        SelectThemeUseCase(_profiles, wallet, _catalog, _themes),
        FakeLogger(),
        name: 'SelectTheme',
      ),
    );
    final subscription = cubit.stream.listen(
      (state) => _shown.add(state.choice.selected?.id),
    );
    addTearDown(subscription.cancel);
    addTearDown(cubit.close);
    return cubit;
  }

  CosmeticState get _state =>
      (_cubit ?? (throw StateError('the theme was not loaded'))).state;
}

/// A read whose answer waits for the gate: a slow device.
final class _Slow<C, R> implements ICommandService<C, R> {
  _Slow(this._inner, this._gate);

  final ICommandService<C, R> _inner;
  final Future<void>? Function() _gate;

  @override
  Future<Either<AppFailure, R>> execute(C command) async {
    final gate = _gate();
    final result = await _inner.execute(command);
    if (gate != null) await gate;
    return result;
  }
}
