import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/account/account_cubit.dart';
import '../../../../adapters/presentation/account/account_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_radii.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/failure_text.dart';
import '../../components/hexa_abi.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_quiet_link.dart';
import '../../components/hexa_round_icon_button.dart';
import '../../components/hexa_stat_chip.dart';
import '../../components/hexa_text_field.dart';
import 'account_keys.dart';

/// The account screen (`cuenta-iniciar-sesion`, `cuenta-credenciales`,
/// `cuenta-crear`, `cuenta-en-uso`, `cuenta-contrasena-corta`,
/// `cuenta-sin-conexion`): «Guarda tu panal en la nube».
///
/// It signs in (API-02) and creates an account (API-01) through the
/// [AccountCubit] above it, one tab each; it opens on «Iniciar sesión».
/// Each code the use case or the API gives a field is shown next to that
/// field, in the player's language (RN-COM-109). Credentials that do not
/// match are told under the password, as the design draws it, with a text
/// that never says which of the two failed (D-210). The rest of the
/// failures are shown once, above the button. Without a network the button
/// is disabled and a note says the progress stays on the phone: the player
/// goes on as a guest. Once the account is created or signed in, the screen
/// tells [onSignedIn] its profile and [onClose] leaves it; the close button
/// and «Seguir sin cuenta» leave it too.
class AccountScreen extends StatefulWidget {
  /// The account screen; [onSignedIn] hears the profile of the account
  /// that signs in or is created, and [onClose] leaves it.
  const AccountScreen({required this.onClose, this.onSignedIn, super.key});

  /// Leaves the screen.
  final VoidCallback onClose;

