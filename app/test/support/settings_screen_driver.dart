import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/sign_out_cubit.dart';
import 'package:hexablock_app/adapters/presentation/avatar/avatar_cubit.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/adapters/presentation/theme/theme_cubit.dart';
import 'package:hexablock_app/config/forget_account_after_logout.dart';
import 'package:hexablock_app/frameworks/theme/avatar_drawings.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/board/tile_symbol_scope.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_choice_chips.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_tappable.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/screens/settings/settings_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// The settings screen as the player sees and touches it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the app root with the settings presenter and
/// the screen on top, over a device that keeps its settings in memory.
///
/// `given…` sets the language of the device and what it keeps, and returns
/// this driver so the calls chain; `when…` opens the app, taps a chip or
/// opens the app again (the device keeps what it saved, the screen starts
/// over); `then…` checks what the player sees. The size is that of the base
/// design, 390 by 844.
///
/// «Cerrar sesión» runs the real `LogoutUseCase` over a session and profiles
/// in memory, and the account shown is cleared once it signs out, as the
/// composition root does with `SignedInAccount` and
/// `ForgetAccountAfterLogout` (API-07).
final class SettingsScreenDriver {
  /// A driver of the settings screen on the display of [_tester].
  SettingsScreenDriver(this._tester) {
    _tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    addTearDown(_signedInAs.dispose);
  }

  final WidgetTester _tester;
  final _device = InMemorySettingsRepository();
  final _logger = FakeLogger();
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository();
  final _signedInAs = ValueNotifier<String?>(null);
  final _savedGames = FakeSavedGameRepository<Object>();
  List<String> _shapes = const ['hex'];
  final _themes = InMemoryThemeRepository();
  final _ledger = FakeSpendLedgerRepository();

  int _backs = 0;

  /// The account named [displayName] is signed in: its profile is the
  /// active one and its session is kept (API-02).
  SettingsScreenDriver givenTheAccountSignedIn(String displayName) {
    _signedInAs.value = displayName;
    _profiles.keep(ProfileMother.account(displayName: displayName));
    _sessions.session = SessionMother.of();
    return this;
  }

  /// The secure storage cannot forget the session (SEC-MOB-04).
  SettingsScreenDriver givenTheSessionCannotBeForgotten() {
    _sessions.failure = const PersistenceException();
    return this;
  }

