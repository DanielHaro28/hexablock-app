/// The motion tokens of the design (D-66, `docs/design/sistema/README.md`,
/// "Movimiento"). Like the colors and the sizes, they live in the theme so
/// the interface stories (T-05) adjust them in one place.
abstract final class AppMotion {
  /// How long a placed piece takes to land: 180 ms.
  static const place = Duration(milliseconds: 180);

  /// How long a transfer or a slide takes: 200 ms.
  static const transfer = Duration(milliseconds: 200);

  /// How long a piece of the tray takes to turn: it slides like a transfer,
  /// 200 ms ease-out (HF-03).
  static const rotate = transfer;

  /// How long the fade that replaces a spin or a bounce takes when the
  /// device asks to reduce motion: 180 ms.
  static const reducedFade = Duration(milliseconds: 180);

  /// Between two tiles of the same transfer, which move one by one: 40 ms.
  static const tileInterval = Duration(milliseconds: 40);

  /// How long a cleared line or stack takes to leave the board: 240 ms.
  static const clear = Duration(milliseconds: 240);

  /// Hold a Sort modifier notice briefly before continuing the cascade.
  static const sortModifierNotice = Duration(milliseconds: 900);

  /// How long a merged tile pops and flashes after sliding: 160 ms.
  static const mergePop = Duration(milliseconds: 160);

  /// How long a newly spawned tile takes to appear: 140 ms.
  static const spawn = Duration(milliseconds: 140);

  /// How long a blocked-swipe micro-nudge bounces back: 180 ms.
  static const nudge = Duration(milliseconds: 180);

  /// Stagger interval between tray slots entering on refill: 60 ms.
  static const trayStagger = Duration(milliseconds: 60);

  /// How long the completion shimmer wave sweeps across a finished board:
  /// 420 ms.
  static const victoryWave = Duration(milliseconds: 420);

  /// How long a score marker takes to count up and bump: 260 ms.
  static const scoreCount = Duration(milliseconds: 260);

  /// How long an end-of-game sheet takes to slide and fade in: 220 ms.
  static const sheetEnter = Duration(milliseconds: 220);

  /// How long a short notice, such as the one of a locked level, stays: 3 s
  /// (D-198).
  static const notice = Duration(seconds: 3);

  // Screen S01, loading and read error (`pantalla-carga.md`, «Animación»).

  /// How long the hexagon behind Abi takes to come in: 240 ms.
  static const splashBlob = Duration(milliseconds: 240);

  /// When Abi starts to come in: 80 ms.
  static const splashAbiDelay = Duration(milliseconds: 80);

  /// How long Abi takes to come in: 200 ms.
  static const splashAbi = Duration(milliseconds: 200);

  /// When the name and the tagline start to come in: 160 ms.
  static const splashTextDelay = Duration(milliseconds: 160);

  /// How long the name and the tagline take to come in: 200 ms.
  static const splashText = Duration(milliseconds: 200);

  /// How long each step of the loading bar takes: 180 ms.
  static const loadingStep = Duration(milliseconds: 180);

  /// How long the loading screen takes to fade to the home screen: 200 ms.
  static const splashExit = Duration(milliseconds: 200);

  /// How long the change to the read error takes: 220 ms.
  static const readError = Duration(milliseconds: 220);

  /// How long «Reintentar» takes to go back to the loading screen: 180 ms.
  static const retryLoading = Duration(milliseconds: 180);

  /// How long a button of the read error takes to come in: 220 ms.
  static const errorButton = Duration(milliseconds: 220);

  /// Between the two buttons of the read error: 40 ms.
  static const errorButtonStagger = Duration(milliseconds: 40);
}