  /// Hears the profile of the account once it is active.
  final ValueChanged<Profile>? onSignedIn;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _displayName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _displayName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _send(AccountMode mode) {
    final cubit = context.read<AccountCubit>();
    switch (mode) {
      case AccountMode.signIn:
        cubit.signIn(email: _email.text, password: _password.text);
      case AccountMode.create:
        cubit.send(
          displayName: _displayName.text,
          email: _email.text,
          password: _password.text,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    return BlocConsumer<AccountCubit, AccountState>(
      listenWhen: (before, now) =>
          before.account == null && now.account != null,
      listener: (_, state) {
        // The account exists: now the platform may offer to save it.
        TextInput.finishAutofillContext();
        if (state.account case final account?) {
          widget.onSignedIn?.call(account);
        }
        widget.onClose();
      },
      builder: (context, state) {
        final signIn = state.mode == AccountMode.signIn;
        String? errorOf(AccountField field) =>
            switch (state.fieldErrors[field]) {
              null => null,
              final code => _fieldText(texts, field, code),
            };
        final editable = !state.sending && state.account == null;
        return ColoredBox(
          color: colors.bg,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(HexaSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: HexaRoundIconButton(
                      key: AccountKeys.close,
                      icon: HexaIconName.close,
                      label: texts.accountClose,
                      onPressed: widget.onClose,
                    ),
                  ),
                  Center(
                    child: HexaAbi(
                      pose: AbiPose.wave,
                      label: texts.accountAbiLabel,
                      size: HexaAbi.dialogSize,
                    ),
                  ),
                  const SizedBox(height: HexaSpacing.s16),
                  Semantics(
                    header: true,
                    child: Text(
                      texts.accountTitle,
                      textAlign: TextAlign.center,
                      style: HexaTypography.title,
                    ),
                  ),
                  const SizedBox(height: HexaSpacing.s8),
                  Text(
                    texts.accountSubtitle,
                    textAlign: TextAlign.center,
                    style: HexaTypography.body.copyWith(color: colors.inkSoft),
                  ),
                  const SizedBox(height: HexaSpacing.s24),
                  _Tabs(
                    signIn: texts.accountSignInTab,
                    create: texts.accountCreateTab,
                    selected: state.mode,
                    onChoose: editable
                        ? context.read<AccountCubit>().choose
                        : null,
                  ),
                  const SizedBox(height: HexaSpacing.s16),
                  _Card(
                    children: [
                      if (!signIn) ...[
                        HexaTextField(
                          key: AccountKeys.displayName,
                          label: texts.accountDisplayName,
                          controller: _displayName,
                          error: errorOf(AccountField.displayName),
                          enabled: editable,
                        ),
                        const SizedBox(height: HexaSpacing.s16),
                      ],
                      HexaTextField(
                        key: AccountKeys.email,
                        label: texts.accountEmail,
                        controller: _email,
                        type: HexaTextFieldType.email,
                        error: errorOf(AccountField.email),
                        enabled: editable,
                      ),
                      const SizedBox(height: HexaSpacing.s16),
                      HexaTextField(
                        key: AccountKeys.password,
                        label: texts.accountPassword,
                        controller: _password,
                        type: HexaTextFieldType.password,
                        hint: signIn ? null : texts.accountPasswordHint,
                        error: state.credentialsRefused
                            ? texts.accountCredentialsRefused
                            : errorOf(AccountField.password),
                        enabled: editable,
                        revealLabel: texts.accountShowPassword,
                        hideLabel: texts.accountHidePassword,
                        autofillHints: signIn
                            ? const [AutofillHints.password]
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: HexaSpacing.s24),
                  if (_notice(texts, colors, state) case final notice?) ...[
                    notice,
                    const SizedBox(height: HexaSpacing.s16),
                  ],
                  HexaPillButton(
                    key: AccountKeys.send,
                    text: switch ((state.mode, state.sending)) {
                      (AccountMode.signIn, false) => texts.accountSignIn,
                      (AccountMode.signIn, true) => texts.accountSigningIn,
                      (AccountMode.create, false) => texts.accountCreate,
                      (AccountMode.create, true) => texts.accountCreating,
                    },
                    onPressed: state.canSend ? () => _send(state.mode) : null,
                  ),
                  const SizedBox(height: HexaSpacing.s16),
                  Center(
                    child: HexaQuietLink(
                      key: AccountKeys.continueAsGuest,
                      text: texts.accountContinueAsGuest,
                      onTap: widget.onClose,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// The note above the button: the device has no network, or a failure
  /// of no field. A request that does not get through while the device
  /// says it has a network (a timeout, the API down) reads as the general
  /// network failure, not as «sin conexión».
  static Widget? _notice(
    AppLocalizations texts,
    HexaColors colors,
    AccountState state,
  ) {
    final (text, icon, color) = switch (state) {
      AccountState(online: false) => (
        texts.accountOffline,
        HexaIconName.offline,
        colors.mint,
      ),
      AccountState(credentialsRefused: true) => (null, null, null),
      AccountState(failure: RuleFailure(code: SignInRule.signedIn)) => (
        texts.accountSignedInAlready,
        HexaIconName.alert,
        colors.peach,
      ),
      AccountState(:final failure?) => (
        failureText(texts, failure),
        HexaIconName.alert,
        colors.peach,
      ),
      _ => (null, null, null),
    };
    if (text == null || color == null) return null;
    return Semantics(
      liveRegion: true,
      child: HexaStatChip(
        key: AccountKeys.notice,
        text: text,
        color: color,
        icon: icon,
      ),
    );
  }

  /// The text of [code] next to [field], or the general one for a code
  /// this screen does not name.
  static String _fieldText(
    AppLocalizations texts,
    AccountField field,
    String code,
  ) => switch ((field, code)) {
    (AccountField.password, 'too-short') => texts.accountPasswordTooShort,
    (AccountField.password, 'too-long') => texts.accountPasswordTooLong,
    (AccountField.password, 'too-common') => texts.accountPasswordTooCommon,
    (AccountField.email, 'email-taken') => texts.accountEmailTaken,
    (AccountField.email, 'invalid-format' || 'too-short' || 'too-long') =>
      texts.accountEmailInvalid,
    (AccountField.displayName, 'display-name-taken') =>
      texts.accountDisplayNameTaken,
    (AccountField.displayName, 'too-short' || 'too-long') =>
      texts.accountDisplayNameLength,
    (AccountField.displayName, 'invalid-format') =>
      texts.accountDisplayNameInvalid,
    _ => texts.failureCheckTheData,
  };
}

/// The two tabs of the account screen: «Iniciar sesión» and «Crear
/// cuenta». The [selected] one is `primary` with a check; tapping the
/// other one asks [onChoose] for it. While [onChoose] is `null` (sending,
/// or signed in), neither can be tapped.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.signIn,
    required this.create,
    required this.selected,
    required this.onChoose,
  });

  final String signIn;
  final String create;
  final AccountMode selected;
  final ValueChanged<AccountMode>? onChoose;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final pill = BorderRadius.circular(HexaRadii.of(context).pill);
    return Container(
      padding: const EdgeInsets.all(HexaSpacing.s4),
      decoration: BoxDecoration(color: colors.track, borderRadius: pill),
      child: Row(
        children: [
          for (final (mode, key, text) in [
            (AccountMode.signIn, AccountKeys.signInTab, signIn),
            (AccountMode.create, AccountKeys.createTab, create),
          ])
            Expanded(
              child: _Tab(
                key: key,
                text: text,
                selected: mode == selected,
                onTap: switch (onChoose) {
                  final choose? => () => choose(mode),
                  null => null,
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// One tab of [_Tabs].
class _Tab extends StatelessWidget {
  const _Tab({
    required this.text,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final pill = BorderRadius.circular(HexaRadii.of(context).pill);
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      excludeSemantics: true,
      label: text,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: pill,
          splashFactory: NoSplash.splashFactory,
          child: Ink(
            height: HexaSizes.button,
            decoration: BoxDecoration(
              color: selected ? colors.primary : null,
              borderRadius: pill,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  const HexaIcon(HexaIconName.check, size: 18),
                  const SizedBox(width: HexaSpacing.s8),
                ],
                Flexible(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: HexaTypography.bodyStrong,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The card that holds the fields.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return Container(
      padding: const EdgeInsets.all(HexaSpacing.s24),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
      ),
      child: AutofillGroup(
        // Leaving without an account does not offer to save what was
        // written, such as a password the API refused.
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
