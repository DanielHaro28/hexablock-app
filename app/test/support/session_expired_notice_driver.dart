import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/sync/session_expired_notice.dart';
import 'package:material_ui/material_ui.dart';

/// What the screen shows when [SyncCubit] says the session expired, as a test
/// sees it (D-176, RN-COM-87, API-08).
///
/// A test only says what happens: `given…` sets the language and the sync
/// state, `when…` mounts the notice or taps it, and `then…` checks what is
/// visible and whether sign-in was requested.
final class SessionExpiredNoticeDriver {
  /// A driver of [SessionExpiredNotice] on the screen of [_tester].
  SessionExpiredNoticeDriver(this._tester);

  final WidgetTester _tester;
  final _network = FakeConnectivity();
  final _sync = _StubSync();
  final _pull = _StubPull();
  late final SyncCubit _cubit = SyncCubit(
    sync: _sync,
    pull: _pull,
    connectivity: _network,
  );

  Locale _locale = const Locale('es');
  bool _runSyncOnShow = false;
  int _signInCalls = 0;
  bool _shown = false;

  /// The app speaks [code] (`es` or `en`).
  SessionExpiredNoticeDriver givenTheLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// The sync stops with `SessionFailure(expired: true)` (`SyncNeedsSignIn`).
  SessionExpiredNoticeDriver givenTheSessionExpired() {
    _sync.answer = const Left(SessionFailure(expired: true));
    _runSyncOnShow = true;
    return this;
  }

  /// No account is signed in (`SyncIdle`).
  SessionExpiredNoticeDriver givenThereIsNoAccount() {
    _sync.answer = const Left(SessionFailure(expired: false));
    _runSyncOnShow = true;
    return this;
  }

  /// The sync is currently running (`SyncRunning`).
  SessionExpiredNoticeDriver givenTheSyncIsRunning() {
    _sync.held = Completer<void>();
    _runSyncOnShow = true;
    return this;
  }

  /// The sync finished sending results (`SyncFinished`).
  SessionExpiredNoticeDriver givenTheSyncFinished() {
    _sync.answer = const Right(SyncReport(sent: 1, confirmed: 1));
    _runSyncOnShow = true;
    return this;
  }

  /// The sync failed because of a network error (`SyncFailed`).
  SessionExpiredNoticeDriver givenTheSyncFailed() {
    _sync.answer = const Left(NetworkFailure());
    _runSyncOnShow = true;
    return this;
  }

  /// The notice is mounted in the widget tree.
  Future<void> whenItIsShown() async {
    if (_shown) return;
    _shown = true;
    addTearDown(_cubit.close);
    await _tester.pumpWidget(
      BlocProvider.value(
        value: _cubit,
        child: MaterialApp(
          theme: HexaTheme.crema(),
          locale: _locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SessionExpiredNotice(onSignIn: () => _signInCalls++),
              ),
            ),
          ),
        ),
      ),
    );
    if (_runSyncOnShow) {
      unawaited(_cubit.sync());
      await _tester.pump();
      if (_sync.held == null) {
        await _tester.pumpAndSettle();
      }
    }
  }

  /// The player taps the session-expired notice.
  Future<void> whenTheNoticeIsTapped() async {
    await whenItIsShown();
    await _tester.tap(find.byKey(ComponentKeys.sessionExpiredNotice));
    await _tester.pumpAndSettle();
  }

  /// The session is valid again and a new sync succeeds.
  Future<void> whenTheSyncSucceedsNow() async {
    await whenItIsShown();
    if (_sync.held case final held? when !held.isCompleted) {
      held.complete();
    }
    _sync.held = null;
    _sync.answer = const Right(SyncReport(sent: 1, confirmed: 1));
    await _cubit.sync();
    await _tester.pumpAndSettle();
  }

  /// The notice is visible with [text].
  void thenItSays(String text) {
    final notice = find.byKey(ComponentKeys.sessionExpiredNotice);
    expect(notice, findsOneWidget);
    expect(
      find.descendant(of: notice, matching: find.text(text)),
      findsOneWidget,
    );
  }

  /// The notice is not shown.
  void thenItIsHidden() {
    expect(find.byKey(ComponentKeys.sessionExpiredNotice), findsNothing);
  }

  /// Tapping the notice asked to open sign-in.
  void thenSignInWasAsked() {
    expect(_signInCalls, 1);
  }

  /// A screen reader sees it as a button inside a live region.
  Future<void> thenItHasButtonSemanticsAndLiveRegion() async {
    final handle = _tester.ensureSemantics();
    try {
      await _tester.pump();
      final notice = find.byKey(ComponentKeys.sessionExpiredNotice);
      final expectedLabel = _locale.languageCode == 'en'
          ? 'Your session expired. Sign in to sync.'
          : 'Tu sesión venció. Inicia sesión para sincronizar.';
      expect(
        _tester.getSemantics(notice),
        matchesSemantics(
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
          hasEnabledState: true,
          label: expectedLabel,
        ),
      );
      final liveRegion = find.ancestor(
        of: notice,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
      );
      expect(liveRegion, findsOneWidget);
    } finally {
      handle.dispose();
    }
  }
}

final class _StubSync implements ICommandService<(), SyncReport> {
  Either<AppFailure, SyncReport> answer = const Right(SyncReport.nothingToSend);
  Completer<void>? held;

  @override
  Future<Either<AppFailure, SyncReport>> execute(() command) async {
    if (held case final completer?) await completer.future;
    return answer;
  }
}

final class _StubPull implements ICommandService<(), int> {
  @override
  Future<Either<AppFailure, int>> execute(() command) async => const Right(0);
}
