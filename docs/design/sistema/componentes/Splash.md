# Splash

Splash is the S01 screen: loading, with Abi sipping her tea, and the read error, with the same Abi still.

**Provide:** `state` (`loading` default, or `error`), `progress` (0–100) and `status` while loading; `onRetry`, `onSecondary` on error. Every text has a prop with a Spanish default; in the app pass the ARB strings: `homeTagline` «Rompecabezas para una tarde tranquila» / «Puzzles for a quiet afternoon», `loadingStatus` «Abriendo tu panal… 68 %» / «Opening your hive… 68%», `loadErrorTitle` «No pudimos leer tu progreso» / «We couldn’t read your progress», `loadErrorMessage`, `loadErrorUntouched`, `retryAction` «Reintentar» / «Try again», `loadErrorPlayWithoutSaving` «Jugar sin guardar» / «Play without saving» (decided by the team, D-145) and `loadErrorNotSaved`.

- Loading: 152 top, a 280×310 hexagonal `blob` (R 150, corners at 20% of R) with Abi 200, name in `display`, tagline in `body` `ink-soft`, HoneyProgressBar, live status in `note-strong`, version in `note`. No buttons.
- Entrance: blob 0–240 ms (scale 0,92 → 1 + fade), Abi 80–280 ms (up 12 dp, easeOutBack), texts 160–360 ms.
- Abi's sip: six 200 ms frames looping every 1 200 ms from 300 ms — rest with steam, antennae wiggle, happy eyes, wings open, cup tilts to sip, rest. Only parts of the existing drawing move; no glows or gradients.
- Error: 88 top, 210×230 blob with Abi 170, still (no steam, sparkle or loop); title `title` with `role="alert"`, message `body`, StatChip with `success` border, two full-width PillButtons in the thumb zone, note in `note`.
- Reduce motion (`reduced` or the OS setting): fades only (180 ms), Abi still with her steam visible.
