import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/account_cubit.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_pill_button.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/screens/account/account_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/account/account_screen.dart';
import 'package:material_ui/material_ui.dart';

/// A field of the account screen, as the player finds it.
enum AccountScreenField {
  /// «Nombre de jugador».
  displayName(AccountKeys.displayName),

  /// «Correo».
  email(AccountKeys.email),

  /// «Contraseña».
  password(AccountKeys.password);

  const AccountScreenField(this.key);

  /// The key of the field on the screen.
  final Key key;
}

/// The account screen as the player sees and touches it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the app root with the screen on top, its
/// presenter over the real `RegisterUseCase` and doubles in memory (D-56).
///
/// `given…` sets the language of the device, what the API answers and the
/// network, and returns this driver so the calls chain; `when…` opens the
/// screen, fills the form and taps; `then…` checks what the player sees and
/// whether the screen closed. The size is that of the base design, 390 by
/// 844.
final class AccountScreenDriver {
  /// A driver of the account screen on the display of [_tester].
  AccountScreenDriver(this._tester) {
    _tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
  }

  final WidgetTester _tester;
  final _auth = FakeAuthGateway();
  final _network = FakeConnectivity();
  final _profiles = FakeProfileRepository();
  final _sessions = InMemorySessionStore();
  final _progress = FakeProgressRepository();
  final _unitOfWork = FakeUnitOfWork();
  Completer<void>? _importHold;
  int _closes = 0;

