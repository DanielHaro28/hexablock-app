# ARQ-03 — Arquitectura detallada de la app (Paso 4)

| Campo | Valor |
|---|---|
| Estado | **Decidido (19-11-2026)**: D-38 a D-43 (`docs/DECISIONES.md`); precisado el 26-11-2026 por D-160 a D-163, el 27-11-2026 por D-170 a D-173, el 28-11-2026 por D-174 y D-175 y el 30-11-2026 por D-167 y D-182 a D-184, y el 03-12-2026 por D-200, D-201, D-203 y D-204 |
| Fecha | 2026-11-19 |
| Repositorio | `hexablock-app` (`docs/architecture/ARQ-03-APP-DETALLE.md`) |
| Parte de | `ARQ-01-APP-GENERAL.md` (dónde vive cada pieza) y `ARQ-02-MOTOR.md` (cómo es el motor por dentro) |
| Fija | Forma de los casos de uso, manejo de errores, firmas de casos de uso y puertos, adaptadores, aspectos AOP y su orden, *composition root*, mapa completo de patrones y ejemplos de SOLID |
| No fija | Tablas de Drift (`ARQ-04-APP-DATOS.md`), JSON de niveles y `openapi.yaml` (`docs/contracts/`), ambos del Paso 5 |
| Diagramas | `docs/diagrams/clases*.puml` (PlantUML: general y tres de detalle, D-76), `capas.mmd` y `extensibilidad.mmd` (Mermaid) |

> Los esbozos de Dart siguen sin compilar (no hay SDK en la planificación); se validan en el *spike* de TEC-01, junto con los de `ARQ-02-MOTOR.md`. El código va en inglés.

---

## 1. Forma de los casos de uso (D-38, D-160)

Todos los casos de uso **y todos los aspectos** implementan **la misma interfaz**, con un solo método: el `ICommandService<TCommand>` del capítulo 10 de *Dependency Injection Principles, Practices, and Patterns* (Seemann y van Deursen). Así un aspecto se escribe una vez y envuelve a cualquiera (enunciado §3.5), y como tiene el mismo tipo que lo que envuelve, los aspectos se encadenan sin cambiar de forma.

```dart
// hexa_application/lib/src/command_service.dart
abstract interface class ICommandService<TCommand, TResult> {
  Future<Either<AppFailure, TResult>> execute(TCommand command);
}

// hexa_application/lib/src/either.dart
sealed class Either<L, R> { const Either(); }
final class Left<L, R> extends Either<L, R> { const Left(this.value); final L value; }   // what went wrong
final class Right<L, R> extends Either<L, R> { const Right(this.value); final R value; } // what it produced

extension EitherOperations<L, R> on Either<L, R> {                     // D-170
  T fold<T>(T Function(L failure) onLeft, T Function(R value) onRight); // both sides to one value
  Either<L, T> map<T>(T Function(R value) transform);                  // functor
  Either<L, T> flatMap<T>(Either<L, T> Function(R value) next);        // monad: Right is the unit
}
```

`Either` es una **mónada** (D-170): `Right` es la unidad, `flatMap` encadena un paso que puede fallar y `map` transforma el valor; un `Left` pasa sin cambios por los dos, así que el primer fallo corta la cadena, y `fold` reduce los dos lados a un valor. Las pruebas comprueban las leyes del funtor y de la mónada. Son una extensión y no métodos de la clase porque las clases genéricas de Dart son covariantes: un `Left<NetworkFailure, int>` visto como `Either<AppFailure, int>` comprobaría en ejecución el `next` de un método contra `Either<NetworkFailure, int>` y lanzaría un `TypeError`; la extensión toma `L` y `R` del tipo estático. Dentro de un caso de uso casi no hace falta, porque los puertos lanzan y no devuelven `Either` (D-161); sirve a quien recibe el resultado, como un Cubit que lo transforma con `map` o arma su estado con `fold`, y la pantalla puede seguir usando el `switch` exhaustivo. Los pasos son síncronos: encadenar dos casos de uso, que devuelven `Future<Either>` (por ejemplo, guardar el progreso y después sincronizarlo), pide una versión asíncrona, que se agrega cuando la necesite el primero que lo haga.

- La entrada es **un** objeto, el comando: una clase de entrada o un *record* (`(gameKey: ..., page: 1)`). Si no hace falta entrada, el tipo es el *record* vacío `()`.
- En lugar del `void` del libro, devuelve `Either` con el fallo fijo en `AppFailure` (D-160): los casos de uso devuelven valores (D-32: los eventos de un movimiento) y una sola abstracción sirve a los que cambian el estado y a los que solo leen, así que cada aspecto se escribe una vez y no una por abstracción. Las clases conservan su nombre (`StartGameUseCase`, `ApplyMoveUseCase`…).
- **Comandos y consultas (CQS).** El capítulo 10 aplica la separación de comandos y consultas: `ICommandService<TCommand>` es para los comandos, que cambian el estado y no devuelven nada, y deja las consultas, que solo leen, para otra abstracción. Aquí una sola interfaz sirve a las dos, a propósito (D-160): `GetProgressUseCase` y `CheckMoveUseCase` solo leen, pero tienen el mismo tipo que `ApplyMoveUseCase` y `SaveProgressUseCase`, así que cada aspecto se escribe una vez. El costo es que el tipo no distingue una lectura de una escritura: un aspecto que solo valga para escrituras (por ejemplo, una auditoría) o solo para lecturas (una caché) se elige por caso de uso en el *composition root*, como hoy el registro y las métricas, y la matriz de §5.3 dice qué hace cada uno (columna «Lee / escribe»). Se conserva el nombre del libro, y no `IUseCase`, para que el código se pueda seguir hasta sus listados.
- `execute` devuelve un `Future` aunque el trabajo sea síncrono (como `ApplyMoveUseCase`). Esperarlo cuesta una microtarea: la pantalla recibe el resultado antes del siguiente cuadro (D-32).
- Los casos de uso que trabajan con una partida son **genéricos** en los cuatro parámetros del motor: `ApplyMoveUseCase<C, TCell, TMove, TState>`. Se instancian una vez por partida, en el `VariantModule` de la variante (ARQ-02 §3.1), y nunca nombran una variante (RNF-07).

## 2. Errores (D-39, D-161)

**Los adaptadores lanzan.** Los adaptadores (capas 3 y 4) traducen los errores técnicos (de dio, de Drift, de la plataforma) a excepciones de la aplicación y las lanzan. El caso de uso no las atrapa: queda sin `try`.

**Los casos de uso devuelven.** Si una regla propia lo impide, el caso de uso devuelve `Left(RuleFailure(code))`: nunca lanza por una regla. Si todo sale bien, devuelve `Right(valor)`. Solo un invariante roto (un error de programación, como la forma del progreso que no coincide en `SaveProgressUseCase`) lanza, y termina en `UnexpectedFailure`.

**Hacia la pantalla, siempre un `Either`.** `ExceptionAspect`, el aspecto más interno (§5), convierte cualquier excepción en un `Left` y deja pasar sin cambios lo que devuelve el caso de uso. La pantalla hace un `switch` exhaustivo sobre el `Either` y sobre el `AppFailure`.

```dart
// hexa_application/lib/src/errors.dart
sealed class AppException implements Exception { const AppException(); }
final class NetworkException extends AppException { const NetworkException({this.timeout = false, this.retryAfter}); final bool timeout; final Duration? retryAfter; } // retryAfter: only a 429 (D-182)
final class SessionExpiredException extends AppException { const SessionExpiredException(); }
final class ConflictException extends AppException { const ConflictException(this.code); final String code; }
final class ValidationException extends AppException { const ValidationException(this.fields); final Map<String, String> fields; }
final class PersistenceException extends AppException { const PersistenceException(); }

sealed class AppFailure { const AppFailure(); }
final class NetworkFailure extends AppFailure { const NetworkFailure({this.timeout = false, this.retryAfter}); final bool timeout; final Duration? retryAfter; bool get tooManyRequests => retryAfter != null; } // D-182 to D-184
final class SessionFailure extends AppFailure { const SessionFailure({required this.expired}); final bool expired; }
final class ConflictFailure extends AppFailure { const ConflictFailure(this.code); final String code; }
final class ValidationFailure extends AppFailure { const ValidationFailure(this.fields); final Map<String, String> fields; }
final class PersistenceFailure extends AppFailure { const PersistenceFailure(); }
final class RuleFailure extends AppFailure { const RuleFailure(this.code); final String code; } // returned by a use case, e.g. 'game-in-progress'
final class UnexpectedFailure extends AppFailure { const UnexpectedFailure(); } // programming error, already logged
```

| Dónde nace | Excepción | `Left` que ve la pantalla | Qué muestra |
|---|---|---|---|
| Gateway: sin red, una conexión que no abre a tiempo o un certificado inválido (la petición no salió) | `NetworkException` | `NetworkFailure` (después de los reintentos) | "Sin conexión; se sincronizará después" |
| Gateway: tiempo agotado, o la conexión se cortó después de enviar la petición (D-184) | `NetworkException(timeout: true)` | `NetworkFailure(timeout: true)` (después de los reintentos; `Register` y `Login` no lo reintentan, D-184) | "Sin conexión; se sincronizará después" |
| Gateway: 401 `invalid-credentials` del login (D-210) | `ValidationException({'': 'invalid-credentials'})` | `ValidationFailure` | Error del formulario entero, sin decir qué campo falló (SEC-API-02) |
| Gateway: 401 | `SessionExpiredException` | `SessionFailure(expired: true)` | Borra el token y pide iniciar sesión (SEC-MOB-04) |
| Aspecto de sesión: no hay JWT | — | `SessionFailure(expired: false)` | "Inicia sesión para sincronizar" |
| Aspecto de sesión: el JWT guardado venció (D-174) | — | `SessionFailure(expired: true)` | "Tu sesión expiró; inicia sesión para sincronizar" (RN-COM-87) |
| Gateway: 409 (`email-taken`, D-03, o `display-name-taken`, RN-COM-109) | `ConflictException(code)` | `ConflictFailure` | Mensaje del formulario junto al campo |
| Gateway: 400 con `errors` | `ValidationException` (por `pointer` y `code`) | `ValidationFailure` | Errores por campo |
| Gateway: 429 | `NetworkException(retryAfter: …)`, con lo que dice `Retry-After` (`Duration.zero` si falta o no se lee, D-183) | `NetworkFailure(retryAfter: …)`, con `tooManyRequests`: si se agotan los reintentos o si `Retry-After` pide más de 5 s, que no se reintentan (D-182, D-183) | "Demasiados intentos; vuelve a intentarlo en un momento" (D-183) |
| Gateway: 5xx, otro estado inesperado, respuesta de más de 4 MiB, que no es JSON o que no sigue el contrato de su ruta (D-204) | `NetworkException(timeout: true)`: la petición llegó al servidor (D-211) | `NetworkFailure(timeout: true)` (después de los reintentos; `Register` y `Login` no lo reintentan, D-184) | "Sin conexión; se sincronizará después"; en la selección de niveles, siguen los incluidos y los descargados |
| Repositorio: Drift falla | `PersistenceException` | `PersistenceFailure` | "No se pudo guardar"; el juego sigue (RNF-35) |
| Caso de uso: una regla lo impide | — (lo devuelve, D-161) | `RuleFailure` | Mensaje de la regla (p. ej., RN-COM-113) |
| `StartGame`: el nivel elegido ya no está (D-167) | — (lo devuelve) | `RuleFailure('level-not-found')` | "Este nivel ya no está disponible", con el botón "Volver a los niveles" (D-197); la lista se lee de nuevo al volver |
| Cualquier otra excepción | (error de programación) | `UnexpectedFailure` | Mensaje genérico; nunca un *stack* |

