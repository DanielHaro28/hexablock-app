import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/sync/sync_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_radii.dart';
import 'component_keys.dart';
import 'hexa_stat_chip.dart';
import 'hexa_tappable.dart';

/// A quiet chip under the top bar or markers when [SyncCubit] reports
/// [SyncNeedsSignIn] (RN-COM-87, DIS-12, `lines-sesion-vencida`).
///
/// It never stops the game; tapping it asks [onSignIn] to open the account
/// screen, and it disappears as soon as a new sync leaves [SyncNeedsSignIn].
/// Without a [SyncCubit] above it (for instance in isolated component tests),
/// it renders nothing.
final class HexaSessionExpiredNotice extends StatelessWidget {
  /// A notice that calls [onSignIn] when tapped, wrapped in [padding] only
  /// while visible.
  const HexaSessionExpiredNotice({
    required this.onSignIn,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// Opens the account screen to sign in again.
  final VoidCallback? onSignIn;

  /// Outer padding applied only when the notice is visible.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final SyncCubit cubit;
    try {
      cubit = context.read<SyncCubit>();
    } on ProviderNotFoundException {
      return const SizedBox.shrink();
    }
    return BlocBuilder<SyncCubit, SyncState>(
      bloc: cubit,
      builder: (context, state) {
        if (state is! SyncNeedsSignIn) return const SizedBox.shrink();
        final texts = AppLocalizations.of(context);
        final colors = HexaColors.of(context);
        return Padding(
          padding: padding,
          child: Semantics(
            liveRegion: true,
            child: HexaTappable(
              key: ComponentKeys.sessionExpiredNotice,
              onTap: onSignIn,
              elevated: false,
              borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
              child: SizedBox(
                width: double.infinity,
                child: HexaStatChip(
                  text: texts.sessionExpiredSyncNotice,
                  color: colors.tileStroke,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