  /// The device is set to the language [code].
  AccountScreenDriver givenTheDeviceLanguageIs(String code) {
    _tester.platformDispatcher.localesTestValue = [Locale(code)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    return this;
  }

  /// The API creates the account the player asks for.
  AccountScreenDriver givenTheApiCreatesTheAccount() {
    _auth.answer = AccountMother.signedIn();
    return this;
  }

  /// The API signs in the account of the tests.
  AccountScreenDriver givenTheApiSignsTheAccountIn() {
    _auth.answer = AccountMother.signedIn();
    return this;
  }

  /// The API answers 401 `invalid-credentials` (D-210).
  AccountScreenDriver givenTheApiRefusesTheCredentials() {
    _auth.failure = const ValidationException({'': 'invalid-credentials'});
    return this;
  }

  /// Another account is the active profile, with a valid session (D-237).
  AccountScreenDriver givenAnotherAccountIsSignedIn() {
    _profiles.keep(ProfileMother.account(id: 'user-2', displayName: 'Bea'));
    _sessions.session = SessionMother.of();
    return this;
  }

  /// The API answers 409 with [code] (RN-COM-109).
  AccountScreenDriver givenTheApiAnswersTaken(String code) {
    _auth.failure = ConflictException(code);
    return this;
  }

  /// The API answers 400 with the code of each field in [fields].
  AccountScreenDriver givenTheApiRefuses(Map<String, String> fields) {
    _auth.failure = ValidationException(fields);
    return this;
  }

  /// The API answers 429: too many attempts (D-183).
  AccountScreenDriver givenTheApiAsksToWait() {
    _auth.failure = const NetworkException(retryAfter: Duration.zero);
    return this;
  }

  /// The device has a network, but the request does not get through.
  AccountScreenDriver givenTheRequestDoesNotGetThrough() {
    _auth.failure = const NetworkException(timeout: true);
    return this;
  }

  /// The API takes its time: it answers only once the test ends.
  AccountScreenDriver givenTheApiTakesItsTime() {
    final hold = Completer<void>();
    _auth.hold = hold;
    addTearDown(hold.complete);
    return this;
  }

  /// The device has no network.
  AccountScreenDriver givenThereIsNoConnection() {
    _network.goOffline();
    return this;
  }

  /// The guest has progress on the device (RN-COM-88).
  AccountScreenDriver givenTheGuestHasProgress() {
    unawaited(
      _progress.save(
        ProfileId.guest,
        ProgressMother.game,
        ProgressMother.record(),
      ),
    );
    return this;
  }

  /// Importing the guest's progress fails on the device.
  AccountScreenDriver givenImportingGuestProgressFails() {
    _progress.failSaves();
    return this;
  }

  /// Importing the guest's progress takes its time: it answers only once the
  /// test ends.
  AccountScreenDriver givenImportingTakesItsTime() {
    final hold = _importHold = Completer<void>();
    addTearDown(() {
      if (!hold.isCompleted) hold.complete();
    });
    return this;
  }

  /// The screen opens.
  Future<void> whenTheScreenOpens() async {
    final logger = FakeLogger();
    final settings = InMemorySettingsRepository();
    final settingsCubit = SettingsCubit(
      getSettings: ExceptionAspect(
        GetSettingsUseCase(settings),
        logger,
        name: 'GetSettings',
      ),
      updateSettings: ExceptionAspect(
        UpdateSettingsUseCase(
          settings,
          FakeSavedGameRepository<Object>(),
          FakeProfileRepository(),
        ),
        logger,
        name: 'UpdateSettings',
      ),
    );
    final clock = FakeClock(startDate: ProfileMother.createdAt);
    final cubit = AccountCubit(
      register: ExceptionAspect(
        RegisterUseCase(_auth, _sessions, _profiles, clock),
        logger,
        name: 'Register',
      ),
      login: ExceptionAspect(
        LoginUseCase(_auth, _sessions, _profiles, clock),
        logger,
        name: 'Login',
      ),
      hasGuestProgress: ExceptionAspect(
        HasGuestProgressUseCase(_progress),
        logger,
        name: 'HasGuestProgress',
      ),
      importGuestProgress: _DriverImportGate(
        SessionAspect(
          ExceptionAspect(
            ImportGuestProgressUseCase(
              _progress,
              const _DriverProgressModels(),
              _profiles,
              _unitOfWork,
              FakeSpendLedgerRepository(),
            ),
            logger,
            name: 'ImportGuestProgress',
          ),
          _sessions,
          clock,
          logger,
          name: 'ImportGuestProgress',
        ),
        () => _importHold,
      ),
      connectivity: _network,
    );
    addTearDown(settingsCubit.close);
    addTearDown(cubit.close);
    await cubit.load();
    await _tester.pumpWidget(
      HexaBlockApp(
        settings: settingsCubit,
        home: BlocProvider.value(
          value: cubit,
          child: AccountScreen(onClose: () => _closes++),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The screen opens and the player taps the tab «Crear cuenta».
  Future<void> whenThePlayerOpensTheCreateTab() async {
    await whenTheScreenOpens();
    await _tap(AccountKeys.createTab);
  }

  /// The screen opens and the player signs in with the credentials of the
  /// tests, with [password] if the test says so.
  Future<void> whenThePlayerSignsIn({
    String password = AccountMother.password,
  }) async {
    await whenTheScreenOpens();
    await _write(AccountScreenField.email, AccountMother.email);
    await _write(AccountScreenField.password, password);
    await _tap(AccountKeys.send);
  }

  /// The screen opens, the player signs in and, while the request is out,
  /// taps «Cerrar» and «Seguir sin cuenta».
  Future<void> whenThePlayerTriesToLeaveWhileSigningIn() async {
    await whenTheScreenOpens();
    await _write(AccountScreenField.email, AccountMother.email);
    await _write(AccountScreenField.password, AccountMother.password);
    await _tester.tap(find.byKey(AccountKeys.send));
    await _tester.pump();
    for (final key in [AccountKeys.close, AccountKeys.continueAsGuest]) {
      await _tester.ensureVisible(find.byKey(key));
      await _tester.tap(find.byKey(key), warnIfMissed: false);
      await _tester.pump();
    }
  }

  /// The screen opens on «Iniciar sesión», the player shows the password
  /// and changes to the tab «Crear cuenta».
  Future<void> whenThePlayerShowsThePasswordAndChangesTab() async {
    await whenThePlayerRevealsThePassword(AccountMother.password);
    await _tap(AccountKeys.createTab);
  }

  /// The screen opens and the player sends the account of the tests from
  /// the tab «Crear cuenta», with [password] if the test says so.
  Future<void> whenThePlayerSends({
    String password = AccountMother.password,
  }) async {
    await whenThePlayerOpensTheCreateTab();
    await _write(AccountScreenField.displayName, AccountMother.displayName);
    await _write(AccountScreenField.email, AccountMother.email);
    await _write(AccountScreenField.password, password);
    await _tap(AccountKeys.send);
  }

  /// The screen opens and the player taps «Seguir sin cuenta».
  Future<void> whenThePlayerContinuesAsGuest() async {
    await whenTheScreenOpens();
    await _tap(AccountKeys.continueAsGuest);
  }

  /// The screen opens, the player signs in and accepts importing the
  /// guest's progress (RN-COM-88).
  Future<void> whenThePlayerSignsInAndAcceptsGuestImport() async {
    await whenThePlayerSignsIn();
    await _tap(AccountKeys.guestImportAccept);
  }

  /// The screen opens, the player signs in and taps «Ahora no» on the
  /// guest progress sheet (RN-COM-88).
  Future<void> whenThePlayerSignsInAndDeclinesGuestImport() async {
    await whenThePlayerSignsIn();
    await _tap(AccountKeys.guestImportSkip);
  }

  /// The screen opens, the player signs in and presses the system Back
  /// button while the guest progress sheet is open.
  Future<void> whenThePlayerPressesBackDuringGuestImport() async {
    await whenThePlayerSignsIn();
    await _tester.binding.handlePopRoute();
    await _tester.pumpAndSettle();
  }

  /// The screen opens, the player signs in, starts importing, and taps the
  /// scrim outside the sheet while the import is running.
  Future<void> whenThePlayerTapsOutsideWhileImportingGuestProgress() async {
    await whenThePlayerStartsImportingGuestProgress();
    await _tester.tapAt(const Offset(8, 8));
    await _tester.pump();
  }

  /// The screen opens, the player signs in, importing fails, then the device
  /// stops failing and the player taps accept again.
  Future<void> whenThePlayerRetriesGuestImportAfterFailure() async {
    await whenThePlayerSignsInAndAcceptsGuestImport();
    _progress.succeedSaves();
    await _tap(AccountKeys.guestImportAccept);
  }

  /// The screen opens, the player signs in and taps outside the guest
  /// progress sheet.
  Future<void> whenThePlayerSignsInAndTapsOutsideTheGuestImportSheet() async {
    await whenThePlayerSignsIn();
    await _tester.tapAt(const Offset(8, 8));
    await _tester.pumpAndSettle();
  }

  /// The screen opens, the player signs in and starts importing the guest's
  /// progress while it is still running.
  Future<void> whenThePlayerStartsImportingGuestProgress() async {
    await whenThePlayerSignsIn();
    await _tester.tap(find.byKey(AccountKeys.guestImportAccept));
    await _tester.pump();
  }

  /// The screen opens, the player writes [password] and taps the eye.
  Future<void> whenThePlayerRevealsThePassword(String password) async {
    await whenTheScreenOpens();
    await _write(AccountScreenField.password, password);
    await _tester.tap(
      find.descendant(
        of: find.byKey(AccountKeys.password),
        matching: find.byKey(ComponentKeys.fieldReveal),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The screen shows exactly the fields of [labels], each with its label.
  void thenTheFieldsAre(Map<AccountScreenField, String> labels) {
    for (final field in AccountScreenField.values) {
      final label = labels[field];
      expect(
        label == null
            ? find.byKey(field.key)
            : find.descendant(
                of: find.byKey(field.key),
                matching: find.text(label),
              ),
        label == null ? findsNothing : findsOneWidget,
        reason: field.name,
      );
    }
  }

  /// The field [field] shows no note under it.
  void thenThereIsNoHintUnder(AccountScreenField field) => expect(
    find.descendant(
      of: find.byKey(field.key),
      matching: find.byKey(ComponentKeys.fieldHint),
    ),
    findsNothing,
  );

  /// The button that sends the form says [text].
  void thenTheButtonSays(String text) => expect(
    find.descendant(
      of: find.byKey(AccountKeys.send),
      matching: find.text(text),
    ),
    findsOneWidget,
  );

  /// The note under [field] says [hint].
  void thenTheHintOf(AccountScreenField field, String hint) =>
      expect(_textUnder(field, ComponentKeys.fieldHint), hint);

  /// The error under [field] says [error].
  void thenTheErrorOf(AccountScreenField field, String error) =>
      expect(_textUnder(field, ComponentKeys.fieldError), error);

  /// No field shows an error.
  void thenNoFieldShowsAnError() =>
      expect(find.byKey(ComponentKeys.fieldError), findsNothing);

  /// The note above the button says [text].
  void thenTheNoticeSays(String text) => expect(
    find.descendant(
      of: find.byKey(AccountKeys.notice),
      matching: find.text(text),
    ),
    findsOneWidget,
  );

  /// The button that sends the form can be tapped, or not.
  void thenTheButtonIsEnabled({required bool enabled}) => expect(
    _tester.widget<HexaPillButton>(find.byKey(AccountKeys.send)).onPressed,
    enabled ? isNotNull : isNull,
  );

  /// Both tabs can be tapped, and the selected one is «Iniciar sesión» if
  /// [signIn], or «Crear cuenta».
  void thenTheSelectedTabIs({required bool signIn}) {
    for (final (key, selected) in [
      (AccountKeys.signInTab, signIn),
      (AccountKeys.createTab, !signIn),
    ]) {
      expect(
        _tester.getSemantics(find.byKey(key)),
        isSemantics(isButton: true, isSelected: selected),
      );
    }
  }

  /// The screen closed once.
  void thenTheScreenClosed() => expect(_closes, 1);

  /// The screen is still open.
  void thenTheScreenIsOpen() => expect(_closes, 0);

  /// The back button of the system leaves the screen, or not.
  void thenTheSystemBackLeaves({required bool leaves}) => expect(
    _tester
        .widget<PopScope<Object?>>(
          find.descendant(
            of: find.byType(AccountScreen),
            matching: find.byWidgetPredicate((w) => w is PopScope<Object?>),
          ),
        )
        .canPop,
    leaves,
  );

  /// The guest is still the active profile: no account was created.
  Future<void> thenThePlayerIsStillTheGuest() async =>
      expect((await _profiles.active()).isGuest, isTrue);

  /// The guest progress sheet is visible with [title], [body], [accept] and
  /// [skip].
  void thenTheGuestImportSheetShows({
    required String title,
    required String body,
    required String accept,
    required String skip,
  }) {
    final sheet = find.byKey(AccountKeys.guestImportSheet);
    expect(sheet, findsOneWidget);
    for (final text in [title, body]) {
      expect(
        find.descendant(of: sheet, matching: find.text(text)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(AccountKeys.guestImportAccept),
        matching: find.text(accept),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(AccountKeys.guestImportSkip),
        matching: find.text(skip),
      ),
      findsOneWidget,
    );
  }

  /// The guest progress sheet shows the notice [text].
  void thenTheGuestImportSheetShowsNotice(String text) => expect(
    find.descendant(
      of: find.byKey(AccountKeys.guestImportSheet),
      matching: find.text(text),
    ),
    findsOneWidget,
  );

  /// Both buttons of the guest progress sheet can be tapped, or not.
  void thenTheGuestImportButtonsAreEnabled({required bool enabled}) {
    for (final key in [
      AccountKeys.guestImportAccept,
      AccountKeys.guestImportSkip,
    ]) {
      expect(
        _tester.widget<HexaPillButton>(find.byKey(key)).onPressed,
        enabled ? isNotNull : isNull,
      );
    }
  }

  /// The account has the guest's progress on the device (RN-COM-83).
  Future<void> thenTheAccountHasTheGuestProgress() async {
    final account = (await _profiles.active()).id;
    expect(
      await _progress.load(account, ProgressMother.game),
      ProgressMother.record(),
    );
  }

  /// The guest has no progress left on the device (D-226).
  Future<void> thenTheGuestHasNoProgress() async =>
      expect(await _progress.all(ProfileId.guest), isEmpty);

  /// The guest still has its progress on the device (RN-COM-88).
  Future<void> thenTheGuestStillHasItsProgress() async => expect(
    await _progress.load(ProfileId.guest, ProgressMother.game),
    ProgressMother.record(),
  );

  /// The password field shows what the player wrote, or hides it.
  void thenThePasswordIsVisible({required bool visible}) => expect(
    _tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(AccountKeys.password),
            matching: find.byKey(ComponentKeys.fieldInput),
          ),
        )
        .obscureText,
    !visible,
  );

  /// The keyboard may learn what the player writes in [field], or not.
  void thenTheKeyboardLearns(
    AccountScreenField field, {
    required bool learns,
  }) => expect(
    _tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(field.key),
            matching: find.byKey(ComponentKeys.fieldInput),
          ),
        )
        .enableIMEPersonalizedLearning,
    learns,
  );

  String? _textUnder(AccountScreenField field, Key part) {
    final texts = find.descendant(
      of: find.descendant(
        of: find.byKey(field.key),
        matching: find.byKey(part),
      ),
      matching: find.byType(Text),
      matchRoot: true,
    );
    return _tester.widget<Text>(texts.last).data;
  }

  Future<void> _write(AccountScreenField field, String text) async {
    await _tester.enterText(
      find.descendant(
        of: find.byKey(field.key),
        matching: find.byKey(ComponentKeys.fieldInput),
      ),
      text,
    );
    await _tester.pump();
  }

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }
}

final class _DriverProgressModels implements IProgressModels {
  const _DriverProgressModels();

  @override
  IProgressModel<LevelAttempt>? of(String gameId) => null;
}

final class _DriverImportGate
    implements ICommandService<ImportGuestProgress, GuestImport> {
  const _DriverImportGate(this._inner, this._hold);

  final ICommandService<ImportGuestProgress, GuestImport> _inner;
  final Completer<void>? Function() _hold;

  @override
  Future<Either<AppFailure, GuestImport>> execute(
    ImportGuestProgress command,
  ) async {
    if (_hold() case final gate?) await gate.future;
    return _inner.execute(command);
  }
}
