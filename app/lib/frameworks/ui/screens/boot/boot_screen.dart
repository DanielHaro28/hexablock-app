import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/boot/boot_cubit.dart';
import '../../../../adapters/presentation/boot/boot_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_motion.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/hexa_abi_sip.dart';
import '../../components/hexa_blob.dart';
import '../../components/hexa_entrance.dart';
import '../../components/hexa_fade_swap.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_progress_bar.dart';
import '../../components/hexa_stat_chip.dart';
import 'boot_keys.dart';

/// The gaps of `pantalla-carga.md` that are not in the spacing rhythm.
const double _loadingTop = 152;
const double _errorTop = 88;
const double _versionGap = 40;

/// The sizes of `pantalla-carga.md`: the hexagon behind Abi and Abi herself,
/// on the loading screen and on the read error.
const double _loadingBlobRadius = 150;
const Size _loadingBlob = Size(280, 310);
const double _loadingAbi = 200;
const double _errorBlobRadius = 110;
const Size _errorBlob = Size(210, 230);
const double _errorAbi = 170;

/// How far the pieces of the screen rise as they come in, and the size the
/// hexagon starts with.
const double _abiRise = 12;
const double _textRise = 8;
const double _buttonRise = 16;
const double _blobScale = .92;

/// Screen S01 (`pantalla-carga.md`): loading, or the read error with
/// «Reintentar» and «Jugar sin guardar», as [cubit] says.
class BootScreen<T extends Object> extends StatefulWidget {
  /// The screen of [cubit], which says it is [version] of the app.
  const BootScreen({required this.cubit, required this.version, super.key});

  /// The presenter of the start of the app.
  final BootCubit<T> cubit;

  /// The version of the app.
  final String version;

  @override
  State<BootScreen<T>> createState() => _BootScreenState<T>();
}

class _BootScreenState<T extends Object> extends State<BootScreen<T>> {
  /// Whether the read error has shown.
  bool _failed = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: BlocBuilder<BootCubit<T>, BootState<T>>(
        bloc: widget.cubit,
        builder: (context, state) {
          _failed = _failed || state is BootFailed<T>;
          return HexaFadeSwap(
            duration: state is BootFailed<T>
                ? AppMotion.readError
                : AppMotion.retryLoading,
            curve: state is BootFailed<T> ? Curves.easeInOut : Curves.easeOut,
            child: switch (state) {
              BootFailed() => _ReadError(
                key: BootKeys.error,
                onRetry: () => unawaited(widget.cubit.start()),
                onWithoutSaving: () =>
                    unawaited(widget.cubit.playWithoutSaving()),
              ),
              BootLoading(:final progress) => _Loading(
                key: BootKeys.loading,
                progress: progress,
                version: widget.version,
                arrives: !_failed,
              ),
              // The app fades this screen out as soon as it is ready.
              BootReady() => _Loading(
                key: BootKeys.loading,
                progress: 1,
                version: widget.version,
                arrives: !_failed,
              ),
            },
          );
        },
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
  const _Loading({
    required this.progress,
    required this.version,
    required this.arrives,
    super.key,
  });

  final double progress;
  final String version;

  /// Whether it comes in piece by piece: only the first time.
  final bool arrives;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final soft = HexaColors.of(context).inkSoft;
    final status = texts.loadingStatus((progress * 100).round());
    return _Page(
      children: [
        const SizedBox(height: _loadingTop),
        HexaEntrance(
          duration: AppMotion.splashBlob,
          curve: Curves.easeOutCubic,
          scaleFrom: _blobScale,
          arrives: arrives,
          child: HexaBlob(
            radius: _loadingBlobRadius,
            size: _loadingBlob,
            child: HexaEntrance(
              delay: AppMotion.splashAbiDelay,
              duration: AppMotion.splashAbi,
              curve: Curves.easeOutBack,
              rise: _abiRise,
              arrives: arrives,
              child: HexaAbiSip(
                motion: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                    ? AbiSipMotion.calm
                    : AbiSipMotion.sipping,
                label: texts.loadingAbiLabel,
                size: _loadingAbi,
              ),
            ),
          ),
        ),
        const SizedBox(height: HexaSpacing.s24),
        _comingText(
          arrives,
          Semantics(
            header: true,
            child: Text(
              texts.appTitle,
              textAlign: TextAlign.center,
              style: HexaTypography.display,
            ),
          ),
        ),
        const SizedBox(height: HexaSpacing.s8),
        _comingText(
          arrives,
          Text(
            texts.homeTagline,
            textAlign: TextAlign.center,
            style: HexaTypography.body.copyWith(color: soft),
          ),
        ),
        const Spacer(),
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
        const SizedBox(height: _versionGap),
        Text(
          texts.settingsVersion(version),
          style: HexaTypography.note.copyWith(color: soft),
        ),
        const SizedBox(height: HexaSpacing.s32),
      ],
    );
  }

  static Widget _comingText(bool arrives, Widget child) => HexaEntrance(
    delay: AppMotion.splashTextDelay,
    duration: AppMotion.splashText,
    rise: _textRise,
    arrives: arrives,
    child: child,
  );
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
        const SizedBox(height: _errorTop),
        HexaBlob(
          radius: _errorBlobRadius,
          size: _errorBlob,
          child: HexaAbiSip(
            motion: AbiSipMotion.still,
            label: texts.loadErrorAbiLabel,
            size: _errorAbi,
          ),
        ),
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
        const Spacer(),
        _comingButton(
          delay: Duration.zero,
          child: HexaPillButton(
            key: BootKeys.retry,
            text: texts.retryAction,
            icon: HexaIconName.retry,
            onPressed: onRetry,
          ),
        ),
        const SizedBox(height: HexaSpacing.s16),
        _comingButton(
          delay: AppMotion.errorButtonStagger,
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

  static Widget _comingButton({
    required Duration delay,
    required Widget child,
  }) => HexaEntrance(
    delay: delay,
    duration: AppMotion.errorButton,
    curve: Curves.easeOutCubic,
    rise: _buttonRise,
    child: SizedBox(width: double.infinity, child: child),
  );
}
