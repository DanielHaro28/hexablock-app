# Honeycomb Buzzle · Flutter app

[![CI](https://github.com/DanielHaro28/hexablock-app/actions/workflows/ci.yml/badge.svg)](https://github.com/DanielHaro28/hexablock-app/actions/workflows/ci.yml)
[![Release](https://github.com/DanielHaro28/hexablock-app/actions/workflows/release.yml/badge.svg)](https://github.com/DanielHaro28/hexablock-app/actions/workflows/release.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.50.0-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.14.0-0175C2?logo=dart)
[![Tests](https://img.shields.io/badge/tests-unit%20%C2%B7%20contract%20%C2%B7%20widget-116267)](#running-tests)
[![License](https://img.shields.io/badge/license-MIT-58419A)](LICENSE)

Honeycomb Buzzle (formerly HexaBlock Suite) is a set of four puzzle games that share one Dart engine. The repositories and packages keep the `hexablock` name. Play locally on Android or connect to [hexablock-api](https://github.com/DanielHaro28/hexablock-api) for accounts, level downloads, progress sync and leaderboards.

[Demo](#demo) · [Getting started](#getting-started) · [Architecture](#architecture) · [Generic engine](#generic-engine) · [Design patterns](#design-patterns) · [Tests](#running-tests)

## Description

The app evaluates moves, scores turns and saves games on the device. Each variant supplies its own rules and state. The engine handles the turn sequence, game phases and event delivery, so a change to the way tiles merge stays in Hexa Merge.

## Demo

| Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|:---:|:---:|:---:|:---:|
| ![Lines after placing a piece](docs/screenshots/lines.png) | ![Fit level one and its two pieces](docs/screenshots/fit.png) | ![Sort stacks and level goals](docs/screenshots/sort.png) | ![Merge after a swipe worth 12 points](docs/screenshots/merge.png) |
| Place pieces to clear lines. | Fill the figure with the given pieces. | Group matching discs to meet the goals. | Slide equal tiles together to double their value. |

These captures use the Flutter game screens with deterministic widget test data.

## Tech stack

| Responsibility | Technology |
|---|---|
| Game logic | Dart workspace packages for the engine, topologies, variants and use cases |
| Presentation | Flutter, flutter_bloc, Material UI, English and Spanish localization |
| Local data | Drift on SQLite, shared_preferences and flutter_secure_storage |
| Network | Dio over HTTPS, connectivity_plus and a persistent sync outbox |
| Composition and audio | get_it and audioplayers |

## Getting started

### Versions

Use Flutter **3.50.0** with Dart **3.14.0**, JDK **17**, the Android SDK and an Android **8.0** (API 26) or newer device or emulator. Contributors also need Node.js **22.12+** for the commit hooks. The [CI workflow](.github/workflows/ci.yml) pins the build tools.

### Run locally

1. Clone the app and install the workspace dependencies from the repository root.

   ```bash
   git clone https://github.com/DanielHaro28/hexablock-app.git
   cd hexablock-app
   npm ci
   flutter pub get --enforce-lockfile
   ```

2. Start the emulator or connect a phone. Check that Flutter detects it.

   ```bash
   flutter doctor
   flutter devices
   ```

3. Launch the app with the bundled levels.

   ```bash
   cd app
   flutter run
   ```

### Run on Flutter Web

Play the published web build at <https://danielharo28.github.io/hexablock-app/>.

The browser target reuses the same engine, use cases, presenters and screens. `app/web/` bundles `sqlite3.wasm` (`3.9.2`) and `drift_worker.js` (`2.35.4`) matching `pubspec.lock`.

```bash
# From app/ (offline guest mode, no API)
flutter run -d chrome

# From app/ (connected to a deployed HTTPS API)
flutter run -d chrome --dart-define=API_BASE_URL=https://api.example.com

# Production bundle for GitHub Pages subpath
flutter build web --release --base-href /hexablock-app/ --dart-define=API_BASE_URL=https://api.example.com
```

Browser notes and limitations:

- **Audio autoplay:** Browsers block audio before the first user gesture; `AudioScope` retries starting background music on the first pointer interaction without blocking app startup.
- **Local persistence:** Drift uses OPFS or IndexedDB via `sqlite3.wasm` and `drift_worker.js`. If the browser blocks persistent storage and falls back to in-memory WASM, `openApp` triggers the recovery screen (`Retry` / `Play without saving`), and `HomeScreen` displays a visible notice while in-memory mode is active.
- **Session storage:** `LocalSessionStore` uses `FlutterSecureStorage` (WebCrypto AES-GCM in `localStorage`, requiring HTTPS or `localhost`). In without-saving mode, `MemorySessionStore` keeps state only in memory and `OfflineApiClient` is selected even when `API_BASE_URL` is configured, so the player can play locally while online sign-in and sync are disabled.
- **Networking on Web:** `DioApiClient` isolates `dart:io` (`HttpException`) behind a conditional import, rejects transparent browser redirects (`response.isRedirect`), and treats CORS/connection errors as retryable when `API_BASE_URL` is configured.
- **Responsive shell:** Desktop viewports wider than `840` dp center the app at `520` dp max width with mouse and trackpad drag-scrolling enabled.

#### GitHub Pages deployment and rollback

1. In GitHub **Settings → Pages**, set **Source** to **GitHub Actions** and ensure the `github-pages` environment is allowed to deploy from `main`.
2. Set the repository variable `API_BASE_URL` (for example `https://api.example.com`, without a trailing path) in **Settings → Secrets and variables → Actions → Variables**.
3. On pull requests, the `web` job in `.github/workflows/ci.yml` builds `app/build/web` and verifies it under `/hexablock-app/` without publishing. On `push` to `main`, `deploy-pages` publishes only after `flutter` and `web` pass.
4. **Rollback / redeploy last valid version:** Open **Actions → ci** for the last known-good commit on `main` and click **Re-run all jobs** (or `git revert` the breaking commit on `main` and push so CI builds and deploys the previous state).

### Connect to the API

With no URL, the app selects `OfflineApiClient` and opens no network connections to the backend. To enable online services, supply the HTTPS origin of your deployed API at build time. Replace the example host and omit the path.

```bash
# From app/
flutter run --dart-define=API_BASE_URL=https://api.example.com
```

The [composition root](https://github.com/DanielHaro28/hexablock-app/blob/main/app/lib/config/dependencies.dart) selects the client. The URL is public configuration. Keep credentials out of build arguments.

## Architecture

[![HexaBlock layers and external services](docs/diagrams/d2/architecture.svg)](docs/diagrams/d2/architecture.svg)

[Open the Clean Architecture diagram](docs/diagrams/d2/architecture.svg) · [Browse dependencies by class](docs/diagrams/d2/dependencies.md) · [Dart extractor](docs/diagrams/d2/boundaries.dart) · [SVG generator](docs/diagrams/d2/architecture.py)

Read each sector from the outside in. The arrows connect groups of responsibilities. The four corner panels summarize shared components. Dark labels show example integrations, which several sectors can share. The diagram groups all use cases and omits the `UseCase` suffix. The linked index lists individual static references, including those in top-level functions.

A move starts in a Flutter screen. `GameCubit` sends the command to `ApplyMoveUseCase`, which plays it on the typed `GameSession` held by `ActiveGameSession`. The engine asks the current rules to resolve the turn. `GameProjector` turns the result into engine-free projections, and the variant's presenter maps them to the view models the screen draws. Storage goes through `ISavedGameRepository<TState>`, so the use case can save a turn without importing Drift.

### Class diagrams by layer

Each diagram groups classes by module and shows relationships within its layer. Open the SVG in a separate tab and zoom in to read members. Hollow triangles indicate inheritance or, with a dashed line, interface implementation. A class that implements an interface from another layer names it in its header, as in `«implementa IProgressRepository»`. Diamonds mark aggregation (open) or composition (filled).

#### 1 · Domain

Board geometry, turn rules, game phases, history and the four variant families.

[![1 · Domain class diagram](docs/diagrams/d2/01-domain.svg)](docs/diagrams/d2/01-domain.svg)

[Domain SVG](docs/diagrams/d2/01-domain.svg) · [D2](docs/diagrams/d2/01-domain.d2)

#### 2 · Application

Commands, use cases, ports and aspects in `hexa_application`, plus the active game session, its lifecycle and progress coordinators, and the presentation projections.

[![2 · Application class diagram](docs/diagrams/d2/02-application.svg)](docs/diagrams/d2/02-application.svg)

[Application SVG](docs/diagrams/d2/02-application.svg) · [D2](docs/diagrams/d2/02-application.d2)

#### 3 · Interface adapters

Cubit presenters, game presenters and view models per variant, local repositories over storage interfaces, state codecs, level mappers and HTTP gateways.

[![3 · Interface adapters class diagram](docs/diagrams/d2/03-adapters.svg)](docs/diagrams/d2/03-adapters.svg)

[Adapters SVG](docs/diagrams/d2/03-adapters.svg) · [D2](docs/diagrams/d2/03-adapters.d2)

#### 4 · Frameworks and infrastructure

Flutter screens, variant registration, storage drivers (Drift, assets, preferences, secure storage and the in-memory set), platform and network implementations. Design-system widgets are left out.

[![4 · Frameworks and infrastructure class diagram](docs/diagrams/d2/04-frameworks.svg)](docs/diagrams/d2/04-frameworks.svg)

[Frameworks SVG](docs/diagrams/d2/04-frameworks.svg) · [D2](docs/diagrams/d2/04-frameworks.d2)

Source dependencies point inward. For example, `HttpProgressGateway` implements the application port `IProgressGateway` and uses the adapter interface `ApiClient`. The outer layer supplies `DioApiClient` or `OfflineApiClient`. The [architecture check](tool/check_architecture.dart) guards the package boundaries.

## Generic engine

[`GameEngine<C, TCell, TMove, TState>`](packages/hexa_engine/lib/src/game/game_engine.dart) keeps the types of a turn consistent from the board to the result. Each [variant family](packages/hexa_engine/lib/src/session/variant_family.dart) binds the last three parameters and keeps the coordinate type generic.

| Variant | Cell content | Move | State |
|---|---|---|---|
| [Lines](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_lines/hexa_lines_factory.dart) | `PieceColor` | `LinesMove<C>` | `LinesState<C>` |
| [Fit](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_fit/hexa_fit_factory.dart) | `PieceId` | `FitMove<C>` | `FitState<C>` |
| [Sort](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_sort/hexa_sort_factory.dart) | `ColorStack` | `SortMove<C>` | `SortState<C>` |
| [Merge](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_merge/hexa_merge_factory.dart) | `Tile` | `MergeMove<C>` | `MergeState<C>` |

### Type constraints

| Bound | Why the engine needs it |
|---|---|
| `C extends Coord` | A board indexes cells by coordinate. Value equality and stable hashes make lookups reliable. The topology contract tests check that behavior. `HexBoard<TCell>` specializes `Board<HexCoord, TCell>`. |
| `TCell extends Object` | Contents cannot be null, so `cell(coord) == null` unambiguously means an empty cell. |
| `TState extends GameState<C, TCell>` | The engine can read a board of the right type and its score. Result containers that only carry the state can leave it unbounded. |
| `TMove`, `TPiece` | Rules interpret moves and piece sources produce values. Neither operation requires a shared move or piece superclass. |
| `TEvent`, `TAttempt` | A scoring policy understands its own events. A progress model compares its own attempts, such as a score or a level result. |
| `T extends Mergeable<T>` | The [slide resolver](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_merge/slide_merge_resolver.dart) combines two values of the same type and gets that type back. `Tile` defines when a pair can merge and how much it scores. |

### Extensibility

[![Extension points for game variants and board geometries](docs/diagrams/d2/extensibility.svg)](docs/diagrams/d2/extensibility.svg)

[Open the extension diagram](docs/diagrams/d2/extensibility.svg) · [D2 source](docs/diagrams/d2/extensibility.d2) · [Step-by-step guide](docs/EXTENSIBILITY.md)

To add a fifth game, implement its family, state, moves and rules in `hexa_variants`. Supply a codec, configuration mapper and screen, then register a `VariantModule` or `LevelVariantModule`. Board geometry changes independently through `GridTopology<C>` and its matching layout.

## Design patterns

The examples below are short excerpts from the linked Dart files.

| Creational pattern | Code | Why it fits |
|---|---|---|
| [Abstract Factory](packages/hexa_engine/lib/src/session/variant_family.dart) | `GameSession<C, TCell, TMove, TState> createSession(NewGameOptions options);` | A family creates a session whose state, rules and moves agree at compile time. |
| [Builder](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_fit/fit_level.dart) | `FitLevel<C> build()` | The mapper adds the figure, pieces and solution before the builder validates the whole level. |
| [Singleton scope](https://github.com/DanielHaro28/hexablock-app/blob/main/app/lib/config/dependencies.dart) | `..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())` | Repositories share a database connection with one owner responsible for closing it. |

| Structural pattern | Code | Why it fits |
|---|---|---|
| [Composite](packages/hexa_engine/lib/src/board/shape.dart) | `final List<Shape<C>> parts;` | A cell and a group of cells support the same shape transformations. |
| [Decorator](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_application/lib/src/aspects/aspect_chain.dart) | `wrapped = RetryAspect(wrapped, retry, _delay, _logger, name: name);` | A network use case gains retries without changing its command or result. |
| [Adapter](https://github.com/DanielHaro28/hexablock-app/blob/main/app/lib/adapters/gateways/http_auth_gateway.dart) | `final class HttpAuthGateway implements IAuthGateway` | The gateway converts credentials and HTTP responses into application types. |
| [Facade](https://github.com/DanielHaro28/hexablock-app/blob/main/app/lib/frameworks/audio/audio_facade.dart) | `void play(SoundId sound)` | Screens request an effect while the facade coordinates the audio device and preferences. |
| [Proxy](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_application/lib/src/aspects/leaderboard_cache_proxy.dart) | `final result = await inner.execute(command);` | A successful request refreshes the cache. Eligible network failures can fall back to a saved ranking. |

| Behavioral pattern | Code | Why it fits |
|---|---|---|
| [Strategy](packages/hexa_engine/lib/src/game/game_engine.dart) | `return _rules.playTurn(_state, move);` | The same engine can place a piece, sort a stack or slide tiles by delegating to the injected rules. |
| [Template Method](packages/hexa_engine/lib/src/game/game_rules.dart) | `final resolved = resolve(applied.state);` | The base class fixes the order of validation, application, resolution and evaluation. Each variant supplies the steps. |
| [Observer](packages/hexa_engine/lib/src/game/game_engine.dart) | `Stream<GameEvent<C>> get events => _async.stream;` | Multiple listeners can react to a turn without the engine depending on them. |
| [Command and Memento](packages/hexa_engine/lib/src/undo/move_command.dart) | `void undo(Restorable<TState> engine) => engine.restore(before);` | Each command retains the previous and next state, so undo and redo can restore random outcomes exactly. |
| [State](packages/hexa_engine/lib/src/game/game_phase.dart) | `bool get acceptsMoves => false;` | The default phase rejects moves. Playing opts in, while a paused game stays protected. |
| [Iterator](packages/hexa_engine/lib/src/board/board.dart) | `cells.where((coord) => !_contents.containsKey(coord))` | Callers can traverse empty coordinates without reading the backing map. |

## SOLID principles

| Principle | Example from the app | Design decision |
|---|---|---|
| Single responsibility | [MoveCommand](packages/hexa_engine/lib/src/undo/move_command.dart) calls `engine.restore(before)`. | A command restores one turn. `UndoHistory` decides which turn to undo and how many to keep. |
| Open/closed | [HexaFitFactory](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_variants/lib/src/hexa_fit/hexa_fit_factory.dart) implements `VariantFamily<C, PieceId, FitMove<C>, FitState<C>>`. | Another factory can introduce new rules while `StartGameUseCase` continues to call the same interface. |
| Liskov substitution | [OfflineApiClient](https://github.com/DanielHaro28/hexablock-app/blob/main/app/lib/frameworks/network/offline_api_client.dart) returns `Future.error(const NetworkException())` when a request cannot reach the network. | Both the offline and Dio implementations follow the failure contract expected by the gateways. They can swap without callers checking the client type. |
| Interface segregation | [IMonotonicClock](packages/hexa_engine/lib/src/time/monotonic_clock.dart) exposes `int nowMillis();`. | A game timer only needs elapsed time. The application adds `DateTime now()` for session expiry and dated records. |
| Dependency inversion | [SaveProgressUseCase](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_application/lib/src/use_cases/save_progress_use_case.dart) declares `final IProgressRepository _progress;`. | The application owns the storage contract. The composition root injects the Drift implementation. |

## AOP

[AspectChain](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_application/lib/src/aspects/aspect_chain.dart) builds a chain of typed decorators around [ICommandService](https://github.com/DanielHaro28/hexablock-app/blob/main/packages/hexa_application/lib/src/command_service.dart). Each decorator accepts the same command and returns the same result type as the service it wraps.

```dart
abstract interface class ICommandService<TCommand, TResult> {
  Future<Either<AppFailure, TResult>> execute(TCommand command);
}
```

From the caller inward, the chain runs in this order.

1. **Session** checks the account before protected operations such as progress sync.
2. **Retry** applies the selected network policy. Authentication operations use a connection-only policy.
3. **Logging** records each attempt and redacts sensitive fields.
4. **Metrics** measures the attempt and checks its optional time budget.
5. **Exceptions** translates thrown failures into `Left(AppFailure)` before they reach the outer decorators.

Only exception handling is unconditional. Placing retry outside metrics keeps the wait between attempts out of the measured execution time. The shared interface lets the composition root configure these concerns across all four games.

## Running tests

Run these checks from the repository root with the workspace dependencies installed.

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run tool/check_architecture.dart

# Unit and contract tests, followed by Flutter widget tests
for dir in packages/* testing/* app; do
  if [ -d "$dir/test" ]; then
    (cd "$dir" && flutter test --coverage) || exit 1
  fi
done

dart run tool/coverage_gate.dart
dart run tool/check_examples_covered.dart
```

For a quick check of the shared engine, run `(cd packages/hexa_engine && flutter test)`. For screen behavior, run `(cd app && flutter test test/frameworks/ui)`.

## Documentation

- [Application architecture](docs/architecture/ARQ-01-APP-GENERAL.md) and [engine design](docs/architecture/ARQ-02-MOTOR.md)
- [Extension guide](docs/EXTENSIBILITY.md) and [engineering decisions](docs/DECISIONES.md)
- [Project documentation index](docs/README.md) and [backend repository](https://github.com/DanielHaro28/hexablock-api)

To regenerate all six linked diagrams, install D2 0.11.0 and Python 3.9+, complete the Flutter setup above and run [`docs/diagrams/d2/render.sh`](docs/diagrams/d2/render.sh) from the repository root. Review the SVGs alongside their editable sources.

The architecture extractor resolves Dart references in production code, skipping generated Drift and localization files. It tracks directly referenced types and member owners, not runtime calls or transitive dependencies. To check the architecture files without rewriting them, run the following from the workspace root after Flutter setup.

```sh
dart docs/diagrams/d2/boundaries.dart | python3 docs/diagrams/d2/architecture.py --check
```

## AI usage documentation

The team uses Claude and Claude Code for planning, implementation and review. Codex assisted with this README, the diagram split and the screenshot checks. [AI_USAGE.md](AI_USAGE.md) records tasks, prompts, results, review status and limitations. Document significant AI assistance in the same pull request as the work.

## Contributing

1. Create a focused branch from an up-to-date `main`, for example `feat/fit-rotation` or `docs/engine-guide`.
2. Write tests using Arrange, Act, Assert and names such as `should_reject_move_when_paused`. Keep variant and topology details outside the engine and application packages.
3. Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) in English for commits and the pull request title, for example `fix(merge): prevent a second merge in one turn`.
4. Run the checks above. Open a pull request against `main` using the [PR template](.github/pull_request_template.md). Link the issue, identify the affected rules, update documentation and complete the review checklist before merging.

## Continuous integration and releases

[CI](.github/workflows/ci.yml) checks the PR title, formatting, generated code, static analysis, architecture, tests, coverage, a debug APK, and the Flutter Web release bundle under `/hexablock-app/` (deploying to GitHub Pages on `main`). [Documentation checks](.github/workflows/docs-check.yml) validate shared documents, examples and contracts.

A `vX.Y.Z` tag on a commit of `main` triggers the [release workflow](.github/workflows/release.yml). Download signed APKs from [GitHub Releases](https://github.com/DanielHaro28/hexablock-app/releases). For a crash report, include the release version and reproduction steps. See the [testing guide](docs/testing/ESTRATEGIA-PRUEBAS.md) for symbolication.

<details>
<summary>Release configuration for maintainers</summary>

Set the public `API_BASE_URL` variable to the deployed HTTPS origin in the `release` environment. Restrict the environment to release tags and configure these secrets.

| Secret | Content |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded upload keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Signing key alias |
| `ANDROID_KEY_PASSWORD` | Signing key password |

Create the signing key once outside the repository. Keep an offline backup for future updates.

```bash
keytool -genkeypair -v -keystore hexablock-release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias hexablock
base64 -w 0 hexablock-release.jks
```

</details>

## License

Released under the [MIT License](LICENSE). Bundled fonts and audio retain their respective licenses.
