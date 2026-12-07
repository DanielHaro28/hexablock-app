import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/ui/components/failure_text.dart';

/// `failureText` gives the sentence of the app for each failure of a use
/// case (ARQ-03 §2): a pure function, so it is called directly.
void main() {
  final es = lookupAppLocalizations(const Locale('es'));
  final en = lookupAppLocalizations(const Locale('en'));

  group('D-39', () {
    for (final (name, failure, expected) in [
      ('there_is_no_network', const NetworkFailure(), es.failureOffline),
      (
        'the_request_timed_out',
        const NetworkFailure(timeout: true),
        es.failureOffline,
      ),
      (
        'the_api_asked_to_wait',
        const NetworkFailure(retryAfter: Duration(seconds: 30)),
        es.failureTooManyRequests,
      ),
      (
        'the_session_expired',
        const SessionFailure(expired: true),
        es.failureSessionExpired,
      ),
      (
        'nobody_is_signed_in',
        const SessionFailure(expired: false),
        es.failureSignInRequired,
      ),
      (
        'the_device_could_not_save',
        const PersistenceFailure(),
        es.failureNotSaved,
      ),
      (
        'a_conflict_has_a_code_the_screen_does_not_name',
        const ConflictFailure('level-exists'),
        es.failureCheckTheData,
      ),
      (
        'a_field_failed',
        const ValidationFailure({'/displayName': 'too-short'}),
        es.failureCheckTheData,
      ),
      (
        'a_rule_stopped_it',
        const RuleFailure('game-in-progress'),
        es.failureNotNow,
      ),
      (
        'something_unexpected_failed',
        const UnexpectedFailure(),
        es.failureUnexpected,
      ),
    ]) {
      test('should_show_the_text_of_the_app_when_$name', () {
        // Act
        final text = failureText(es, failure);

        // Assert
        expect(text, expected);
      });
    }
  });

  group('RNF-50', () {
    for (final (language, texts, expected) in [
      ('es', es, 'No hay conexión. Revisa tu internet y prueba de nuevo.'),
      ('en', en, 'No connection. Check your internet and try again.'),
    ]) {
      test(
        'should_say_there_is_no_connection_when_the_language_is_$language',
        () {
          // Act
          final text = failureText(texts, const NetworkFailure());

          // Assert
          expect(text, expected);
        },
      );
    }
  });
}
