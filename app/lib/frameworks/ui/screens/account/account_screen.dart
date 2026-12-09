import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

/// The account screen (`cuenta-crear`, `cuenta-en-uso`,
/// `cuenta-contrasena-corta`, `cuenta-sin-conexion`): «Guarda tu panal en
/// la nube».
///
/// It creates an account (API-01) through the [AccountCubit] above it.
/// Each code the use case or the API gives a field is shown next to that
/// field, in the player's language (RN-COM-109); the rest of the failures,
/// once above the button. Without a network the button is disabled and a
/// note says the progress stays on the phone: the player goes on as a
/// guest. The tab that signs in is drawn but disabled until API-02. Once
/// the account is created, [onClose] leaves the screen; the close button
/// and «Seguir sin cuenta» leave it too.
class AccountScreen extends StatefulWidget {
  /// The account screen; [onClose] leaves it.
  const AccountScreen({required this.onClose, super.key});

  /// Leaves the screen.
  final VoidCallback onClose;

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

  void _send() => context.read<AccountCubit>().send(
    displayName: _displayName.text,
    email: _email.text,
    password: _password.text,
  );

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    return BlocConsumer<AccountCubit, AccountState>(
      listenWhen: (before, now) =>
          before.account == null && now.account != null,
      listener: (_, _) {
        // The account exists: now the platform may offer to save it.
        TextInput.finishAutofillContext();
        widget.onClose();
      },
      builder: (context, state) {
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
                  ),
                  const SizedBox(height: HexaSpacing.s16),
                  _Card(
                    children: [
                      HexaTextField(
                        key: AccountKeys.displayName,
                        label: texts.accountDisplayName,
                        controller: _displayName,
                        error: errorOf(AccountField.displayName),
                        enabled: editable,
                      ),
                      const SizedBox(height: HexaSpacing.s16),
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
                        hint: texts.accountPasswordHint,
                        error: errorOf(AccountField.password),
                        enabled: editable,
                        revealLabel: texts.accountShowPassword,
                        hideLabel: texts.accountHidePassword,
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
                    text: state.sending
                        ? texts.accountCreating
                        : texts.accountCreate,
                    onPressed: state.canSend ? _send : null,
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

/// The two tabs of the account screen. «Crear cuenta» is the selected one;
/// «Iniciar sesión» is disabled until API-02 brings it.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.signIn, required this.create});

  final String signIn;
  final String create;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final pill = BorderRadius.circular(HexaRadii.of(context).pill);
    return Container(
      padding: const EdgeInsets.all(HexaSpacing.s4),
      decoration: BoxDecoration(color: colors.track, borderRadius: pill),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              key: AccountKeys.signInTab,
              button: true,
              enabled: false,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: HexaSizes.button),
                child: Center(
                  child: Text(
                    signIn,
                    textAlign: TextAlign.center,
                    style: HexaTypography.bodyStrong.copyWith(
                      color: colors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              key: AccountKeys.createTab,
              button: true,
              selected: true,
              child: Container(
                constraints: const BoxConstraints(minHeight: HexaSizes.button),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: pill,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const HexaIcon(
                      HexaIconName.check,
                      size: HexaSizes.chipIcon,
                    ),
                    const SizedBox(width: HexaSpacing.s8),
                    Flexible(
                      child: Text(create, style: HexaTypography.bodyStrong),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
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
