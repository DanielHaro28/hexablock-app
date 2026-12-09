import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'hexa_icon.dart';
import 'hexa_tappable.dart';

/// What a [HexaTextField] holds, which gives its keyboard and autofill.
enum HexaTextFieldType {
  /// Free text, such as a name.
  text,

  /// An email.
  email,

  /// A password: hidden until the player shows it.
  password,
}

/// A labelled text input with a hint or an error under it (component
/// TextField), for creating an account and signing in.
///
/// The label is `body-strong` above; the field is 56 high, `surface`, with
/// a 2 px `ink-soft` border that turns 3 px `ink` on focus and on error.
/// The [hint] is `note` in `ink-soft`; an [error] replaces it in
/// `note-strong` with the `alert` icon, so it is told in words, icon and
/// border, never by colour alone, and a screen reader hears it as a live
/// region. A password has a button that shows or hides it, named by
/// [revealLabel] and [hideLabel].
class HexaTextField extends StatefulWidget {
  /// A field named [label] that writes into [controller].
  const HexaTextField({
    required this.label,
    required this.controller,
    this.type = HexaTextFieldType.text,
    this.hint,
    this.error,
    this.enabled = true,
    this.revealLabel,
    this.hideLabel,
    this.autofillHints,
    super.key,
  });

  /// What the field asks for.
  final String label;

  /// Holds what the player writes.
  final TextEditingController controller;

  /// What it holds.
  final HexaTextFieldType type;

  /// A note under the field while it has no [error], or `null`.
  final String? hint;

  /// What is wrong with what the player wrote, or `null`.
  final String? error;

  /// Whether the player can write in it.
  final bool enabled;

  /// What a screen reader says for the button that shows a password.
  final String? revealLabel;

  /// What a screen reader says for the button that hides a password.
  final String? hideLabel;

  /// What the system may fill in, or `null` for the one of [type]: a new
  /// password, as when creating an account. A sign-in passes
  /// [AutofillHints.password], so the system offers the saved one.
  final Iterable<String>? autofillHints;

  @override
  State<HexaTextField> createState() => _HexaTextFieldState();
}

class _HexaTextFieldState extends State<HexaTextField> {
  bool _revealed = false;

  bool get _isPassword => widget.type == HexaTextFieldType.password;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final radius = BorderRadius.circular(HexaRadii.of(context).chip);
    OutlineInputBorder border(double width, Color color) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: width),
    );
    final error = widget.error;
    final rest = error == null
        ? border(HexaBorders.chip, colors.inkSoft)
        : border(HexaBorders.board, colors.ink);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label, style: HexaTypography.bodyStrong),
        const SizedBox(height: HexaSpacing.s8),
        TextField(
          key: ComponentKeys.fieldInput,
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: _isPassword && !_revealed,
          autocorrect: false,
          enableSuggestions: !_isPassword,
          // The keyboard must not learn a password, even while it shows.
          enableIMEPersonalizedLearning: !_isPassword,
          keyboardType: switch (widget.type) {
            HexaTextFieldType.email => TextInputType.emailAddress,
            HexaTextFieldType.password => TextInputType.visiblePassword,
            HexaTextFieldType.text => TextInputType.text,
          },
          autofillHints:
              widget.autofillHints ??
              switch (widget.type) {
                HexaTextFieldType.email => const [AutofillHints.email],
                HexaTextFieldType.password => const [AutofillHints.newPassword],
                HexaTextFieldType.text => const [AutofillHints.nickname],
              },
          style: HexaTypography.body.copyWith(color: colors.ink),
          cursorColor: colors.ink,
          decoration: InputDecoration(
            // At least 56 high, and taller if large text needs it.
            constraints: const BoxConstraints(minHeight: HexaSizes.button),
            semanticCounterText: '',
            filled: true,
            fillColor: colors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: HexaSpacing.s16,
              vertical: HexaSpacing.s12,
            ),
            enabledBorder: rest,
            disabledBorder: rest,
            focusedBorder: border(HexaBorders.board, colors.ink),
            suffixIcon: _isPassword ? _revealButton() : null,
          ),
        ),
        const SizedBox(height: HexaSpacing.s8),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Row(
              key: ComponentKeys.fieldError,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HexaIcon(HexaIconName.alert, size: HexaSizes.chipIcon),
                const SizedBox(width: HexaSpacing.s8),
                Expanded(
                  child: Text(
                    error,
                    style: HexaTypography.noteStrong.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (widget.hint case final hint?)
          Text(
            hint,
            key: ComponentKeys.fieldHint,
            style: HexaTypography.note.copyWith(color: colors.inkSoft),
          ),
      ],
    );
  }

  Widget _revealButton() => Padding(
    padding: const EdgeInsets.only(right: HexaSpacing.s4),
    child: SizedBox.square(
      dimension: HexaSizes.touch,
      child: HexaTappable(
        key: ComponentKeys.fieldReveal,
        onTap: widget.enabled
            ? () => setState(() => _revealed = !_revealed)
            : null,
        borderRadius: BorderRadius.circular(HexaSizes.touch / 2),
        elevated: false,
        label: _revealed ? widget.hideLabel : widget.revealLabel,
        child: Center(
          child: HexaIcon(_revealed ? HexaIconName.eyeOff : HexaIconName.eye),
        ),
      ),
    ),
  );
}