**Cliente HTTP (D-203, D-211).** Los gateways (capa 3) piden por `ApiClient.getJson(path, {query, authenticated})`, `postJson(path, body, {authenticated})` o `putJson(path, body, {authenticated})` (API-03) y nunca ven dio ni el token. `authenticated` es `true` solo en las operaciones que el contrato marca con `bearerAuth`: el progreso (`/v1/me/*`) y el ranking, donde es opcional y trae la posición `me` (RN-COM-106). `DioApiClient` (capa 4, `frameworks/network/`) es el Adapter de ADR-001: solo HTTPS hacia la URL base de `--dart-define=API_BASE_URL` (SEC-MOB-02, 03), sin redirecciones, con tiempos máximos (10 s para conectar, 15 s sin recibir datos, antes del primer byte y entre partes; 30 s en total, contra el goteo) y un tope de 4 MiB por respuesta, y traduce cada error según la tabla de arriba: una petición que salió y pudo llegar al servidor es `NetworkException(timeout: true)`, y solo la que nunca salió va sin `timeout` (D-184, D-211). Si hay sesión en `ISessionStore` y el pedido es `authenticated`, manda su token; a una operación pública, como `/v1/auth/login` o `/v1/levels`, nunca lo manda, así el token vencido de una cuenta que vuelve a iniciar sesión (D-237) no sale del teléfono (SEC-MOB-01, #283) y la olvida cuando la API lo rechaza con un 401 (SEC-MOB-04); no mira si venció, porque eso lo comprueba `SessionAspect` en el dispositivo (D-174). Una compilación sin `API_BASE_URL` registra `OfflineApiClient`, que falla cada pedido con `NetworkException()` sin abrir una conexión: la app funciona como sin red (D-207).

**Errores de la API (D-51).** La API responde Problem Details (RFC 9457). `ApiClient` (`DioApiClient`, D-203) lee **solo `status` y `code`** (y `errors` en los 400, `Retry-After` en los 429): con eso elige la excepción de la tabla de arriba, que el gateway deja pasar. En la tabla, "Gateway" es el pedido que hace un gateway por medio de `ApiClient`. El texto que ve el jugador sale siempre de los archivos de traducción de la app (ARB, es/en) según el `code`; **nunca** se muestran `title` ni `detail`, y la app no abre la URI de `type`. Un `code` que la app no conoce se trata como `UnexpectedFailure`.

Un **movimiento inválido no es un error**: el motor devuelve `RejectedMove` dentro de un `Right` (RN-COM-21).

## 3. Casos de uso

`GameKey` = `(gameId, topologyId)`: identifica una variante con una figura (D-25, RN-COM-80). `SavedGameKey` = `(ProfileId, GameKey)`: la partida guardada de un perfil en una variante y una figura, que es una sola (RN-COM-33, D-37). La partida guardada es la del perfil activo, que los casos de uso leen de `IProfileRepository` (D-243), como `GetProgress` y `SaveProgress`. `HasSavedGame` recibe el `GameKey` y lee el perfil en cada llamada (`savedGameKey`). Los casos de uso de una partida comparten un `GameOwner` (capa 2), que `GameWiring` crea por pantalla de juego: `StartGame` lee el perfil activo al empezar cada partida (`resolve()`), y `ApplyMove`, `Undo`, `Redo`, `Pause`, `ContinuePlaying` y `LeaveGame` guardan con `owner.key` sin volver a leerlo. Así una jugada no espera ninguna lectura, guardar y borrar mantienen su orden (D-37, D-110) y la partida queda con el perfil que la empezó. Ni Inicio ni los módulos de las variantes conocen el perfil, así el invitado nunca continúa ni borra la partida de una cuenta, ni una cuenta la del invitado (RN-COM-88, 89, 107). El perfil sale de `IProfileRepository` y no de `SignedInAccount`: con la sesión vencida, la cuenta sigue siendo el perfil activo (D-238).

| Caso de uso | Entrada → salida | Puertos | Requisitos |
|---|---|---|---|
| `StartGameUseCase<C, TCell, TMove, TState>` | `StartOptions` (continuar o nueva, con un `NewGameOptions` que lleva la semilla, D-124, y el `levelId` del nivel elegido en una variante por niveles, D-125) → `GameSession<C, TCell, TMove, TState>`, con `VariantFamily.createSession(newGame)` o `continueSession(saved)` (D-116). En una variante por niveles, antes de llamar a la fábrica busca el nivel en `ILevelRepository`: si ya no está, devuelve `Left(RuleFailure('level-not-found'))`, y el `ArgumentError` de la fábrica queda para los errores de programación (D-167). El módulo de esa variante lo crea en cada inicio con `LevelCatalogStartGame` (capa 4), que lee los niveles una vez y le da los mismos a la fábrica y a esa comprobación (D-188) | `ISavedGameRepository`, `ILevelRepository` | RF-01, RF-64, RN-COM-34, 40 |
| `ApplyMoveUseCase<C, TCell, TMove, TState>` | `TMove` → `MoveResult<C, TState>` | `ISavedGameRepository` (guardado tras cada turno, D-37) | RF-10, RN-COM-20 a 25, 33 |
| `CheckMoveUseCase<C, TCell, TMove, TState>` | `TMove` → `RejectionReason?` (`null` = se jugaría), con `GameEngine.check`: no cambia la partida ni guarda nada | — | RF-21, D-138 |
| `UndoMoveUseCase<…>` / `RedoMoveUseCase<…>` | `()` → `TState` | `ISavedGameRepository` | RF-34, 53; RN-COM-60 a 63 |
| `PauseGameUseCase<…>` / `ResumeGameUseCase<…>` | `()` → `GamePhase` | `ISavedGameRepository` (al pausar: guarda un `snapshot()` nuevo, con el tiempo activo, y hace `flush`; `ResumeGameUseCase` no guarda) | RF-05, RN-COM-32, 33 |
| `LeaveGameUseCase<TState>` | `()` → `()` (el jugador sale de la partida) | `ISavedGameRepository` (borra la partida, D-216; el récord lo guarda `SaveProgressUseCase`) | RF-05, RN-COM-35, RN-HL-71 |
| `HasSavedGameUseCase` | `GameKey` → `bool`: si el perfil activo tiene una partida guardada ahí (Inicio ofrece «Continuar», DIS-11, D-243) | `ISavedGameIndex`: la parte de `ISavedGameRepository` que no depende del estado de la variante, así Inicio no conoce ninguna (D-218); `IProfileRepository` | RF-05, RF-64, RN-COM-34 |
| `ContinuePlayingUseCase<…>` | `()` → `GamePhase` (Hexa Merge tras la victoria) | `ISavedGameRepository` (guarda el turno de la victoria al elegir seguir, D-112) | RN-COM-31, RN-HM-51 |
| `SaveProgressUseCase` | `GameResult` → `VariantProgress` | `IProgressRepository`, `ISavedGameRepository` (borra la partida, RN-COM-35), `IProfileRepository` | RF-24, RF-60, RN-COM-80, 83, RN-HL-71. Desde HL-06 guarda el récord (`HighScoreProgress`, con la fecha de `IClock`) si el puntaje lo supera; `ISyncOutbox`, `ISavedGameRepository` e `IProfileRepository` llegan con PRG-03 y API-03 (D-142). Desde PRG-03 usa el perfil activo de `IProfileRepository` y lee, consolida y escribe dentro de una `IUnitOfWork` (ARQ-04 §3, D-158). No usa `ISyncOutbox`: `IProgressRepository.save` marca como pendiente el resultado de una cuenta y nunca el del invitado (D-49, D-209) |
| `GetProgressUseCase` | `GameKey` → `VariantProgress?` (`null` si no hay) | `IProgressRepository` (y después `IProfileRepository`) | RF-24, RN-HL-70 (D-142) |
| `SyncProgressUseCase` | `()` → `SyncReport` (resultados enviados y confirmados) | `IProgressGateway`, `ISyncOutbox`, `IProfileRepository` | RF-63, RF-72, RN-COM-86. Cubre también el `SyncLeaderboardUseCase` del enunciado: los mejores intentos viajan en el progreso. Desde API-03 (1/3) lee lo pendiente del perfil activo, manda una petición por `gameId` con una sección por figura y solo los resultados pendientes, y guarda lo que consolidó el servidor con `ISyncOutbox.markSent` (ARQ-04 §4). Si la API falla, lo que lanza sale del caso de uso y lo pendiente sigue pendiente (RN-COM-84). La descarga al iniciar sesión (RN-COM-90) es `PullProgressUseCase`. El *composition root* lo registra como `ICommandService<(), SyncReport>` con `NetworkRetryPolicy` y `requiresSession` (API-03, 3/3); lo dispara `SyncCubit` (API-08, D-223, D-224) |
| `PullProgressUseCase` | `()` → `int` (resultados que el dispositivo tomó del servidor) | `IProgressGateway`, `IProgressRepository`, `ISyncOutbox`, `IProgressModels`, `IProfileRepository`, `IUnitOfWork` | RF-72, RN-COM-83, 84, 90, E-COM-2 (API-03 5/5, D-213, D-224). Descarga todo el progreso de la cuenta activa (`pullAll`) y, dentro de una `IUnitOfWork`, consolida cada juego y figura con lo del dispositivo usando `ProgressConsolidation` (la misma consolidación que el servidor: unión, máximo, mejor intento entero y, en un empate, el más antiguo, RN-COM-105) con la regla del mejor intento de `IProgressModels`. Guarda con `ISyncOutbox.keepConfirmed` solo lo que gana el servidor, sin marcarlo pendiente; lo que gana el dispositivo queda como estaba, pendiente hasta la próxima sincronización (ARQ-04 §4). Una sección que no puede consolidar (otra forma que la del dispositivo, o niveles de un juego sin regla) se omite y el resto se guarda (D-224). Un invitado no descarga nada (RN-COM-81), y si el perfil activo cambió mientras viajaba la petición no guarda nada (SEC-MOB-01). Si la API falla, lo que lanza sale del caso de uso (D-161). El *composition root* lo envuelve con `NetworkRetryPolicy` y `requiresSession`, y `PullAfterLogin` lo pide a `SyncCubit` después de un `Login` que salió bien (D-224) |
| `LoadLevelsUseCase` | `GameKey` → `List<LevelSummary>` (el nivel, su `LevelStatus`: bloqueado, disponible o completado, y en uno bloqueado `unlockedBy`, el nivel que lo abre, RN-COM-73). Junta los incluidos y los descargados con `joinLevels` (RN-COM-72) y marca completados los que completó el perfil activo, por `id` (RN-COM-74). El primero por `order` y el siguiente a uno completado quedan disponibles, y los demás bloqueados (RN-COM-73, PRG-04); como el progreso no se borra, un completado no se vuelve a bloquear (D-185) | `ILevelRepository`, `IProgressRepository`, `IProfileRepository` | RF-02, RF-61, RF-83, RN-COM-72 a 74, RN-HS-72 |
| `DownloadLevelsUseCase` | `GameKey` → `LevelDownload(added, skipped)`: los niveles nuevos o con `version` mayor que guardó y los que descartó (D-200). Pide las páginas desde el cursor guardado, guarda cada una con su `nextCursor` (`store`), se detiene en la primera que no está llena, en una que devuelve el mismo cursor o a las `maxPages` = 20 (D-201) y descarta, sin detener la descarga, el nivel que el *gateway* rechazó, el de otro juego o figura (RN-COM-75) y el que `ILevelValidator` declara inválido (RN-COM-71, 76) | `ILevelGateway`, `ILevelRepository` (guarda también el cursor, D-48), `ILevelValidator` | RF-80, RF-82, RN-COM-71, 72, 75 a 77 |
| `RegisterUseCase` / `LoginUseCase` | `NewAccount` (correo, contraseña y nombre visible) / `Credentials` → `Profile`. Los dos devuelven primero `RuleFailure` `signed-in` si otra cuenta tiene la sesión iniciada y válida (`SignInRule.blocks`, D-237): esa cuenta cierra sesión antes. `Register` (API-01) comprueba antes de enviar que la contraseña tenga de 15 a 128 caracteres, contados como la API, y si no devuelve `ValidationFailure({'/password': 'too-short' o 'too-long'})`, el mismo código de la API (D-52). Después borra la sesión que hubiera quedado (D-236), activa el perfil de la cuenta y guarda la sesión, en ese orden: si guardar la sesión falla, la cuenta queda activa sin sesión y la app pide iniciar sesión antes de sincronizar, como con una sesión vencida (D-174). `Login` (API-02) solo comprueba antes de enviar que el correo y la contraseña no estén vacíos, y si lo están devuelve `ValidationFailure({'/email' o '/password': 'too-short'})`, el código de la API, sin gastar un intento del límite (D-241). Lo demás no lo comprueba: la API responde lo mismo a un correo desconocido y a una contraseña equivocada, y eso llega como el error del formulario entero (D-210). Borra la sesión que hubiera quedado, activa el perfil de la cuenta (el `sub` del token, ARQ-04 §2) y guarda la sesión en el mismo orden (D-236); si el perfil ya estaba en el dispositivo, conserva su fecha y toma el nombre visible que da la API. Los dos se envuelven con `NetworkRetryPolicy.connectionOnly` (D-184) | `IAuthGateway`, `ISessionStore`, `IProfileRepository`, `IClock` | RF-70, RF-71 |
| `LogoutUseCase` | `()` → `Profile` (el invitado). Olvida la sesión de `ISessionStore` (SEC-MOB-04) y después activa el perfil invitado, con su propio progreso (RN-COM-89, D-06). El perfil de la cuenta y su progreso quedan en el dispositivo para cuando vuelva a iniciar sesión. No envía nada: la API no guarda sesiones (el token es un JWT, D-44). Si olvidar la sesión falla, no cambia nada y sale el fallo, para que nunca quede un token en un dispositivo que muestra al invitado | `ISessionStore`, `IProfileRepository` | RF-71, RN-COM-89 (D-06) |
| `GetSignedInAccountUseCase` | `()` → `Profile?`: el perfil activo si es una cuenta con una sesión válida (`SignInRule.blocks`, la misma condición que rechaza otro inicio de sesión, D-237), si no `null`. No cambia nada. `main` lo usa para cargar `SignedInAccount` al abrir la app, así Ajustes ofrece «Cerrar sesión» después de reiniciar (API-07) | `ISessionStore`, `IProfileRepository`, `IClock` | RF-71, D-238 |
| `ImportGuestProgressUseCase` | `ImportGuestProgress` → `GuestImport` (`taken`: juegos y figuras del invitado que tomó la cuenta; `saved`: cuántos de ellos cambiaron el progreso de la cuenta) | `IProgressRepository`, `IProgressModels`, `IProfileRepository`, `IUnitOfWork` | RF-73, RN-COM-83, 88, E-COM-2 (API-06, D-05, D-213, D-225, D-226). Dentro de una `IUnitOfWork`, lee todo el progreso del invitado (`all`, D-225) y consolida cada juego y figura con el de la cuenta activa usando `ProgressConsolidation` y la regla del mejor intento de `IProgressModels`. Guarda el resultado consolidado en la cuenta: `IProgressRepository.save` marca como pendientes solo los resultados en los que ganó el invitado (D-209), y la sincronización los envía. Después borra ese juego y figura del invitado (`remove`, D-226). Una sección que no puede consolidar (otra forma, o niveles sin regla) se queda con el invitado (D-224). Con el invitado activo no importa nada (RN-COM-81). El *composition root* lo envuelve con `requiresSession`, sin reintentos (no usa la red), y con `SyncAfterImport`, que pide `SyncCubit.sync()` solo si algo quedó pendiente (`saved > 0`): si la cuenta ya superaba al invitado en todo, no pide nada. Los dos comandos sin datos (`CheckGuestProgress`, `ImportGuestProgress`) tienen tipo propio, como `Credentials`, para que su registro en get_it no choque con otro caso de uso sin parámetros. `AccountCubit` y `AccountScreen` los usan al iniciar sesión o crear cuenta (API-06) |
| `HasGuestProgressUseCase` | `CheckGuestProgress` → `bool` (si el invitado tiene progreso para importar) | `IProgressRepository` | RF-73, RN-COM-88 (API-06, D-225). No necesita sesión: `AccountCubit` lo consulta tras iniciar sesión o crear cuenta para saber si mostrar la hoja de importación. Responde si el invitado tiene progreso, no si el import tomaría algo: si solo le quedara una sección que no se puede consolidar, la pregunta volvería en cada inicio de sesión. Hoy ninguna variante llega ahí (cada juego guarda récord o niveles, y cada juego por niveles tiene su regla); haría falta registrar un juego por niveles sin su regla, y aun así no se pierde nada |
| `GetLeaderboardUseCase` | `LeaderboardQuery` (`GameKey`, nivel, página) → `LeaderboardPage` | `ILeaderboardGateway` | RF-74, RN-COM-100 a 106 |
| `GetSettingsUseCase` / `UpdateSettingsUseCase` | `()` → `Settings` / `SettingsChange` → `Settings` | `ISettingsRepository`. `UpdateSettingsUseCase` usa además `ISavedGameIndex` e `IProfileRepository`: no cambia la figura (`CellShapeChange`) si el perfil activo tiene una partida guardada, y devuelve `RuleFailure` `cell-shape-locked` (RN-TOP-31, RN-COM-113, NAV-08) | RF-02 a 04, RF-09 |
| `GetCellShapeUseCase` | `()` → `CellShapeChoice` (la figura y si está bloqueada). Con una partida guardada del perfil activo es la figura de esa partida, bloqueada (D-275); si no, la elegida, o ninguna si nunca eligió. El *composition root* la lee con `ActiveCellShape`, que usa hexágonos si no hay elección | `ISettingsRepository`, `ISavedGameIndex`, `IProfileRepository` | RF-09, RN-TOP-30 a 32 |

```dart
// hexa_application/lib/src/use_cases/apply_move_use_case.dart
final class ApplyMoveUseCase<C extends Coord, TCell extends Object, TMove,
        TState extends GameState<C, TCell>>
    implements ICommandService<TMove, MoveResult<C, TState>> {
  ApplyMoveUseCase(this._session, this._savedGames, this._owner);
  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner; // the profile that started the game (D-243)

  @override
  Future<Either<AppFailure, MoveResult<C, TState>>> execute(TMove move) async {
    final result = _session.engine.submit(move); // synchronous, < 1 ms (D-32)
    switch (result) {
      case AcceptedMove(outcome: Ongoing()):
        // After submit returned, so the history has the turn (D-113).
        _savedGames.scheduleSave(_owner.key, _session.snapshot()); // does not wait (D-37)
      case AcceptedMove(outcome: Defeat() || Victory(canContinue: false)):
        _savedGames.delete(_owner.key); // a finished game is never saved (D-110, RN-COM-35)
      case AcceptedMove(outcome: Victory(canContinue: true)):
        break; // ContinuePlayingUseCase saves it if the player goes on (D-112)
      case RejectedMove():
        break; // nothing changed (RN-COM-21)
    }
    return Right(result); // a rejected move is a Right too
  }
}
```

`scheduleSave` no espera la escritura: el repositorio (capa 4, D-156) la encola, conserva solo la última y escribe en una transacción. `delete` pasa por la **misma cola** y descarta el guardado pendiente, así que la última operación gana y una partida terminada nunca reaparece (D-110). `flush()` fuerza la escritura y lo llama `PauseGameUseCase` cuando la app pasa a segundo plano. Así el guardado nunca retrasa la pantalla y un cierre inesperado pierde, como mucho, el turno que se estaba escribiendo.

**Si una escritura de la cola falla (D-172).** Pasa después de que el caso de uso devolvió su `Right`, así que no puede llegar como `Left` ni pasar por `ExceptionAspect`. El repositorio no la deja escapar (`scheduleSave` y `delete` nunca lanzan, y la cola no deja errores sin atender) y la registra como advertencia solo con `error.runtimeType`: nunca con su `toString()` ni su mensaje, porque un error de la base de datos puede traer la sentencia y sus valores, ni con la clave o el perfil. Vive en la capa 4, como los manejadores de los errores de fuera de un caso de uso (D-163). La cola sigue funcionando, y lo pendiente se guarda **por clave** (`SavedGameKey`): la operación que falló queda como la pendiente de su clave, la reemplaza la siguiente de esa clave (un guardado escribe la partida entera) o la vuelve a escribir `flush()`. `flush()` escribe lo pendiente de todas las claves, con lo que falló antes, y lanza `PersistenceException` si algo falla, nuevo o reintentado; lo que falló sigue pendiente. Así `PauseGameUseCase` recibe un `PersistenceFailure`. Además, `load` y `exists` responden primero con lo pendiente y después con lo escrito (un borrado pendiente da `null` o `false`; un guardado pendiente, esa partida), así que un borrado que falló al terminar la partida no deja una partida terminada para «Continuar» mientras la app sigue abierta. Si la app muere con un borrado pendiente, la partida terminada sigue en el disco al volver a abrirla: es un riesgo aceptado, porque evitarlo es la opción de D-110 que se descartó. Lo implementa `DriftSavedGameRepository` (D-156) sobre `SavedGameStore`, la cola única de la app, así que una escritura pendiente sobrevive a la pantalla que la pidió; con una prueba de contrato con un almacén que falla, que también comprueba que la advertencia no lleva el mensaje del error, la clave ni el perfil: este registro no pasa por el `Redactor` de `LoggingAspect` (SEC-WEB-06). Esperar el borrado al terminar la partida se descartó: un borrado fallido convertiría la victoria en un error y la cola ya garantiza el orden. Avisar al jugador (un `Stream` de fallos que escuche `GameCubit`) se puede agregar después, encima de esto.

**Qué se guarda y cuándo (D-110, D-112, D-113).** Lo guardado es el `SavedGame<TState>` de `GameSession.snapshot()`: estado, historial de deshacer y tiempo activo. Se toma siempre después de que `submit`, `undo` o `redo` devolvieron, nunca desde un oyente del motor. Guardan `ApplyMoveUseCase` (turno en curso), `UndoMoveUseCase` y `RedoMoveUseCase` (después de restaurar), `ContinuePlayingUseCase` (el turno de la victoria de Merge, al elegir seguir) y `PauseGameUseCase`, que después de `pause()` guarda un `snapshot()` nuevo y hace `flush()`, para que el tiempo jugado desde el último turno no se pierda (RN-COM-33): en Fit ese tiempo decide una estrella (RN-HF-62). Solo guarda si la partida quedó en `PausedPhase`: una pausa pedida en la victoria o en la derrota no cambia la fase, y esas partidas no se guardan (D-110, D-112). Para **continuar**, `StartGameUseCase` carga el `SavedGame<TState>` y llama a `VariantFamily.continueSession(saved)` (D-116), que arma la sesión con `GameEngine.paused(rules, saved.state)`, `UndoHistory(…, from: saved.undo)` y `ActiveTimer(…, elapsed: saved.activeTime!)` (el codec de una variante con cronómetro siempre lo escribe, ARQ-04 §8): la partida vuelve en pausa (RN-COM-34, D-111).

### 3.1 Poderes, miel y tienda (D-262 a D-269)

Lo que pasa **dentro** de una partida (el poder como movimiento, el rescate) es capa 1 (ARQ-02 §7.1, §8.1); lo que pasa **entre** partidas (la miel, el historial de gastos, la tienda) es capa 2 hacia afuera. El plan está en `docs/plan/poderes-y-miel/README.md` §3.

**Dos servicios puros de la capa 2** (en `hexa_application`, sin puertos, probados con los `E-ECO-*`):

| Servicio | Qué calcula | Reglas |
|---|---|---|
| `RewardPolicy` | Progreso consolidado del perfil (`Map<GameKey, VariantProgress>`) + las definiciones de los niveles jugados + la configuración de economía (`EconomyConfig`) → `Earnings`: miel ganada y regalos por logros. Cada nivel completado suma `perLevel`, `perStar` por estrella y `perFieldUnit` por unidad del número `levelField` de su definición (en Sort, `goals`); un logro de nivel usa su `order` (D-274). Un número que no es un entero positivo suma 0, y un nivel sin definición en el teléfono no alcanza su logro; el servidor corrige al sincronizar. Usa el progreso completo, con o sin poderes. La API tiene la misma función, con la misma configuración y los mismos ejemplos | RN-ECO-10 a 14; E-ECO-1, E-ECO-4, E-ECO-5 |
| `Wallet` | `Earnings` + entradas del historial (unidas por id) + el catálogo (a qué poder suma un paquete) → saldo, gastada e inventario; `canPay(price)` (saldo − precio ≥ 0), `units(key)` y `canUse(key)`. Un saldo negativo no paga nada; un inventario negativo no se usa | RN-ECO-21, 22, 32; E-ECO-2, E-ECO-3 |

**Miel ganada con cuenta.** El servidor manda (RN-ECO-31). Sin conexión, `GetWalletUseCase` le pasa a `Wallet` la miel ganada mayor entre la del último `WalletSnapshot` y la que da `RewardPolicy` con el progreso del dispositivo: las dos solo suben (RN-ECO-12), así que la mayor nunca está vieja. Los regalos de los logros son los del progreso del dispositivo, que al iniciar sesión baja el de la cuenta (RN-COM-90). Confirmado en ECO-01 (PR 3); ECO-02 escribe el `WalletSnapshot`.

| Caso de uso | Entrada → salida | Puertos | Requisitos |
|---|---|---|---|
| `UsePowerUseCase<C, TCell, TMove, TState>` | `UsePower(powerId, TMove)` → `MoveResult<C, TState>`. Uno para todas las variantes: el `TMove` lo arma la variante (ARQ-02 §7.1). (1) `engine.check(move)`: si se rechaza, devuelve el rechazo sin cobrar (RN-POD-04, 13). (2) Dentro de una `IUnitOfWork` (`runEither`): si hay una unidad en el inventario la gasta, si no paga el precio del catálogo (RN-POD-11, 12); sin ninguna de las dos devuelve `RuleFailure('cannot-pay')` (RN-ECO-22, 32); escribe la entrada de gasto (`kind: power`, RN-ECO-20) y juega `engine.submit(move)`. Si el turno lanza, la unidad se deshace y no queda el gasto. (3) Guarda la partida como `ApplyMoveUseCase`. En jugar sin guardar devuelve `RuleFailure` sin tocar nada (RN-ECO-37) | `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IShopCatalog`, `IEconomyConfig`, `IProgressRepository`, `IProfileRepository`, `IUnitOfWork`, `ISavedGameRepository` | RN-POD-10 a 16, RN-ECO-20 a 23; E-POD-1, E-POD-2 (POD-02) |
| `PurchaseItemUseCase` | `PurchaseItem(itemId)` → `Wallet`. Rechaza con `RuleFailure` un artículo desconocido o retirado (RN-TND-03), un tema o avatar ya comprado (RN-TND-12) y un precio que no alcanza (RN-ECO-22). Dentro de una `IUnitOfWork` (`runEither`) escribe la entrada (`kind: purchase`, tarros = precio, unidades del paquete) y el artículo queda en el inventario (RN-TND-10). Sin conexión compra igual con el saldo local (RN-TND-11). Después `SyncAfterPurchase` pide `SyncCubit.sync()`, como `SyncAfterSave` | `IShopCatalog`, `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IEconomyConfig`, `IProgressRepository`, `IProfileRepository`, `IUnitOfWork` | RN-TND-10 a 13, RN-ECO-20 a 22; E-TND-1, E-TND-2, E-ECO-2 (TND-01) |
| `GetWalletUseCase` | `()` → `Wallet` del perfil activo: saldo, ganada, gastada e inventario, para el contador de tarros, la barra de poderes y la tienda. No cambia nada. Lee las definiciones (incluidas y descargadas) solo de los juegos por niveles que el perfil jugó | `IProfileRepository`, `IProgressRepository`, `ILevelRepository`, `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IEconomyConfig`, `IShopCatalog` | RN-ECO-21, 40, 41 (ECO-01) |
| `SelectThemeUseCase` | `themeId` → `Settings`: solo un tema del inventario o el de siempre; se guarda en las preferencias del perfil | `ISettingsRepository` + los de `GetWallet` | RN-TND-20 (TND-02) |
| `SelectAvatarUseCase` | `avatarId` → `Profile`: solo un avatar del inventario; se guarda en el perfil. Si viaja a la API y al ranking lo decide D-273 | `IProfileRepository` + los de `GetWallet` | RN-TND-21 (TND-02) |

**Casos de uso que se amplían:**

| Caso de uso | Qué cambia | Requisitos |
|---|---|---|
| `ApplyMoveUseCase` | Con `Defeat(canRescue: true)` guarda la partida (está en rescate). Si `Wallet` dice que no puede pagar ninguno de `rescuePowers` (ni inventario ni miel), llama a `endRescue()` y la borra como una derrota | RN-POD-20, 22; E-POD-3 |
| `LeaveGameUseCase` | En rescate, «Terminar» y salir llaman antes a `endRescue()`: la partida termina con su puntaje | RN-POD-22 |
| `SaveProgressUseCase` | `GameResult` trae si se usaron poderes (`powersUsed > 0`). El récord y el mejor intento se consolidan como siempre; el **resultado sin poderes** se consolida aparte y solo con partidas sin poderes | RN-COM-116, RN-POD-30 (ECO-05) |
| `SyncProgressUseCase` | Después del progreso (el servidor calcula la miel ganada con él, RN-ECO-31), envía los gastos pendientes de la cuenta con `IWalletGateway.pushSpends`, en lotes de hasta `SpendsResult.maxEntries` (100, el límite del contrato). Con cada respuesta, en una `IUnitOfWork`: marca como enviados los aceptados, quita del historial los rechazados (la compra se deshace, RN-ECO-33, D-277), junta por id el historial que devuelve el servidor (los gastos de otro teléfono de la cuenta, RN-ECO-32) y guarda su cartera como `WalletSnapshot`, con la hora de `IClock`. Si un lote falla, ese y los siguientes siguen pendientes; si otra cuenta entró mientras viajaba, no guarda la respuesta (D-237). Nunca envía miel ganada ni lo del invitado. `SyncReport` sigue contando solo el progreso. Puertos nuevos: `IWalletGateway`, `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IClock`, `IUnitOfWork`. El progreso lleva también el resultado sin poderes | RN-ECO-30 a 33; RN-COM-116; E-ECO-3, E-TND-3 (ECO-02) |
| `PullProgressUseCase` | Después del progreso, `IWalletGateway.fetch()` trae la cartera de la cuenta (`RemoteWallet`: ganada, gastada, inventario e historial). En la misma `IUnitOfWork` que el progreso junta el historial por id (unión, sin marcarlo pendiente; lo que solo tiene el teléfono sigue pendiente) y guarda el `WalletSnapshot`. Si la API falla o el perfil activo cambió mientras viajaba, no guarda nada. Puertos nuevos: `IWalletGateway`, `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IClock` | RN-ECO-32, 34 (ECO-02) |
| `ImportGuestProgressUseCase` | En la misma `IUnitOfWork`, pasa las entradas del historial del invitado a la cuenta, pendientes de enviar (`ISpendLedgerRepository.moveTo`); el invitado se queda sin ellas. `SyncAfterImport` no cambia: pide la sincronización si el progreso cambió | RN-ECO-35 (ECO-02) |

**Cerrar sesión** (RN-ECO-36): `LogoutUseCase` no cambia. La cartera es del perfil activo (`GetWalletUseCase` lee su historial y su `WalletSnapshot`), así que al activar el invitado vuelve su saldo, y el historial y la cartera de la cuenta quedan en el dispositivo para cuando vuelva (ECO-02).

## 4. Puertos (capa 2) y adaptadores (capa 3)

| Puerto | Firma principal | Implementación → framework (capa 4 si se apoya en un framework, D-156) |
|---|---|---|
| `IProgressRepository` | `load(ProfileId, GameKey)`, `save(ProfileId, GameKey, VariantProgress)` (transacción; un nivel que no cambió queda como estaba, D-209), `all(ProfileId)` → `Map<GameKey, VariantProgress>` (todo el progreso del perfil, D-225) y `remove(ProfileId, GameKey)` (olvida un juego y figura del perfil, D-226) | `DriftProgressRepository` → Drift (en `frameworks/persistence/`, capa 4, D-156) |
| `IProfileRepository` | `active()`, `activate(Profile)`, `guest()`. Un perfil que ya está en el dispositivo conserva su tipo y su fecha al activarse: solo cambia su nombre visible | `DriftProfileRepository` → Drift (en `frameworks/persistence/`, capa 4, D-156) |
| `IUnitOfWork` | `run<T>(Future<T> Function() work)`: una transacción; las unidades no se intercalan (D-158). Solo deshace si `work` lanza: un `Left` devuelto se confirma, así que una unidad que escribe y puede devolver un `Left` usa la extensión `runEither`, que lo deshace y lo devuelve sin cambios (D-171) | `DriftUnitOfWork` → transacción de Drift (en `frameworks/persistence/`, capa 4, D-156) |
| `ISavedGameRepository<TState>` | `scheduleSave(SavedGameKey, SavedGame<TState>)`, `flush()`, `load(SavedGameKey)`, `delete(SavedGameKey)` (en la misma cola que `scheduleSave`, D-110), `exists(ProfileId)` y, por `ISavedGameIndex`, `contains(SavedGameKey)`, que no lee la partida (D-218). Lo pendiente va por clave; `scheduleSave` y `delete` nunca lanzan, `flush()` lanza `PersistenceException` si una escritura falla, y `load` y `exists` cuentan primero lo pendiente (D-172) | `DriftSavedGameRepository<TState>` + `IGameStateCodec<TState>` de la variante → `SavedGameStore` → Drift |
| `ILevelRepository` | `bundled(GameKey)`, `downloaded(GameKey)`: solo los niveles de la figura de la clave y los de topología `any` (RN-COM-75), ya comprobados contra el contrato (SEC-MOB-06); `cursor(GameKey)` y `store(GameKey, List<LevelDefinition>, {cursor})`, que guarda una página y su cursor en una transacción (D-201). `LevelDefinition` es la parte común del nivel más su sección `variant` como datos, que los casos de uso no leen (D-185) | `DriftLevelRepository` (capa 4, `frameworks/persistence/`) → los incluidos, de los assets `assets/levels/<gameId>/` con `AssetLevelReader`; los descargados y el cursor, de las tablas `downloaded_levels` y `level_sync_cursors` de Drift (ARQ-04 §5, D-202). Los dos se leen con `LevelMapper` (capa 3) |
| `ISyncOutbox` | `pending(ProfileId)` → `List<PendingProgress>`: por variante y figura, solo los resultados pendientes y la `revision` de cada uno (`ResultKey`: el récord o un nivel); `markSent(ProfileId, PendingProgress, VariantProgress consolidado)` → cuántos dejaron de estar pendientes: en una transacción, un resultado cuya `revision` no cambió toma el valor consolidado y deja de estar pendiente, y uno que cambió mientras viajaba la petición se queda con su valor nuevo y pendiente (ARQ-04 §4, paso 3). `keepConfirmed(ProfileId, GameKey, VariantProgress)` → cuántos escribió: guarda los resultados que el servidor ya tiene (los que ganó al descargar, RN-COM-90) sin la marca de pendiente, y deja los demás como están (API-03 5/5). No hay `markPending`: la marca la pone `IProgressRepository.save` (D-49, D-209) | `DriftSyncOutbox` → marca de pendiente en `level_results` y `records` (D-49). Desde API-03 (3/3), cada resultado se guarda con un `UPDATE … WHERE revision = …`, así que la comprobación y la escritura son una sola; la `revision` no se mueve al guardar la respuesta, porque cuenta los cambios del dispositivo. `keepConfirmed` sí la mueve, así que la respuesta de una sincronización que salió antes no lo pisa (capa 4, `frameworks/persistence/`) |
| `IProgressModels` | `of(gameId)` → `IProgressModel<LevelAttempt>?`: la regla del mejor intento de un juego por niveles, o `null` si la app no lo juega por niveles (D-213) | `ProgressModelRegistry` (`app/lib/config/registries.dart`, capa 4), que el *composition root* llena con la regla que cada variante declara en `hexa_variants` (`sortBestAttempt`, `fitBestAttempt`, D-230), como el validador de niveles (D-205) |
| `IProgressGateway` | `push(GameProgress) → GameProgress`: los resultados de un `gameId`, por figura, y el valor que consolidó el servidor para cada uno (`PUT /v1/me/progress/{gameId}`, RN-COM-86); `pullAll()` → `List<GameProgress>`: todo el progreso de la cuenta, una entrada por juego (`GET /v1/me/progress`, RN-COM-90, API-03 4/5) | `HttpProgressGateway` → `ApiClient.putJson` (API-03, 2/3) y `ApiClient.getJson` (4/5). `ProgressMapper` escribe cada sección como récord o niveles sin nombrar la variante (RNF-07) y solo acepta una respuesta que contesta exactamente lo enviado: el mismo `gameId`, las mismas figuras, la misma clase de sección y los mismos niveles, cada uno con los mismos campos y con las fechas en UTC (D-46); de `pullAll` toma un `allProgress` de hasta 20 juegos, sin repetir ninguno. Cualquier otra respuesta es `NetworkException(timeout: true)` y lo pendiente sigue pendiente (D-204, SEC-MOB-06) |
| `ILevelGateway` | `fetchPublished(GameKey, {since})` → `LevelPage(levels, rejected, nextCursor)`: hasta 100 niveles (`maxLevels`, RN-COM-77); el que no cumple la parte común del contrato no llega, solo se cuenta en `rejected` (D-200) | `HttpLevelGateway` → `ApiClient` (`DioApiClient`, dio, D-203) |
| `ILevelValidator` | `accepts(LevelDefinition, GameKey)`: si la sección del nivel cumple las reglas de su variante en esa figura, también las geométricas (RN-COM-71, 76, D-19). Nunca lanza (D-200) | `LevelValidatorRegistry` (`app/lib/config/registries.dart`): le pasa cada nivel al validador del `gameId` que registró cada variante por niveles; el de Hexa Sort es `SortLevelValidator`, con `SortLevelMapper` y `SortLevelBuilder` sobre la topología del juego (D-205) |
| `ILeaderboardGateway` | `fetch(LeaderboardQuery) → LeaderboardPage`. `LeaderboardQuery` es la `GameKey`, el nivel (o ninguno) y la página (`limit` de 1 a 100, `offset`); `LeaderboardPage`, el `kind` del contrato, el `total`, las posiciones (rango y nombre visible, nunca un correo ni un id, RN-COM-106) y la del jugador (`me`) si inició sesión | `HttpLeaderboardGateway` (capa 3) → `ApiClient.getJson` (`DioApiClient`, D-203), que manda el token si hay sesión. `LeaderboardMapper` comprueba la respuesta contra el esquema y que sea la página pedida; si no, `NetworkException(timeout: true)` (D-204, SEC-MOB-06) |
| `ILeaderboardCache` (D-212) | `generation`, `read(LeaderboardQuery) → LeaderboardPage?`, `write(LeaderboardQuery, LeaderboardPage, int generation)`: la última página descargada de cada consulta. `generation` cambia cada vez que la caché olvida sus páginas, y `write` no guarda una página pedida antes de ese cambio (D-246). Nunca lanza: si no puede leer devuelve `null`, y si no puede escribir olvida la página | `MemoryLeaderboardCache` (capa 4, `frameworks/persistence/`): en memoria mientras la app está abierta, hasta 50 páginas, y olvida la usada hace más tiempo. Guardarla en Drift sería otra implementación (opción B de D-212). `Register`, `Login` y `Logout` la vacían con `clear()` al terminar, salgan bien o mal (`ForgetRankingAfterProfileChange`, `config`, H-04, D-246): una página guarda el `me` del perfil que la descargó, y otro perfil sin conexión no debe verlo (RN-COM-106, RN-COM-107) |
| `IAuthGateway` | `register(NewAccount) → SignedIn` (API-01); `login(Credentials) → SignedIn` (API-02). `SignedIn` es la cuenta (su `ProfileId`), su nombre visible y su `Session` | `HttpAuthGateway` (capa 3) → `ApiClient.postJson` (`DioApiClient`, D-203, D-211). De la respuesta lee el `expiresIn` (la sesión vence esa cantidad de segundos después de `IClock.now()`, D-174) y el `sub` del JWT, que es el id del perfil local (ARQ-04 §2): solo lo lee, no lo verifica, porque la API lo comprueba en cada petición. Una respuesta que no cumple el contrato es una `NetworkException(timeout: true)`, como cualquier respuesta que la app no puede usar (D-204): la cuenta pudo crearse, así que `Register` no la reenvía (D-184) |
| `ISessionStore` | `read() → Session?`, `write(Session)`, `clear()`. `Session(accessToken, expiresAt)`: el *gateway* calcula `expiresAt` con el `expiresIn` de la respuesta y `isValidAt(now)` la compara sin leer el JWT; `toString` deja afuera el token. `read()` nunca lanza: lo que no se puede leer es `null`; borra un valor que no se decodifica y no borra ante un fallo de la plataforma que puede pasar (D-174) | `SecureSessionStore` (capa 4, `frameworks/platform/`) → `flutter_secure_storage` (T-16): guarda la sesión como un JSON con el token y su vencimiento en UTC |
| `ISettingsRepository` | `read() → Settings`, `write(Settings)` | `PrefsSettingsRepository` → `shared_preferences` |
| `IClock` (extiende `IMonotonicClock` del dominio) | `now()` (en UTC), `nowMillis()` | `SystemClock` en `frameworks/platform/` (en pruebas, `FakeClock`) |
| `IDelay` | `wait(Duration)`: la espera entre dos intentos de `RetryAspect` y el plazo total de `DioApiClient` (D-203), para que las pruebas no esperen de verdad (D-162) | `SystemDelay` en `frameworks/platform/`, un `Future.delayed` (en pruebas, `FakeDelay`, que mueve el `FakeClock`, y `HeldDelay`, que no termina salvo que la prueba lo deje pasar) |
| `IConnectivity` | `isOnline()` → si el dispositivo tiene red ahora; `changes` → cada cambio de ese valor y nada más: dos seguidos nunca son iguales. Nunca lanza: si la plataforma no sabe, `isOnline()` es `true` y decide la petición. Tener red no es llegar a la API: una petición que no llega sigue siendo un `NetworkException` (D-204). Jugar nunca pregunta (RN-COM-82) | `ConnectivityAdapter` (capa 4, `frameworks/platform/`, API-08) → `connectivity_plus`: hay red si la plataforma informa cualquier conexión que no sea `none` (Wi-Fi, datos móviles, ethernet, VPN…); salta los fallos del flujo de cambios. Se registra en el *composition root* (en pruebas, `FakeConnectivity`) |
| `ILogger` | `log(LogEntry)`. No lo usa ningún caso de uso, presentador ni *gateway* (RNF-10): en las capas 2 y 3, solo los aspectos y `LogMetrics`; en la capa 4, solo los manejadores de los errores de fuera de un caso de uso (D-163) y `DriftSavedGameRepository` con su cola, `SavedGameStore`, para los fallos que ningún caso de uso ve, solo con `error.runtimeType` (D-172) | `PlatformLogger` (capa 4, `frameworks/platform/`): consola de la plataforma; en *release*, solo advertencias y errores, sin datos (D-163) |
| `IMetrics` | `record(String name, Duration elapsed)` (solo lo usan los aspectos, RNF-10) | `LogMetrics` (capa 3, `adapters/metrics/`): escribe cada medición en el registro (D-163) |
| `ISpendLedgerRepository` (ECO-01) | `append(ProfileId, SpendEntry)`, `all(ProfileId)`, `pending(ProfileId)`, `markSent(ProfileId, ids)`, `remove(ProfileId, ids)` (las rechazadas, RN-ECO-33), `merge(ProfileId, List<SpendEntry>)` (unión por id, RN-ECO-32) y `moveTo(from, to)` (importar las del invitado, RN-ECO-35). Nunca modifica una entrada (RN-ECO-20) | `DriftSpendLedgerRepository` → tabla `spend_entries` (capa 4, `frameworks/persistence/`, ARQ-04 §2) |
| `IWalletSnapshotRepository` (ECO-01) | `read(ProfileId)` → `WalletSnapshot?`, `write(ProfileId, WalletSnapshot)`: los valores de la cuenta que devolvió el servidor (RN-ECO-31) | `DriftWalletSnapshotRepository` → tabla `wallet_snapshot` (capa 4) |
| `IShopCatalog` (ECO-01 el puerto y el lector; TND-01 las validaciones) | `read()` → `ShopCatalog`: `items` (sin los retirados, en su `order`), `byId(String)` → `ShopItem?` (también los retirados, para lo ya comprado, RN-TND-03), `priceOfPower(powerId)` (el artículo `power`, RN-POD-11) e `inventoryKeyOf(id)` (un paquete suma a su poder, RN-ECO-21) | `AssetShopCatalog` (capa 4) → `app/assets/shop/catalog.json`, leído con `ShopCatalogMapper` (capa 3). ECO-01 publica el puerto, el archivo y el lector, porque `UsePowerUseCase` (POD-02) necesita `priceOfPower`; TND-01 agrega las validaciones (RN-TND-04, SEC-MOB-06) |
| `IEconomyConfig` (ECO-01) | `read()` → `EconomyConfig`: el regalo inicial, la recompensa de cada `gameId` (`LevelReward` o `RecordReward`), los logros (RN-ECO-11, 14, D-274) y el límite de poderes por partida (RN-POD-10) | `AssetEconomyConfig` (capa 4) → `app/assets/economy/economy.json`, con copia idéntica en la API (la agrega ECO-03, hexablock-api #103) |
| `IWalletGateway` (ECO-02) | `pushSpends(List<SpendEntry>)` → `SpendsResult`: un `SpendOutcome` por entrada, en el orden del lote (aceptada, o rechazada con su `reason` del contrato, como `price-mismatch` o `item-retired`), y el `RemoteWallet` de la cuenta después de guardar las aceptadas; hasta `SpendsResult.maxEntries` (100) entradas, con `POST /v1/me/wallet/spends`. `fetch()` → `RemoteWallet` (ganada, gastada, inventario e historial), con `GET /v1/me/wallet`. Los casos de uso lo guardan como `WalletSnapshot` (`snapshotAt`, con la hora de `IClock`). Lanza como `IProgressGateway` | Hasta ECO-02 2/2, `DeviceOnlyWalletGateway` (`config`): `fetch` da una cartera vacía (ganada 0, que `GetWalletUseCase` nunca toma sobre la del teléfono) y `pushSpends` lanza `NetworkException`, así la miel sigue solo en el teléfono como antes de ECO-02. Después, `HttpWalletGateway` (capa 3) → `ApiClient` (`DioApiClient`, D-203). `WalletMapper` comprueba la respuesta con los ejemplos del contrato; si no la puede usar, `NetworkException(timeout: true)` y los gastos siguen pendientes (D-204, SEC-MOB-06) |

**Otros adaptadores de la capa 3:**

| Componente | Responsabilidad |
|---|---|
| `GameCubit<C, TCell, TMove, TState>` | Uno para las 4 variantes. Si empieza una partida nueva en un juego con récord y hay una guardada, antes guarda el récord de esa (D-221). Recibe el `Either<AppFailure, MoveResult>` de `ApplyMoveUseCase` y expone un estado de pantalla con los eventos del último movimiento, en orden; la pantalla los anima: la variante los convierte en cuadros del tablero (`framesOf`) y `MoveAnimation` los muestra uno tras otro, sin aceptar toques mientras tanto (D-190). Muestra deshacer solo si `session.undo != null` (D-33). Mientras se arrastra una pieza, `preview(move)` pide a `CheckMoveUseCase` si se jugaría y deja en `GameReady` un `MovePreview`; `clearPreview()` y jugar el movimiento la quitan, y una respuesta adelantada por otra llamada se descarta (D-138). `undo()` usa `UndoMoveUseCase`, ignora un segundo toque mientras el primero no responde, y `GameReady.canUndo` vale `null` si la partida no deshace; mientras la victoria espera la elección del jugador vale `false` y vuelve al seguir jugando (RN-HM-83, D-115). Tras una victoria que deja seguir, `continuePlaying()` usa `ContinuePlayingUseCase` e ignora un segundo toque. `newGame()`, si el módulo ofrece nueva partida (`GameWiring.cubitFor(offersNewGame: true)`, Merge, RN-HM-51), crea primero la partida nueva con una semilla nueva (`StartNew`, que borra la guardada, RN-COM-35): si no puede empezar, el jugador sigue en la suya y ve el fallo. Si empezó, guarda el récord de la partida que deja si seguía en juego (RN-HM-70), la cierra y muestra la nueva; una respuesta de la partida vieja que llega después se descarta y un segundo toque mientras tanto no hace nada. Una variante por niveles le da `LevelProgressUseCases` (`GameWiring.cubitFor(levelResultOf:)`): al ganar, guarda el nivel completado con `SaveProgressUseCase` y el `LevelCompletedResult` que arma la variante, sin conocerla; si no se puede guardar, la victoria sigue en pantalla con el fallo (RN-COM-73, RNF-35, D-195, D-230). Un juego guarda su récord o sus niveles, nunca los dos: `GameCubit` lo comprueba con un `assert` (en depuración y en las pruebas) si recibe `RecordUseCases` y `LevelProgressUseCases` a la vez. La selección de niveles lo lee de nuevo al volver; aunque el jugador salga antes de que termine el guardado, lo encuentra, porque la transacción del guardado se pide antes de que la pantalla pueda atender un toque y Drift atiende la lectura después de ella. En un juego que mide el tiempo expone `activeTime`; al ganar un nivel lo pasa a `LevelProgressUseCases.resultOf` y muestra el mejor intento guardado (`GameReady.bestAttempt`, D-254) |
| `HomeCubit`, `LevelSelectCubit`, `SettingsCubit`, `AccountCubit`, `LeaderboardCubit` | Una por tipo de pantalla. `LevelSelectCubit` sirve a todos los juegos por niveles: `LevelSelectScreen` toma el nombre, el color y el texto del chip de la entrada del juego en el catálogo de la app (`HomeGame`, D-196) y abre `GameRoute(gameId, levelId: …)`. `HomeCubit` muestra «Continuar» en la tarjeta de un juego con partida guardada (`HasSavedGameUseCase`), que abre `GameRoute(gameId, resume: true)`; si la partida no se puede abrir, la pantalla de partida se cierra y devuelve `RouteResult.savedGameUnreadable`, e Inicio muestra el aviso (D-222). `LevelSelectCubit` muestra los niveles locales, después ejecuta `DownloadLevels` y vuelve a leer la lista termine como termine; si esa lectura falla o no hay conexión, deja la que ya muestra (D-206). `AccountCubit` es el de la pantalla de cuenta (`AccountRoute`, que abre «Iniciar sesión» en Ajustes). Tiene dos pestañas y abre en «Iniciar sesión»: `signIn` ejecuta `Login` (API-02), que ya descarga el progreso de la cuenta (`PullAfterLogin`, D-224), y `send` ejecuta `Register` (API-01); cambiar de pestaña borra los errores de la otra. No comprueba nada; la contraseña corta la rechaza el caso de uso sin enviarla (D-52). Reparte cada fallo: el código de `/displayName`, `/email` o `/password` (`ValidationFailure`) y el de un 409 (`email-taken`, `display-name-taken`) van junto a su campo (RN-COM-109); las credenciales que la API rechaza (`ValidationFailure({'': 'invalid-credentials'})`, D-210) van bajo la contraseña, como en el diseño, con un texto que no dice cuál de las dos falló; el `RuleFailure` `signed-in` (D-237) tiene su propio texto, y lo demás (`NetworkFailure`, también la de 429 según D-183, o un 400 sin campo conocido) va una vez sobre el botón. Mientras envía no se puede volver a enviar, así que dos inicios de sesión nunca corren a la vez (D-237). Escucha `IConnectivity`: sin red, el botón queda desactivado y el aviso dice que el progreso sigue en el teléfono, y el jugador sigue como invitado. Cuando la cuenta queda activa, el decorador `RememberSignedInAccount` (capa 4, sobre `Register` y `Login`, como `PullAfterLogin` en D-224) se la pasa a `SignedInAccount` (en memoria). Después `AccountCubit` consulta `CheckGuestProgress`: si no hay progreso de invitado o la consulta falla, la pantalla se cierra; si hay, muestra el `HexaSheetDialog` «Tienes progreso como invitado» (`cuenta-progreso-invitado`, API-06, RN-COM-88). «Sí, pasarlo» ejecuta `ImportGuestProgress` (que consolida, borra el progreso del invitado y dispara `SyncAfterImport`), bloquea los botones y el cierre mientras corre, y si falla muestra el aviso en la hoja para reintentar; «Ahora no», tocar fuera de la hoja o pulsar Atrás dejan intacto el progreso de invitado y cierran la pantalla. Mientras la petición inicial está en curso, la pantalla no se puede cerrar, para no perder la respuesta ni enviar otra al abrirla de nuevo. Ajustes lo escucha y muestra «Sesión iniciada como» con el nombre visible y «Cerrar sesión», sin ofrecer «Iniciar sesión» (D-237). `main` carga `SignedInAccount` antes del primer cuadro con `GetSignedInAccount`, así una cuenta que inició sesión antes de reiniciar también se ve y puede cerrarla (D-238); Ajustes la vuelve a leer cada vez que se abre, así una sesión que caducó (RN-COM-87) o que borró un 401 (SEC-MOB-04) con la app abierta muestra «Iniciar sesión», que sí le funciona |
| `SignOutCubit` (API-07) | El presentador de «Cerrar sesión» en Ajustes, uno por pantalla (`SettingsRoute`). `signOut()` ejecuta `Logout` e ignora un toque mientras corre. Si sale bien, su estado lleva el perfil invitado y `ForgetAccountAfterLogout` (`config`, como `PullAfterLogin`) pone `SignedInAccount` en `null` al terminar el caso de uso, aunque el jugador ya haya salido de Ajustes: Ajustes vuelve a invitar a iniciar sesión (RN-COM-89). Si no, la cuenta sigue con su sesión y el fallo se muestra bajo el enlace con `failureText` (D-238) |
| `SyncCubit` (API-08) | El presentador de la sincronización, uno para toda la app. `start()` lee si hay red y, si la hay, ejecuta `SyncProgress` una vez; después escucha `IConnectivity` y lo ejecuta cada vez que la red vuelve, sin que el juego espere (RN-COM-86, D-223). `sync()` lo pide desde otro lugar: al guardar el progreso de una partida, `SyncAfterSave` en `GameWiring` (RF-72, D-223). `pullAfterSignIn()`, que pide `PullAfterLogin` después de un `Login` que salió bien, ejecuta `PullProgress` si hay red y después `sync()`; si no había red o la descarga falló, la ejecuta otra vez la próxima vez que vuelve la red con la app abierta, salvo que se haya detenido por falta de sesión (RN-COM-90, D-224). Dos descargas nunca corren a la vez: un inicio de sesión mientras una corre la vuelve a ejecutar cuando termina, para la última cuenta, y el fallo de la anterior no deja pendiente la descarga de una cuenta que ya descargó. Si la red vuelve mientras corre una descarga y esa descarga falla, se reintenta una vez en ese momento. La descarga no cambia el estado. Sin red no envía nada y la cola espera (RN-COM-85). Dos sincronizaciones nunca corren a la vez: un `sync()` mientras otra corre hace una más al terminar, para lo guardado mientras tanto (ARQ-04 §4, paso 3). Su estado le dice a la pantalla cómo fue: `SyncIdle` (nada que decir: sin cuenta, D-174, o sin nada que enviar), `SyncRunning`, `SyncFinished(SyncReport)`, `SyncNeedsSignIn` (la sesión venció: hay que iniciar sesión antes de enviar, y la cola no se toca, RN-COM-87) o `SyncFailed(AppFailure)`. El *composition root* lo registra y `main.dart` lo arranca |
| `GameCubit.usePower(powerId, target)` (POD-02) | **Una** acción para todas las variantes: arma el `TMove` con la función de la variante que conecta su módulo (ARQ-02 §7.1) y ejecuta `UsePowerUseCase`. Un poder que elige objetivo se marca con el primer toque y se juega con el segundo; volver a tocarlo lo cancela sin cobrar (RN-POD-41). En `RescuePhase` el estado de pantalla lleva los poderes de rescate para el diálogo de rescate (RN-POD-20) |
| `WalletCubit`, `ShopCubit` (ECO-01, TND-01) | `WalletCubit`: el contador de tarros (Inicio, tienda y partida), con `GetWalletUseCase`; se actualiza al usar un poder, comprar o sincronizar (RN-ECO-40, 41). `ShopCubit`: la tienda, con `IShopCatalog` y `PurchaseItemUseCase`; muestra «Usar» o «En uso» en lo ya comprado (RN-TND-12) |
| `IGameStateCodec<TState>` (uno por variante: `LinesStateCodec`, …) | Serializa y deserializa el estado inmutable para la partida guardada (D-37). Es un puerto de la capa 2 que implementa cada variante en la capa 3: `version` (el `codec_version`), `encode` y `decode`, que lanza `FormatException` con datos que no son un estado válido. Escribe las celdas con `CellJson`, sobre el `coordOf` y el `cellOf` de la figura (D-219). Guarda también los usos de poderes y los modificadores del estado (RN-POD-16, RN-MOD-04; ARQ-04 §8) |
| Mappers | Dominio ↔ DTO de la API (con los ejemplos de `docs/contracts/`, D-23) y dominio ↔ filas de Drift |
| Traductor de errores | Convierte los errores de Drift en `AppException` (§2). Los de la API los traduce `DioApiClient`, en un solo lugar (D-203, D-204, D-211) |
| Texto de un fallo (capa 4) | `failureText(texts, failure)` (`frameworks/ui/components/failure_text.dart`, T-16): la frase de la app para cada `AppFailure`, en español o en inglés (RNF-50). La usa toda pantalla que muestra un fallo, así que el jugador nunca lee un error de la plataforma, de dio ni del servidor (D-51); una pantalla que conoce el `code` de un `ConflictFailure`, `ValidationFailure` o `RuleFailure` muestra su propio texto junto al campo |

## 5. Aspectos AOP (D-40, D-41, D-160 a D-163)

Cada aspecto implementa `ICommandService` y extiende `Aspect` (D-160): tiene el mismo tipo que lo que envuelve, así que se anidan sin saber qué hay adentro, como el `Decorate` del capítulo 10 de Seemann y van Deursen. Una cadena no admite dos aspectos de la misma clase (`Aspect.kind`): un caso de uso nunca se registra ni se mide dos veces.

### 5.1 Los aspectos

| Aspecto | Patrón | Qué hace | A qué casos de uso |
|---|---|---|---|
| `LoggingAspect<TCommand, TResult>` | Decorator | Registra `<nombre> started` (debug), y después `<nombre> finished` (info) con `ms` o `<nombre> failed` (warning) con `ms`, el tipo de fallo y, en un conflicto o una regla, su código; en uno de red, si se agotó el tiempo (`timeout`) y, en un 429, la espera pedida (`retryAfterMs`). Solo en modo desarrollo (`verbose`, SEC-MOB-05) agrega lo que dice un `CommandDescriber` (Strategy) sobre el comando y el resultado, **redactado** por `Redactor`: contraseñas, tokens y correos, por la clave o por la forma del valor, también anidados (SEC-WEB-06). `MoveDescriber` vuelca el tablero antes y después de cada movimiento (el ejemplo del enunciado §3.5) | Todos, menos `CheckMove`: se llama en cada paso de un arrastre (D-138) |
| `MetricsAspect<TCommand, TResult>` | Decorator | Mide cada intento con `IMonotonicClock` y lo entrega a `IMetrics`; si supera el presupuesto, lo registra como advertencia. Va por dentro del registro (D-173), así que no mide el volcado del tablero del modo desarrollo; aun así, en *debug* el JIT hace más lentos los tiempos, y RNF-31 se comprueba en *profile* o *release* | `ApplyMove` y `CheckMove` (16 ms, RNF-31), `StartGame`, `Undo`, `Redo` |
| `ExceptionAspect<TCommand, TResult>` | Decorator | El más interno: convierte las excepciones en `Left` y deja pasar lo que devuelve el caso de uso (D-161). Registra un error inesperado con su tipo y su *stack*: es el único lugar que registra una excepción | Todos |
| `RetryAspect<TCommand, TResult>` (T-09, D-162, D-182 a D-184) | Decorator | Después de cada intento que termina en `Left`, pregunta a su `RetryPolicy` (Strategy) cuánto esperar: espera con `IDelay` y vuelve a ejecutar, o devuelve el `Left`. Registra cada reintento como `<nombre> retrying` (debug, con `attempt` y `waitMs`). `NetworkRetryPolicy` solo reintenta un `NetworkFailure`: 2 reintentos, con espera de 0,5 s y 1 s; en un 429 espera lo que pide `Retry-After`, y como mínimo la espera de siempre (D-182), salvo que pida más de 5 s: entonces no reintenta y la pantalla dice que hubo demasiados intentos (D-183); con dos 429 seguidos la espera total puede llegar a unos 10 s, y se acepta. `NetworkRetryPolicy.connectionOnly` no reintenta un tiempo agotado, que pudo llegar al servidor (D-184) | Solo los que usan red: `SyncProgress`, `DownloadLevels` y `GetLeaderboard` con `NetworkRetryPolicy`; `Register` y `Login` con `NetworkRetryPolicy.connectionOnly` (D-184) |
| `SessionAspect<TCommand, TResult>` (T-10, D-162, D-174, D-175) | Proxy de protección | Antes de ejecutar, lee la `Session` de `ISessionStore` y la compara con `IClock.now()`, **en el dispositivo** y sin red. Sin sesión devuelve `Left(SessionFailure(expired: false))`; con una vencida, `Left(SessionFailure(expired: true))`. En los dos casos no llama al caso de uso ni borra el token, y registra `<nombre> skipped` (advertencia, con `failure: session` y `expired`, sin el token), porque va por fuera del registro | Solo `SyncProgress` e `ImportGuestProgress`. **Nunca** jugar, guardar progreso ni guardar la partida (RN-COM-81, 82, 85) |
| `LeaderboardCacheProxy` (NAV-07, D-212) | Proxy de caché | Guarda en `ILeaderboardCache` cada página que llega de la API, con la consulta que la pidió y la `generation` que leyó antes de pedirla, así que no guarda una página que llega después de un cambio de perfil (D-246). Si la consulta termina en un `NetworkFailure` que no es un 429 (sin conexión, un tiempo agotado o una respuesta inutilizable, D-204), después de los reintentos, devuelve la última página de esa consulta marcada como `cached`, y la pantalla la muestra con un aviso. Sin página, o con otro fallo (un 429 incluido, D-183), devuelve el fallo como llegó | Solo `GetLeaderboard`, por fuera de toda su cadena |

La caché del ranking (D-212) envuelve la cadena entera de `GetLeaderboard`, así que cada intento se reintenta y se registra antes de mirar la caché. Solo ve un `Either`, porque la caché nunca lanza.

```dart
// hexa_application/lib/src/aspects/logging_aspect.dart (abridged)
final class LoggingAspect<TCommand, TResult> extends Aspect<TCommand, TResult> {
  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    _logger.log(LogEntry.debug('$name started', _details(() => _describe.command(command))));
    final start = _clock.nowMillis(); // after describing the command (D-173)
    final result = await inner.execute(command); // an Either: ExceptionAspect is inside
    final ms = _clock.nowMillis() - start;
    switch (result) {
      case Right(:final value):
        _logger.log(LogEntry.info('$name finished', {'ms': ms, ..._details(() => _describe.result(value))}));
      case Left(:final value):
        _logger.log(LogEntry.warning('$name failed', {'ms': ms, ..._failure(value)}));
    }
    return result;
  }

  // Only in development, and always redacted (SEC-MOB-05, SEC-WEB-06).
  Map<String, Object?> _details(Map<String, Object?> Function() describe) =>
      verbose ? _redactor.redact(describe()) : const {};
}
```

### 5.2 Orden y ensamblado (D-41, D-161, D-173)

De afuera hacia adentro: **sesión → reintentos → registro → métricas → excepciones → caso de uso**.

- La sesión va primero: sin cuenta no tiene sentido reintentar. Por eso registra ella misma lo que rechaza (D-175).
- Las métricas van dentro de los reintentos: miden un intento, no la suma de todos ni la espera entre ellos.
- El registro va dentro de los reintentos: anota cada intento con sus datos.
- Las métricas van dentro del registro (D-173): miden el caso de uso y no lo que tarda el registro en describir y redactar en modo desarrollo (`MoveDescriber` vuelca el tablero dos veces), que con el orden anterior se sumaba al presupuesto de 16 ms y daba avisos falsos. El registro sigue anotando su propio `ms`, desde que terminó de describir el comando: sale para todo caso de uso registrado, e `IMetrics` solo para los medidos.
- Las excepciones van pegadas al caso de uso: los demás aspectos solo ven un `Either` y ninguno necesita `try`.

`AspectChain` (en `hexa_application`, porque solo usa puertos) arma la cadena. El *composition root* la usa en una línea por caso de uso: elige **qué** aspectos lleva cada uno (matriz de §5.3), y el orden no se elige. La sesión llegó con T-10: `AspectChain` recibe un `ISessionStore` opcional (hasta que API-01 traiga `SecureSessionStore`) y `wrap(requiresSession: true)` sin uno lanza `ArgumentError` (D-174). Los reintentos llegaron con T-09 (D-162): `AspectChain` recibe el `IDelay` (en la app, `SystemDelay`) y `wrap(retry:)` la política de cada caso de uso con red:

```dart
// hexa_application/lib/src/aspects/aspect_chain.dart (abridged)
ICommandService<TCommand, TResult> wrap<TCommand, TResult>(
  ICommandService<TCommand, TResult> service, {
  required String name,     // given: a release build obfuscates type names
  bool logged = true,
  bool measured = false,
  Duration? budget,         // AspectChain.frameBudget = 16 ms (RNF-31)
  bool requiresSession = false, // SyncProgress, ImportGuestProgress (D-40)
  RetryPolicy? retry,       // only the use cases that use the network (D-162)
  CommandDescriber<TCommand, TResult>? describe,
}) {
  final sessions = _sessions;
  if (requiresSession && sessions == null) throw ArgumentError.value(requiresSession, 'requiresSession', 'the chain has no session store');
  ICommandService<TCommand, TResult> wrapped = ExceptionAspect(service, _logger, name: name);
  if (measured || budget != null) wrapped = MetricsAspect(wrapped, _metrics, _clock, _logger, name: name, budget: budget);
  if (logged) wrapped = LoggingAspect(wrapped, _logger, _clock, name: name, describe: describe, verbose: verbose);
  if (retry != null) wrapped = RetryAspect(wrapped, retry, _delay, _logger, name: name);
  if (sessions != null && requiresSession) wrapped = SessionAspect(wrapped, sessions, _clock, _logger, name: name);
  return wrapped;
}

// app/lib/config/hexa_lines_module.dart (composition root)
applyMoveFor: (session) => _chain.wrap(ApplyMoveUseCase(session, savedGames, key),
    name: 'ApplyMove', budget: AspectChain.frameBudget, describe: MoveDescriber(session)),
```

### 5.3 Matriz de aspectos

| Caso de uso | Lee / escribe | Sesión | Errores | Reintentos | Métricas | Registro |
|---|---|---|---|---|---|---|
| `StartGame`, `Undo`, `Redo`, `Pause`, `Resume`, `ContinuePlaying` | Escribe | — | ✓ | — | ✓ | ✓ |
| `ApplyMove` | Escribe | — | ✓ | — | ✓ (16 ms) | ✓ (tablero en modo desarrollo) |
| `CheckMove` | Lee | — | ✓ | — | ✓ (16 ms; `LogMetrics` escribe cada medición en debug) | — (D-138) |
| `SaveProgress`, `Logout`, `UpdateSettings` | Escribe | — | ✓ | — | — | ✓ |
| `GetProgress`, `LoadLevels`, `GetSettings`, `GetSignedInAccount` | Lee | — | ✓ | — | — | ✓ |
| `SyncProgress`, `ImportGuestProgress` | Escribe | ✓ | ✓ | `SyncProgress` | — | ✓ |
| `DownloadLevels` | Escribe | — | ✓ | ✓ | — | ✓ (redactado) |
| `Register`, `Login` | Escribe | — | ✓ | ✓ (sin reintentar un tiempo agotado, D-184) | — | ✓ (redactado) |
| `GetLeaderboard` | Lee | — | ✓ | ✓ | — | ✓ (redactado); por fuera, `LeaderboardCacheProxy` (D-212) |
| `UsePower` | Escribe (en una `IUnitOfWork`: el gasto y el movimiento) | — | ✓ | — | ✓ | ✓ (tablero en modo desarrollo, como `ApplyMove`) |
| `PurchaseItem` | Escribe (en una `IUnitOfWork`: el gasto y el inventario) | — | ✓ | — | — | ✓ |
| `SelectTheme`, `SelectAvatar` | Escribe | — | ✓ | — | — | ✓ |
| `GetWallet` | Lee | — | ✓ | — | — | ✓ |

Ninguno de los cinco usa la red ni la sesión: la miel se gasta y se compra sin conexión (RN-TND-11, RN-COM-82). Los gastos viajan con `SyncProgress`, que ya tiene sesión y reintentos, y los trae `PullProgress`.

«Escribe» es cambiar el estado, en el dispositivo, en el servidor o en la partida que está en memoria; «lee» no cambia nada (CQS, §1).

Como `ApplyMoveUseCase` es genérico, sus aspectos aplican a las 4 variantes sin cambios (enunciado §3.5).

## 6. *Composition root* (capa 4)

| Momento | Qué se crea | Dónde |
|---|---|---|
| Arranque (`main.dart`) | Manejadores globales de errores (`installErrorHandlers`: los errores fuera de los casos de uso van al mismo `ILogger`, D-163), base de datos, adaptadores, `ILogger`, `IMetrics`, `AspectChain`, casos de uso que no dependen de una partida, Cubits de pantalla; registro de **topologías con su layout** (`TopologyEntry`, D-29) y de **módulos de variante** (`VariantModule`) | `app/lib/config/`, con `get_it` (*lazy singletons*) |
| Al abrir una partida | `topologyRegistry[figura].accept(OpenGame(module, opciones))` → el módulo crea su `VariantFamily<C>`, la `GameSession`, el codec del estado, los casos de uso de partida envueltos por `AspectChain` y el `GameCubit` | `VariantModule.open<C>()` (ARQ-02 §3.1) |
| Al pasar a segundo plano | Un `WidgetsBindingObserver` (`PauseOnBackground`, en la pantalla de partida) llama a `GameCubit.pause()`, que con `PauseGameUseCase` pausa, guarda un `snapshot()` nuevo y hace `flush()` de la partida guardada, y muestra la hoja de pausa | `app/lib/frameworks/lifecycle/` |

## 7. Mapa completo de patrones de la app (para el README)

> El texto final de esta sección va en el README, con enlaces al código; aquí queda la justificación (D-71, T-07).

Los 14 del dominio están detallados en `ARQ-02-MOTOR.md` §9. Aquí, todos con su ubicación prevista en el código:

| Patrón | Categoría | Capa | Dónde (ruta prevista) |
|---|---|---|---|
| Abstract Factory | Creacional | 1 | `hexa_variants/lib/src/*/hexa_*_factory.dart` (`VariantFamily`) |
| Builder | Creacional | 1 | `hexa_variants/lib/src/hexa_fit/fit_level_builder.dart`, `hexa_sort/sort_level_builder.dart` |
| Factory Method | Creacional | 1 | `hexa_topologies/lib/src/*/…_topology.dart` (`cellsOf`) |
| Singleton (por inyección) | Creacional | 4 | `app/lib/config/injection.dart` (`get_it`) |
| Bridge | Estructural | 1 · 4 | `hexa_engine/lib/src/board.dart` ↔ `GridTopology`; en la vista, `TopologyLayout` × pintor de contenido (ARQ-A-06) |
| Composite | Estructural | 1 | `hexa_engine/lib/src/shape.dart` |
| Decorator | Estructural | 1 · 2 | Puntuación (`StreakMultiplier`), reglas; aspectos `LoggingAspect`, `MetricsAspect`, `ExceptionAspect` |
| Proxy | Estructural | 2 | `SessionAspect` (protección); `LeaderboardCacheProxy` (caché del ranking, D-212) |
| Adapter | Estructural | 3 y 4 | Gateways HTTP sobre `ApiClient` e `IGameStateCodec` por variante (capa 3); `DioApiClient`, que envuelve dio (capa 4, D-203); repositorios Drift y de plataforma (capa 4, D-156) |
| Facade | Estructural | 4 | `AudioFacade`, con `audioplayers` (D-150); recibe solo un `SoundId` |
| Strategy | Comportamiento | 1 · 2 · 4 | `IGameRules`, `IScoringPolicy`, `IPieceSource`, `IProgressModel`; `RetryPolicy`, `CommandDescriber` (`MoveDescriber`); en la capa 4, `EventSounds` (qué sonido toca cada evento, uno por variante en su `VariantModule`, D-166) |
| Template Method | Comportamiento | 1 | `hexa_engine/lib/src/game_rules.dart` (`playTurn`) |
| State | Comportamiento | 1 | `hexa_engine/lib/src/phases.dart` |
| Observer | Comportamiento | 1 · 3 | `GameEngine.events`; Cubits (estados que escuchan los widgets) |
| Command | Comportamiento | 1 | `hexa_engine/lib/src/undo/move_command.dart` |
| Memento | Comportamiento | 1 | Estados inmutables + `UndoHistory` |
| Iterator | Comportamiento | 1 | `GridTopology.lines`, `ray`, `neighbors`; `validMoves` |
| Visitor | Comportamiento | 1 · 4 | `TopologyVisitor`; `TopologyEntryVisitor` en el *composition root* |

Total: 4 creacionales, 6 estructurales y 8 de comportamiento. RNF-09 pide al menos 2 por categoría.

## 8. SOLID, con un ejemplo real cada uno (RNF-08)

> El texto final de esta sección va en el README, con enlaces al código; aquí queda la justificación (D-71, T-07).

| Principio | Ejemplo | Por qué lo cumple |
|---|---|---|
| **S**, responsabilidad única | `HexaLinesRules` solo valida y aplica; la puntuación está en `LinesScoring`, las piezas en `WeightedRandomPieceSource` y el guardado en `DriftSavedGameRepository` | Cambiar la fórmula de puntaje no toca las reglas ni la persistencia |
| **O**, abierto/cerrado | Una 5ª variante es una carpeta nueva en `hexa_variants` y un `VariantModule`; una figura nueva, una `GridTopology` y su `TopologyEntry` | `GameEngine`, `Board` y los casos de uso no se modifican (`EXTENSIBILITY.md`) |
| **L**, sustitución de Liskov | `GameEngine` funciona con cualquier `IGameRules`; `HexaFitRules` cambia `evaluate` para que nunca haya derrota y sigue cumpliendo el contrato (devuelve un `GameOutcome` válido) | El motor no pregunta qué variante tiene (RNF-02) |
| **I**, segregación de interfaces | `IUndoable`, `ITimed`, `IRandomSeeded` e `ILevelBased` separadas; Hexa Lines no recibe `IUndoable` (D-33). `UndoHistory` solo ve `UndoableEngine`, no todo el motor | Nadie depende de métodos que no usa |
| **D**, inversión de dependencias | `ApplyMoveUseCase` depende de `ISavedGameRepository` (capa 2), que implementa `DriftSavedGameRepository` (capa 4, D-156); el dominio define `IMonotonicClock` y la plataforma lo implementa | Las dependencias apuntan hacia el núcleo (§3.4) |

## 9. Diagramas (D-43)

| Diagrama | Fuente editable | Imagen para el README | Cómo se genera |
|---|---|---|---|
| Clases, general (notación UML de plantilla, §4.1) | `docs/diagrams/clases.puml` | `docs/diagrams/clases.png` | DanielHaro28, con la extensión de PlantUML de VS Code (exportar a PNG) |
| Clases, detalle del motor | `docs/diagrams/clases-motor.puml` | `docs/diagrams/clases-motor.png` | Igual |
| Clases, detalle de las variantes | `docs/diagrams/clases-variantes.puml` | `docs/diagrams/clases-variantes.png` | Igual |
| Clases, detalle de aplicación y adaptadores | `docs/diagrams/clases-aplicacion.puml` | `docs/diagrams/clases-aplicacion.png` | Igual |
| Capas Clean (§4.2) | `docs/diagrams/capas.mmd` | `docs/diagrams/capas.png` | Generada con Mermaid al escribirlo |
| Extensibilidad (§4.3) | `docs/diagrams/extensibilidad.mmd` | `docs/diagrams/extensibilidad.png` | Generada con Mermaid al escribirlo |

El general muestra las 4 capas y las interfaces por las que se comunican; los de detalle repiten esas interfaces solo con su nombre (marcadas «motor») para que se pueda seguir de uno a otro (D-76). Cuando el código exista, los nombres se revisan contra las clases reales.

## 10. Decisiones de este documento

D-38 a D-41 y D-43, en `docs/DECISIONES.md` (D-67); D-160 (`ICommandService` y `Either`), D-161 (los adaptadores lanzan, los casos de uso devuelven, y las excepciones son el aspecto más interno), D-162 (alcance de TEC-03), D-163 (destino del registro), D-170 (`Either` es una mónada), D-171 (`runEither` deshace la unidad ante un `Left`), D-172 (los fallos de la cola de la partida guardada), D-173 (las métricas van dentro del registro), D-174 (cómo el aspecto de sesión comprueba la vigencia), D-175 (el aspecto de sesión registra lo que rechaza), D-182 (el `Retry-After` llega en el `NetworkFailure`), D-183 (el tope de espera de un 429 y el error de demasiados intentos) y D-184 (`Register` y `Login` no reintentan un tiempo agotado); D-164 (los errores de producción no se envían a ningún servicio); D-167 (si el nivel elegido ya no está al empezar, `StartGameUseCase` devuelve un `RuleFailure`); D-262 a D-266 y D-269 (miel, historial de gastos, sincronización del saldo, resultado sin poderes, `UsePowerUseCase` y la tienda, §3.1 y §4).
