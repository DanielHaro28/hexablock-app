import 'package:hexa_application/hexa_application.dart';

import '../../l10n/app_localizations.dart';

/// The text the player reads for [failure], in the language of [texts]
/// (ARQ-03 §2, RNF-50).
///
/// Every screen that shows a failure of a use case uses it, so the player
/// always reads a sentence of the app, never an error of the platform, of
/// dio or of the server: the `title` and `detail` of the API are never
/// shown (D-51). A screen that knows the `code` of a [ConflictFailure], a
/// [ValidationFailure] or a [RuleFailure] (`email-taken`, a field that is
/// too short) shows its own text next to the field, and uses this one for
/// the codes it does not name.
String failureText(AppLocalizations texts, AppFailure failure) =>
    switch (failure) {
      NetworkFailure(tooManyRequests: true) => texts.failureTooManyRequests,
      NetworkFailure() => texts.failureOffline,
      SessionFailure(expired: true) => texts.failureSessionExpired,
      SessionFailure() => texts.failureSignInRequired,
      PersistenceFailure() => texts.failureNotSaved,
      ConflictFailure() || ValidationFailure() => texts.failureCheckTheData,
      RuleFailure() => texts.failureNotNow,
      UnexpectedFailure() => texts.failureUnexpected,
    };
