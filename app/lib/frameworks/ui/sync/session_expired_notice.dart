import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/sync/sync_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../components/component_keys.dart';
import '../components/hexa_notice_banner.dart';

/// A quiet notice under the top bar or markers when [SyncCubit] reports
/// [SyncNeedsSignIn] (RN-COM-87, DIS-12, `lines-sesion-vencida`).
///
/// The home and the level selection show it; the game screens do not (D-287).
/// Tapping it asks [onSignIn] to open the account screen, and it disappears as soon as a new sync leaves [SyncNeedsSignIn].
/// Without a [SyncCubit] above it (for instance in isolated component tests),
/// it renders nothing.
final class SessionExpiredNotice extends StatelessWidget {
  /// A notice that calls [onSignIn] when tapped, wrapped in [padding] only
  /// while visible.
  const SessionExpiredNotice({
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
      buildWhen: (previous, current) =>
          (previous is SyncNeedsSignIn) != (current is SyncNeedsSignIn),
      builder: (context, state) {
        final needsSignIn = switch (state) {
          SyncNeedsSignIn() => true,
          SyncIdle() ||
          SyncRunning() ||
          SyncFinished() ||
          SyncFailed() => false,
        };
        if (!needsSignIn) return const SizedBox.shrink();
        final texts = AppLocalizations.of(context);
        return Padding(
          padding: padding,
          child: Semantics(
            liveRegion: true,
            child: HexaNoticeBanner(
              key: ComponentKeys.sessionExpiredNotice,
              text: texts.sessionExpiredSyncNotice,
              onTap: onSignIn,
            ),
          ),
        );
      },
    );
  }
}
