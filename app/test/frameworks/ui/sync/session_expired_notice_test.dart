import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_metrics.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_notice_banner.dart';
import 'package:hexablock_app/frameworks/ui/sync/session_expired_notice.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/session_expired_notice_driver.dart';

void main() {
  group('RN-COM-87', () {
    testWidgets('should_show_spanish_notice_when_session_expired', (
      tester,
    ) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester)
          .givenTheLanguageIs('es')
          .givenTheSessionExpired();

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItSays('Tu sesión venció. Inicia sesión para sincronizar.');
    });

    testWidgets('should_show_english_notice_when_session_expired', (
      tester,
    ) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester)
          .givenTheLanguageIs('en')
          .givenTheSessionExpired();

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItSays('Your session expired. Sign in to sync.');
    });

    testWidgets('should_open_sign_in_when_notice_is_tapped', (tester) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester)
          .givenTheSessionExpired();

      // Act
      await notice.whenTheNoticeIsTapped();

      // Assert
      notice.thenSignInWasAsked();
    });

    testWidgets('should_hide_notice_when_sync_succeeds_after_sign_in', (
      tester,
    ) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester)
          .givenTheSessionExpired();
      await notice.whenItIsShown();

      // Act
      await notice.whenTheSyncSucceedsNow();

      // Assert
      notice.thenItIsHidden();
    });

    testWidgets('should_announce_as_button_in_live_region_when_shown', (
      tester,
    ) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester)
          .givenTheLanguageIs('es')
          .givenTheSessionExpired();

      // Act
      await notice.whenItIsShown();

      // Assert
      await notice.thenItHasButtonSemanticsAndLiveRegion();
    });
  });

  group('API-08', () {
    testWidgets('should_hide_notice_when_sync_is_idle', (tester) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester);

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItIsHidden();
    });

    testWidgets('should_hide_notice_when_there_is_no_account', (tester) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester).givenThereIsNoAccount();

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItIsHidden();
    });

    testWidgets('should_hide_notice_when_sync_is_running', (tester) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester).givenTheSyncIsRunning();

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItIsHidden();
    });

    testWidgets('should_hide_notice_when_sync_finished', (tester) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester).givenTheSyncFinished();

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItIsHidden();
    });

    testWidgets('should_hide_notice_when_sync_failed', (tester) async {
      // Arrange
      final notice = SessionExpiredNoticeDriver(tester).givenTheSyncFailed();

      // Act
      await notice.whenItIsShown();

      // Assert
      notice.thenItIsHidden();
    });

    testWidgets('should_hide_notice_when_no_sync_cubit_is_provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: HexaTheme.crema(),
          home: const Scaffold(body: SessionExpiredNotice(onSignIn: null)),
        ),
      );

      expect(find.byKey(ComponentKeys.sessionExpiredNotice), findsNothing);
    });

    testWidgets(
      'should_have_48dp_min_height_and_single_surface_for_notice_banner',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: HexaTheme.crema(),
            home: Scaffold(
              body: Center(
                child: HexaNoticeBanner(
                  key: ComponentKeys.sessionExpiredNotice,
                  text: 'Notice',
                  onTap: () {},
                ),
              ),
            ),
          ),
        );

        final size = tester.getSize(
          find.byKey(ComponentKeys.sessionExpiredNotice),
        );
        expect(size.height, greaterThanOrEqualTo(HexaSizes.touch));
        expect(
          find.descendant(
            of: find.byKey(ComponentKeys.sessionExpiredNotice),
            matching: find.byKey(ComponentKeys.surface),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('should_render_non_tappable_surface_when_onTap_is_null', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: HexaTheme.crema(),
          home: const Scaffold(
            body: Center(
              child: HexaNoticeBanner(
                key: ComponentKeys.sessionExpiredNotice,
                text: 'Read only notice',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(InkWell), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ComponentKeys.sessionExpiredNotice),
          matching: find.byKey(ComponentKeys.surface),
        ),
        findsOneWidget,
      );
    });
  });
}
