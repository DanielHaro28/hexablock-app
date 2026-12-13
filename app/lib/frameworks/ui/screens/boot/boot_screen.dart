import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/boot/boot_cubit.dart';
import '../../../../adapters/presentation/boot/boot_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/hexa_abi.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_progress_bar.dart';
import '../../components/hexa_stat_chip.dart';
import 'boot_keys.dart';

/// Screen S01 (`pantalla-carga.md`): loading, or the read error with
/// «Reintentar» and «Jugar sin guardar», as [cubit] says.
class BootScreen<T extends Object> extends StatelessWidget {
  /// The screen of [cubit], which says it is [version] of the app.
  const BootScreen({required this.cubit, required this.version, super.key});

  /// The presenter of the start of the app.
  final BootCubit<T> cubit;

  /// The version of the app.
  final String version;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: BlocBuilder<BootCubit<T>, BootState<T>>(
        bloc: cubit,
        builder: (context, state) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: switch (state) {
            BootFailed() => _ReadError(
              key: BootKeys.error,
              onRetry: () => unawaited(cubit.start()),
              onWithoutSaving: () => unawaited(cubit.playWithoutSaving()),
            ),
            BootLoading(:final progress) => _Loading(
              progress: progress,
              version: version,
            ),
            // The app replaces this screen as soon as it is ready.
            BootReady() => _Loading(progress: 1, version: version),
          },
        ),
      ),
    ),
  );
}

/// A column that fills the screen and scrolls when it does not fit.
class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s24),
          child: Column(children: children),
        ),
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.progress, required this.version});

  final double progress;
  final String version;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final soft = HexaColors.of(context).inkSoft;
    final status = texts.loadingStatus((progress * 100).round());
    return _Page(
      children: [
        const Spacer(flex: 2),
        HexaAbi(pose: AbiPose.wave, label: texts.homeAbiLabel, size: 200),
        const SizedBox(height: HexaSpacing.s24),
        Semantics(
          header: true,
          child: Text(
            texts.appTitle,
            textAlign: TextAlign.center,
            style: HexaTypography.display,
          ),
        ),
        const SizedBox(height: HexaSpacing.s8),
        Text(
          texts.homeTagline,
          textAlign: TextAlign.center,
          style: HexaTypography.body.copyWith(color: soft),
        ),
        const Spacer(flex: 3),
        HexaProgressBar(key: BootKeys.progress, value: progress, label: status),
        const SizedBox(height: HexaSpacing.s12),
        Semantics(
          liveRegion: true,
          child: Text(
            status,
            textAlign: TextAlign.center,
            style: HexaTypography.noteStrong.copyWith(color: soft),
          ),
        ),
        const SizedBox(height: HexaSpacing.s48),
        Text(
          texts.settingsVersion(version),
          style: HexaTypography.note.copyWith(color: soft),
        ),
        const SizedBox(height: HexaSpacing.s32),
      ],
    );
  }
}

class _ReadError extends StatelessWidget {
  const _ReadError({
    required this.onRetry,
    required this.onWithoutSaving,
    super.key,
  });

  final VoidCallback onRetry;
  final VoidCallback onWithoutSaving;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    return _Page(
      children: [
        const Spacer(),
        HexaAbi(pose: AbiPose.cup, label: texts.pauseAbiLabel, size: 170),
        const SizedBox(height: HexaSpacing.s24),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            texts.loadErrorTitle,
            textAlign: TextAlign.center,
            style: HexaTypography.title,
          ),
        ),
        const SizedBox(height: HexaSpacing.s12),
        Text(
          texts.loadErrorMessage,
          textAlign: TextAlign.center,
          style: HexaTypography.body,
        ),
        const SizedBox(height: HexaSpacing.s16),
        HexaStatChip(
          text: texts.loadErrorUntouched,
          color: colors.success,
          icon: HexaIconName.check,
        ),
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          child: HexaPillButton(
            key: BootKeys.retry,
            text: texts.retryAction,
            icon: HexaIconName.retry,
            onPressed: onRetry,
          ),
        ),
        const SizedBox(height: HexaSpacing.s16),
        SizedBox(
          width: double.infinity,
          child: HexaPillButton(
            key: BootKeys.playWithoutSaving,
            text: texts.loadErrorPlayWithoutSaving,
            variant: HexaPillVariant.secondary,
            onPressed: onWithoutSaving,
          ),
        ),
        const SizedBox(height: HexaSpacing.s12),
        Text(
          texts.loadErrorNotSaved,
          textAlign: TextAlign.center,
          style: HexaTypography.note.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: HexaSpacing.s32),
      ],
    );
  }
}