  /// The device is set to the language [code].
  SettingsScreenDriver givenTheDeviceLanguageIs(String code) {
    _tester.platformDispatcher.localesTestValue = [Locale(code)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    return this;
  }

  /// The player chose [language] in an earlier run.
  SettingsScreenDriver givenThePlayerChose(AppLanguage language) {
    _device.saved = SettingsMother.inLanguage(language);
    return this;
  }

  /// The player turned some sounds off in an earlier run.
  SettingsScreenDriver givenThePlayerTurnedOff({
    bool effects = false,
    bool music = false,
  }) {
    _device.saved = SettingsMother.withAudio(
      soundEffectsOn: !effects,
      musicOn: !music,
    );
    return this;
  }

  /// The app offers the cell shapes [ids] (RN-TOP-30).
  SettingsScreenDriver givenTheShapes(List<String> ids) {
    _shapes = ids;
    return this;
  }

  /// The guest bought the theme [ShopMother.theme] (RN-TND-20).
  SettingsScreenDriver givenTheGuestBoughtTheTheme() {
    _ledger.keep(ProfileId.guest, [
      SpendEntryMother.purchase(ShopMother.theme, jars: 120),
    ]);
    return this;
  }

  /// The guest bought the avatar [ShopMother.avatar] (RN-TND-21).
  SettingsScreenDriver givenTheGuestBoughtTheAvatar() {
    _ledger.keep(ProfileId.guest, [
      SpendEntryMother.purchase(ShopMother.avatar, jars: 40),
    ]);
    return this;
  }

  /// The guest left a game unfinished on [shape] (RN-TOP-31).
  SettingsScreenDriver givenAGameInProgressOn(String shape) {
    _savedGames.scheduleSave(
      SavedGameKey(ProfileId.guest, GameKey('hexa-lines', shape)),
      const SavedGame(Object()),
    );
    return this;
  }

  /// The app is already open on the settings screen.
  Future<SettingsScreenDriver> givenTheAppIsOpen() async {
    await whenTheAppOpens();
    return this;
  }

  /// The app is open and the player already turned the music off.
  Future<SettingsScreenDriver> givenThePlayerTurnedTheMusicOff() async {
    await givenTheAppIsOpen();
    await _tap(SettingsKeys.music);
    return this;
  }

  /// The app is open and a tap on the music could not be saved; the device
  /// works again.
  Future<SettingsScreenDriver> givenAFailedMusicChange() async {
    await givenTheAppIsOpen();
    _device.failing = true;
    await _tap(SettingsKeys.music);
    _device.failing = false;
    return this;
  }

  /// The device cannot be read nor written.
  SettingsScreenDriver givenTheStorageFails() {
    _device.failing = true;
    return this;
  }

  /// The app opens on the settings screen.
  Future<void> whenTheAppOpens() async {
    final cubit = SettingsCubit(
      getSettings: ExceptionAspect(
        GetSettingsUseCase(_device),
        _logger,
        name: 'GetSettings',
      ),
      updateSettings: ExceptionAspect(
        UpdateSettingsUseCase(_device, _savedGames, _profiles),
        _logger,
        name: 'UpdateSettings',
      ),
      getCellShape: ExceptionAspect(
        GetCellShapeUseCase(_device, _savedGames, _profiles),
        _logger,
        name: 'GetCellShape',
      ),
    );
    addTearDown(cubit.close);
    await _tester.runAsync(cubit.load);
    await _tester.runAsync(cubit.loadCellShape);
    final signOut = SignOutCubit(
      logout: ForgetAccountAfterLogout(
        ExceptionAspect(
          LogoutUseCase(_sessions, _profiles),
          _logger,
          name: 'Logout',
        ),
        () => _signedInAs.value = null,
      ),
    );
    addTearDown(signOut.close);
    final themes = _themeCubit();
    addTearDown(themes.close);
    await _tester.runAsync(themes.load);
    final avatars = _avatarCubit();
    addTearDown(avatars.close);
    await _tester.runAsync(avatars.load);
    await _tester.pumpWidget(
      HexaBlockApp(
        settings: cubit,
        themes: themes,
        avatars: avatars,
        home: BlocProvider.value(
          value: signOut,
          child: ValueListenableBuilder(
            valueListenable: _signedInAs,
            builder: (context, account, _) => SettingsScreen(
              onBack: () => _backs++,
              version: '1.0',
              shapes: _shapes,
              themesOn: true,
              avatarsOn: true,
              signedInAs: account,
            ),
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The player taps the chip of the theme [id], or of the default one.
  Future<void> whenThePlayerTapsTheTheme(String id) async {
    await _tester.ensureVisible(find.byKey(ComponentKeys.chip(id)));
    await _tester.tap(find.byKey(ComponentKeys.chip(id)));
    await _tester.pumpAndSettle();
  }

  /// The player taps the chip of the avatar [id], or of none.
  Future<void> whenThePlayerTapsTheAvatar(String id) =>
      whenThePlayerTapsTheTheme(id);

  /// The account section offers the avatars [labels].
  void thenTheAvatarsOfferedAre(List<String> labels) {
    final chips = find.byKey(SettingsKeys.avatarChips);
    expect(
      find.descendant(of: chips, matching: find.byType(HexaTappable)),
      findsNWidgets(labels.length),
    );
    for (final label in labels) {
      expect(
        find.descendant(of: chips, matching: find.text(label)),
        findsOneWidget,
      );
    }
  }

  /// The account section draws the avatar with [look], or none with `null`.
  void thenTheAvatarDrawnIs(String? look) {
    expect(
      find.byKey(SettingsKeys.avatar),
      look == null ? findsNothing : findsOneWidget,
    );
    if (look != null) {
      final drawing = _tester.widget<SvgPicture>(
        find.byKey(SettingsKeys.avatar),
      );
      expect(
        (drawing.bytesLoader as SvgAssetLoader).assetName,
        avatarAssets[look],
      );
    }
  }

  /// The theme section offers exactly [labels].
  void thenTheThemesOfferedAre(List<String> labels) {
    final section = find.byKey(SettingsKeys.themeChips);
    for (final label in labels) {
      expect(
        find.descendant(of: section, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: section, matching: find.byType(HexaTappable)),
      findsNWidgets(labels.length),
    );
  }

  /// The app paints with the colors [colors].
  void thenTheAppPaintsWith(HexaColors colors) {
    final screen = _tester.element(find.byType(SettingsScreen));
    expect(HexaColors.of(screen), colors);
  }

  AvatarCubit _avatarCubit() {
    final catalog = FakeShopCatalog(ShopMother.catalog());
    final wallet = GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _ledger,
      FakeWalletSnapshotRepository(),
      FakeEconomyConfig(EconomyMother.config()),
      catalog,
    );
    return AvatarCubit(
      getAvatar: ExceptionAspect(
        GetAvatarUseCase(_profiles, wallet, catalog),
        _logger,
        name: 'GetAvatar',
      ),
      selectAvatar: ExceptionAspect(
        SelectAvatarUseCase(_profiles, wallet, catalog),
        _logger,
        name: 'SelectAvatar',
      ),
    );
  }

  ThemeCubit _themeCubit() {
    final catalog = FakeShopCatalog(ShopMother.catalog());
    final wallet = GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _ledger,
      FakeWalletSnapshotRepository(),
      FakeEconomyConfig(EconomyMother.config()),
      catalog,
    );
    return ThemeCubit(
      getTheme: ExceptionAspect(
        GetThemeUseCase(_profiles, wallet, catalog, _themes),
        _logger,
        name: 'GetTheme',
      ),
      selectTheme: ExceptionAspect(
        SelectThemeUseCase(_profiles, wallet, catalog, _themes),
        _logger,
        name: 'SelectTheme',
      ),
    );
  }

  /// The player taps «Cerrar sesión» (API-07).
  Future<void> whenThePlayerSignsOut() => _tap(SettingsKeys.signOut);

  /// The app closes and opens again: the device keeps what the player
  /// chose, and everything else starts over.
  Future<void> whenTheAppOpensAgain() async {
    await _tester.pumpWidget(const SizedBox());
    await whenTheAppOpens();
  }

  /// The player taps the chip of [language].
  Future<void> whenThePlayerTapsTheChipOf(AppLanguage language) async {
    await _tester.tap(find.byKey(ComponentKeys.chip(language)));
    await _tester.pumpAndSettle();
  }

  /// The player taps the chip of the cell shape [id].
  Future<void> whenThePlayerTapsTheShape(String id) async {
    await _tester.ensureVisible(find.byKey(ComponentKeys.chip(id)));
    await _tester.tap(find.byKey(ComponentKeys.chip(id)));
    await _tester.pumpAndSettle();
  }

  /// The player taps the row of the sound effects.
  Future<void> whenThePlayerTapsTheSoundEffects() =>
      _tap(SettingsKeys.soundEffects);

  /// The player taps the row of the music.
  Future<void> whenThePlayerTapsTheMusic() => _tap(SettingsKeys.music);

  /// The player taps «Show» ([on]) or «Hide» for the symbols on the tiles.
  Future<void> whenThePlayerTapsTheSymbols({required bool on}) async {
    await _tester.ensureVisible(find.byKey(ComponentKeys.chip(on)));
    await _tester.tap(find.byKey(ComponentKeys.chip(on)));
    await _tester.pumpAndSettle();
  }

  /// The section headed [heading] offers [label] with [show] and [hide], and
  /// [on] says which one is selected.
  void thenTheSymbolsChoiceIs({
    required bool on,
    required String heading,
    required String label,
    required String show,
    required String hide,
  }) {
    for (final text in [heading, label, show, hide]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final chips = _tester.widget<HexaChoiceChips<bool>>(
      find.byKey(SettingsKeys.tileSymbolChips),
    );
    expect(chips.value, on);
  }

  /// The tiles the app draws carry their symbol ([on]) or not.
  void thenTheTilesShowSymbols({required bool on}) {
    final context = _tester.element(find.byType(SettingsScreen));
    expect(TileSymbolScope.painterOf(context).visible, on);
  }

  /// The player taps the back button.
  Future<void> whenThePlayerTapsBack() async {
    await _tester.tap(find.byKey(ComponentKeys.topBarLeading));
    await _tester.pump();
  }

  /// The title of the screen says [title].
  void thenTheTitleIs(String title) {
    expect(_textOf(ComponentKeys.topBarTitle), title);
  }

  /// The chip of [language] is the selected one, and the other is not.
  void thenTheSelectedLanguageIs(AppLanguage language) {
    for (final candidate in AppLanguage.values) {
      expect(
        _tester.getSemantics(find.byKey(ComponentKeys.chip(candidate))),
        candidate == language
            ? isSemantics(isSelected: true, label: _nameOf(candidate))
            : isNot(isSemantics(isSelected: true)),
        reason: '${candidate.name} chip',
      );
    }
  }

  /// The names of both languages are written in their own language.
  void thenEachLanguageIsNamedInItsOwnLanguage() {
    expect(find.text('Español'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  }

  /// The app speaks [code].
  void thenTheAppSpeaks(String code) {
    expect(Localizations.localeOf(_screen), Locale(code));
  }

  /// The section headings say [sound], [language] and [account].
  void thenTheSectionsAre({
    required String sound,
    required String language,
    required String account,
  }) {
    for (final heading in [sound, language, account]) {
      expect(find.text(heading), findsOneWidget, reason: heading);
    }
  }

  /// The switches of the sound effects and the music, named [effects] and
  /// [music], can be touched and show [effectsOn] and [musicOn].
  void thenTheSoundSwitchesAre({
    required bool effectsOn,
    required bool musicOn,
    String effects = 'Efectos de sonido',
    String music = 'Música',
  }) {
    for (final (key, label, on) in [
      (SettingsKeys.soundEffects, effects, effectsOn),
      (SettingsKeys.music, music, musicOn),
    ]) {
      expect(
        _tester.getSemantics(find.byKey(key)),
        isSemantics(
          label: label,
          hasToggledState: true,
          isToggled: on,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
        ),
        reason: label,
      );
      expect(
        _tester
            .widget<HexaIcon>(
              find.descendant(
                of: find.byKey(key),
                matching: find.byType(HexaIcon),
              ),
            )
            .name,
        on ? HexaIconName.check : HexaIconName.soundOff,
        reason: '$label knob',
      );
    }
  }

  /// There is no section to choose the cell shape (DIS-07).
  void thenNoShapeSectionIsShown() {
    expect(find.byKey(SettingsKeys.cellShapeChips), findsNothing);
  }

  /// The section headed [heading] offers the shapes named [names].
  void thenTheShapeSectionOffers(String heading, List<String> names) {
    expect(find.text(heading), findsOneWidget);
    for (final name in names) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
  }

  /// The chip of the shape [id] is the selected one.
  void thenTheSelectedShapeIs(String id) {
    for (final candidate in _shapes) {
      expect(
        _tester.getSemantics(find.byKey(ComponentKeys.chip(candidate))),
        candidate == id
            ? isSemantics(isSelected: true)
            : isNot(isSemantics(isSelected: true)),
        reason: '$candidate chip',
      );
    }
  }

  /// The shapes cannot change, and the screen says why with [note].
  void thenTheShapesAreLocked(String note) {
    expect(
      find.descendant(
        of: find.byKey(ComponentKeys.chipsNote),
        matching: find.text(note),
      ),
      findsOneWidget,
    );
  }

  /// Nothing says the shapes are locked.
  void thenTheShapesAreNotLocked() {
    expect(find.byKey(ComponentKeys.chipsNote), findsNothing);
  }

  /// The cell shape, «Reduce motion» and the music volume are not on the
  /// screen (DIS-07, D-192).
  void thenOnlyWhatHasARuleIsShown(List<String> notShown) {
    for (final text in notShown) {
      expect(find.text(text), findsNothing, reason: text);
    }
  }

  /// The account section invites the guest to sign in, with [explanation]
  /// and a button that says [button] (NAV-06).
  void thenTheAccountInvitesToSignIn(String explanation, String button) {
    expect(find.text(explanation), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(SettingsKeys.signIn),
        matching: find.text(button),
      ),
      findsOneWidget,
    );
  }

  /// Under it, the account section offers [label] to create an account
  /// (NAV-06, D-284).
  void thenTheAccountOffersToCreateOne(String label) {
    expect(
      find.descendant(
        of: find.byKey(SettingsKeys.createAccount),
        matching: find.text(label),
      ),
      findsOneWidget,
    );
    expect(
      _tester.getTopLeft(find.byKey(SettingsKeys.createAccount)).dy,
      greaterThan(_tester.getTopLeft(find.byKey(SettingsKeys.signIn)).dy),
    );
  }

  /// The «Iniciar sesión» button can be tapped, or not.
  void thenSignInIsEnabled({required bool enabled}) => expect(
    _tester.widget<HexaTappable>(find.byKey(SettingsKeys.signIn)).onTap != null,
    enabled,
  );

  /// The account section says [text] and no longer offers to sign in
  /// (D-237).
  void thenTheAccountSays(String text) {
    expect(
      find.descendant(
        of: find.byKey(SettingsKeys.signedInAs),
        matching: find.text(text, findRichText: true),
      ),
      findsOneWidget,
    );
    expect(find.byKey(SettingsKeys.signIn), findsNothing);
    expect(find.byKey(SettingsKeys.createAccount), findsNothing);
  }

  /// Next to the account, a link that a screen reader calls a button says
  /// [label] (API-07).
  void thenTheAccountOffersToSignOut(String label) {
    expect(
      find.descendant(
        of: find.byKey(SettingsKeys.signOut),
        matching: find.text(label),
      ),
      findsOneWidget,
    );
    expect(
      _tester.getSemantics(find.byKey(SettingsKeys.signOut)),
      isSemantics(label: label, isButton: true, hasTapAction: true),
    );
  }

  /// The account section does not offer to sign out.
  void thenSigningOutIsNotOffered() {
    expect(find.byKey(SettingsKeys.signOut), findsNothing);
  }

  /// The screen says [text] under «Cerrar sesión», and a screen reader
  /// announces it as soon as it shows.
  void thenTheSignOutFailureSays(String text) {
    expect(_textOf(SettingsKeys.signOutFailed), text);
    expect(
      _tester.getSemantics(find.byKey(SettingsKeys.signOutFailed)),
      isSemantics(isLiveRegion: true),
    );
  }

  /// The footer says [version].
  void thenTheFooterSays(String version) {
    expect(_textOf(SettingsKeys.version), version);
  }

  /// The screen says the change could not be kept.
  void thenTheSaveFailureIsShown(String text) {
    expect(_textOf(SettingsKeys.saveFailed), text);
  }

  /// A screen reader announces the failure as soon as it shows.
  void thenTheSaveFailureIsAnnounced() {
    expect(
      _tester.getSemantics(find.byKey(SettingsKeys.saveFailed)),
      isSemantics(isLiveRegion: true),
    );
  }

  /// The failure is in the sound section: above the language chips.
  void thenTheSaveFailureIsInTheSoundSection() {
    expect(
      _tester.getTopLeft(find.byKey(SettingsKeys.saveFailed)).dy,
      lessThan(_tester.getTopLeft(find.byKey(SettingsKeys.languageChips)).dy),
    );
  }

  /// The screen does not say that a change failed.
  void thenNoSaveFailureIsShown() {
    expect(find.byKey(SettingsKeys.saveFailed), findsNothing);
  }

  /// The screen asked to go back [times] times.
  void thenTheScreenWentBack(int times) {
    expect(_backs, times);
  }

  /// The player never has to scroll sideways: nothing overflows.
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
  }

  Future<void> _tap(Key key) async {
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }

  String _nameOf(AppLanguage language) => switch (language) {
    AppLanguage.es => 'Español',
    AppLanguage.en => 'English',
  };

  String _textOf(Key key) => _tester.widget<Text>(find.byKey(key)).data!;

  BuildContext get _screen => _tester.element(find.byType(SettingsScreen));
}
