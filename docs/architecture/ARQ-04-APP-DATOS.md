# ARQ-04 — Modelo de datos local de la app (Paso 5)

| Campo | Valor |
|---|---|
| Estado | Borrador para revisión del equipo, basado en D-27, D-37, D-45, D-47 a D-49; la miel y el resultado sin poderes, en D-263 y D-265 (10-12) |
| Fecha | 2026-11-19 |
| Repositorio | `hexablock-app` (`docs/architecture/ARQ-04-APP-DATOS.md`) |
| Parte de | `ARQ-01-APP-GENERAL.md` §4 (persistencia) y `ARQ-03-APP-DETALLE.md` (puertos) |
| Contrato | `docs/contracts/` (copia idéntica de la del repo de la API, D-23) |
| Diagrama | `docs/diagrams/d2/datos.svg`, generado desde `app_database.dart` (D-297) |

## 1. Dónde se guarda cada cosa

| Dato | Dónde | Por qué |
|---|---|---|
| Perfiles, resultados, récords, partidas guardadas, niveles descargados y cursores | **Drift** (SQLite) | Consultas por clave, transacciones y migraciones probadas (ADR-001 §2.1) |
| Historial de gastos y último saldo del servidor | **Drift** (SQLite) | El gasto y el movimiento del poder van en una transacción (RN-POD-13, RN-TND-10) |
| Catálogo de la tienda y configuración de economía | `assets/shop/catalog.json` y `assets/economy/economy.json` | Viajan dentro del APK, con copia idéntica en la API (RN-TND-02, D-269) |
| Ajustes (figura, idioma, sonido, símbolos de las fichas) | `shared_preferences` | Pocos valores sueltos |
| JWT | `flutter_secure_storage` (Keystore de Android) | Es una credencial (SEC-MOB-01); nunca va a SQLite ni a los registros |
| Niveles incluidos | `assets/levels/<gameId>/<id>.json` | Viajan dentro del APK; el CI los valida con `level.schema.json` y el validador del dominio |

## 2. Tablas

![Modelo de datos de la app](../diagrams/d2/datos.svg)

| Tabla | Clave | Contenido |
|---|---|---|
| `profiles` | `id` | `guest` (siempre existe) o el `sub` del JWT de una cuenta. Hay un solo perfil activo (RN-COM-81, 88, 89) |
| `level_results` | perfil, `gameId`, figura, nivel | El mejor intento de cada nivel completado de Fit y Sort (D-45, D-49). Si un nivel está en la tabla, está completado |
| `records` | perfil, `gameId`, figura | El récord de Lines y Merge |
| `saved_games` | perfil, `gameId`, figura | La partida en curso o en pausa (D-37). `codec_version` permite leer partidas guardadas por una versión anterior del APK |
| `downloaded_levels` | `gameId`, `id` (desde la versión 2, D-202) | Niveles bajados de la API, ya validados (RN-COM-71, 76), con el JSON del contrato que escribe y vuelve a leer `LevelMapper` |
| `level_sync_cursors` | `gameId`, figura | El `nextCursor` de la última descarga (D-48, RN-COM-77) |
| `spend_entries` (desde la versión 3, ECO-01) | perfil e `id` (UUID generado en el teléfono) | Una entrada del historial de gastos (RN-ECO-20): perfil, `kind` (`purchase` o `power`), el artículo o el poder (`itemId`), los tarros pagados (0 si se usó el inventario), las unidades de inventario que suma o resta, `created_at` y `pending` (todavía no se envió al servidor, D-49). Solo se agregan filas; una rechazada por el servidor se borra (RN-ECO-33) |
| `wallet_snapshot` (desde la versión 3, ECO-01; la llena ECO-02) | perfil | Lo último que devolvió el servidor para la cuenta (RN-ECO-31): miel ganada, gastada (el saldo es la resta, no se guarda), inventario (JSON `{itemId: unidades}`) y `updated_at`. El invitado no tiene fila (RN-ECO-35) |

`level_results` y `records` suman en la versión 4 el **resultado sin poderes** (RN-COM-116, ECO-05): `level_results` agrega el mejor intento sin poderes (`ranked_moves`, `ranked_stars`, `ranked_time_ms`, `ranked_score` y `ranked_achieved_at`, todas opcionales: un nivel completado solo con poderes no lo tiene), y `records` el récord sin poderes (`ranked_score` y `ranked_achieved_at`). Cada uno se consolida aparte y viaja con la misma marca `pending` de su fila.

Todas las fechas se guardan como milisegundos UTC (`int`) y se convierten a ISO 8601 al hablar con la API (D-46).

**Bosquejo en Drift** (una tabla; las demás siguen el mismo estilo):

```dart
class LevelResults extends Table {
  TextColumn get profileId => text().references(Profiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get gameId => text()();
  TextColumn get topology => text()();
  TextColumn get levelId => text()();
  IntColumn get stars => integer().nullable()();   // Fit only
  IntColumn get timeMs => integer().nullable()();  // Fit only
  IntColumn get moves => integer()();
  IntColumn get score => integer().nullable()();   // Sort only
  IntColumn get achievedAt => integer()();          // ms UTC
  BoolColumn get pending => boolean().withDefault(const Constant(true))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {profileId, gameId, topology, levelId};
}
```

## 3. Guardar un resultado (`SaveProgressUseCase`)

En **una transacción**:
1. Se lee la fila del nivel (o del récord) del perfil activo.
2. Se consolida con el resultado nuevo usando el **mismo criterio que el servidor** (RN-COM-83; empate por `achievedAt` más antiguo).
3. Si el resultado mejoró, se escribe la fila con `revision + 1` y, si pertenece a una cuenta, con `pending = true` (para el perfil `guest` se escribe con `pending = false`, RN-COM-81, D-209; solo pasa a `pending = true` al importarlo a una cuenta, RN-COM-88, §4). Si no mejoró, no se toca nada y no hay nada que enviar.
4. Se borra la partida guardada de esa variante y figura (RN-COM-35).

Una partida **sin poderes** consolida también las columnas `ranked_*` de la fila en el mismo paso; una **con poderes** solo consolida el récord o el mejor intento (RN-COM-116, RN-POD-30).

La transacción es `IUnitOfWork.run` (D-158) y solo se deshace si algo lanza. Si un caso de uso que escribe en ella puede devolver un `Left` (una regla que lo detiene después de escribir), usa `runEither`, que deshace la transacción y devuelve el `Left` sin cambios (D-171).

## 4. Sincronizar (`SyncProgressUseCase`, RN-COM-86, D-49)

Lo implementan `SyncProgressUseCase` (capa 2), `HttpProgressGateway` (capa 3) y `LocalSyncOutbox` (capa 3) sobre `DriftProgressStorage` (capa 4, D-292), que lee las marcas `pending` y quita cada una con un `UPDATE … WHERE revision = …` (API-03).

1. Por cada `gameId` con filas `pending`, se arma el cuerpo de `PUT /v1/me/progress/{gameId}`. Las filas se agrupan por figura, con la forma de `progressUpdate`: el mapa `levels` lleva **solo** los niveles pendientes.
2. Con la respuesta se consolida cada fila con lo que devolvió el servidor.
3. Se quita la marca `pending` **solo si `revision` no cambió desde que se armó el envío**. Si el jugador mejoró el nivel mientras la petición viajaba, la fila sigue pendiente y sale en la próxima sincronización. Así nunca se pierde un cambio.
4. Si la petición falla (sin red, 429, 5xx), las filas siguen pendientes. Reintentar es seguro (RN-COM-84).
5. Si la respuesta es 401, se borra el JWT y se pide iniciar sesión; las filas pendientes no se tocan (RN-COM-87).

**Cuándo se envía** (API-08, D-223): `SyncCubit` (ARQ-03 §4) ejecuta `SyncProgress` al abrir la app con red, cada vez que la red vuelve con la app abierta y cada vez que una partida guarda su progreso (`SyncAfterSave`), sin que el juego espere. Sin red no envía y las filas siguen pendientes (RN-COM-85); con la sesión vencida, `SessionAspect` lo detiene antes de leer la cola y la pantalla pide iniciar sesión (RN-COM-87).

**Al iniciar sesión en un dispositivo nuevo** (RN-COM-90): `GET /v1/me/progress` → se consolida con las filas del perfil de la cuenta. Lo implementa `PullProgressUseCase` (API-03 5/5, D-213, D-224): en una transacción, cada resultado en el que gana el servidor se escribe con `LocalSyncOutbox.keepConfirmed`, con `pending = false` y `revision + 1`; uno en el que gana el dispositivo no se toca y sigue pendiente si lo estaba. Si la consolidación toma el resultado general de un dispositivo y el resultado sin poderes del otro, guarda ambos en la fila y la deja pendiente para que el servidor reciba el resultado combinado (RN-COM-116). La app la pide después de cada inicio de sesión que sale bien, no solo en un dispositivo nuevo: la consolidación da lo mismo si se repite (RN-COM-84). Si no hay red o la descarga falla, `SyncCubit` la repite cuando vuelve la red mientras la app sigue abierta; si se cierra la app antes, espera al próximo inicio de sesión (D-224). **Importar el progreso de invitado** (RN-COM-88): `ImportGuestProgressUseCase` (API-06, D-225, D-226), en una transacción, lee todas las filas de `guest` (`LocalProgressRepository.all`), consolida cada juego y figura con las de la cuenta y guarda el resultado con `save`. Así, quedan con `pending = true` y `revision + 1` solo los resultados en los que ganó el invitado, y un nivel que no cambió queda como estaba. Después borra las filas de ese juego y figura de `guest` (`remove`), para que no se importen dos veces ni en dos cuentas. Si algo falla, la transacción se deshace entera.

**Gastos de miel** (RN-ECO-30 a 35, D-263, ECO-02). La cola de los gastos son las filas de `spend_entries` con `pending`, igual que los resultados (D-49):
1. `UsePowerUseCase` y `PurchaseItemUseCase` escriben la entrada con `pending = true` en la misma transacción que el movimiento o el inventario. El invitado también escribe sus entradas, pero no las envía (RN-ECO-35).
2. `SyncProgressUseCase`, después del progreso, envía las pendientes de la cuenta en un lote con `POST /v1/me/wallet/spends`. Las envía después del progreso porque el servidor calcula la miel ganada con el progreso que ya tiene (RN-ECO-31).
3. El servidor las guarda **por id**: una entrada repetida no se duplica (RN-ECO-30). Responde por entrada (aceptada o rechazada con su motivo) y con el saldo de la cuenta.
4. En una transacción: las aceptadas pasan a `pending = false`, las rechazadas se borran (la compra se deshace; un poder ya usado no se revierte en el tablero, RN-ECO-33), el historial que devuelve el servidor se junta por id sin marcarlo pendiente (las entradas de otro teléfono, RN-ECO-32) y el saldo se escribe en `wallet_snapshot`. Las pendientes viajan en lotes de hasta 100 (el límite del contrato). El teléfono **nunca** envía miel ganada (RN-ECO-31).
5. Si la petición falla, las entradas siguen pendientes. Reenviar es seguro, porque el servidor junta por id (RN-ECO-32).

Al **iniciar sesión**, `PullProgressUseCase` pide además `GET /v1/me/wallet`: junta el historial de la cuenta con las filas locales por id (unión, sin marcarlas pendientes) y escribe `wallet_snapshot` (RN-ECO-34). Al **importar** el progreso de invitado, sus entradas pasan a la cuenta con `pending = true` en la misma transacción (RN-ECO-35). Al **cerrar sesión**, las filas de la cuenta se quedan para cuando vuelva (RN-ECO-36).

## 5. Niveles disponibles

La lista de una variante y figura es la **unión** de los niveles incluidos y de `downloaded_levels`. Para Sort, también entran los de figura `any`. Si un `id` está en los dos lados, gana el de mayor `version` (RN-COM-72). La lista se ordena por `order`. El desbloqueo se calcula con `level_results`: el nivel 1 siempre está disponible y cada nivel completado desbloquea el siguiente (RN-COM-73).

**Descarga** (`DownloadLevelsUseCase`, al abrir la selección de niveles, después de mostrar los incluidos y los descargados, D-206):
1. Pide `GET /v1/levels` con el cursor guardado, página por página.
2. Valida cada nivel con el esquema y con el validador de su variante, que lo arma con el *mapper* y el builder del dominio sobre la figura del juego (`SortLevelValidator`, D-205). Si un nivel falla, se descarta solo él, nunca se guarda y se cuenta en el resultado; `LoggingAspect` lo registra en modo desarrollo con `LevelDownloadDescriber` (RN-COM-71, 76, D-200).
3. Guarda los válidos de cada página y su `nextCursor` en una sola transacción, así una descarga cortada se retoma sin huecos. Se detiene en la primera página que no está llena, en una que devuelve el mismo cursor o a las 20 páginas (D-201).

Lo implementa `LocalLevelRepository` (capa 3, D-202, D-292): los incluidos los lee `AssetLevelSource` (capa 4) y los descargados salen de `DriftDownloadedLevelStorage` (tabla `downloaded_levels`, de la figura de la clave y de `any`, ordenados por `order` e `id`). Una fila que ya no se lee como nivel del contrato se omite, y los demás niveles siguen jugables (SEC-MOB-06); otro error del almacenamiento es una `PersistenceException` (D-39).

## 6. Migraciones

Una actualización del APK no puede perder el progreso. Cada cambio de tablas:
- sube el `schemaVersion` de Drift;
- trae su paso de migración;
- trae una prueba que migra una base de la versión anterior (con los volcados de esquema de Drift).

La versión 1 es la de PRG-03 (`app/drift_schemas/drift_schema_v1.json`). La **versión 2** (LVL-01 2/4, D-202) cambia la clave de `downloaded_levels` a `(gameId, id)`: la migración reconstruye la tabla y copia sus filas. La **versión 3** (ECO-01, D-263) crea `spend_entries` y `wallet_snapshot`. La **versión 4** (ECO-05, D-265) agrega a `level_results` y `records` las columnas del resultado sin poderes; van en versiones separadas para que los dos Issues no cambien la misma migración. Las columnas nuevas son opcionales, así que las filas que ya existen no se reconstruyen: la migración copia el récord y el mejor intento de cada fila como su resultado sin poderes, porque antes de esta versión no había poderes (RN-COM-116). La **versión 5** (TND-02, D-273) agrega a `profiles` la columna opcional `avatarId`. Si dos Issues cambian las tablas, el segundo que se integra toma el siguiente número. Cada versión nueva, desde `app/`:
1. agrega su volcado con `dart run drift_dev schema dump lib/frameworks/persistence/app_database.dart drift_schemas/`;
2. regenera los pasos con `dart run drift_dev schema steps drift_schemas/ lib/frameworks/persistence/app_database.steps.dart` y escribe el suyo en `stepByStep` de `app_database.dart`, sobre las tablas como las dejó esa versión;
3. regenera el esquema de cada versión para las pruebas con `dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/generated_migrations/` y prueba la migración en `test/frameworks/persistence/app_database_migration_test.dart` (`DatabaseMigrationTestApi`). El CI regenera el código de Drift y falla si `app_database.g.dart` no coincide con las tablas (#149), así un cambio de tablas no pasa sin regenerar.

## 7. Seguridad

| Riesgo | Medida |
|---|---|
| Robo del token | Solo en `flutter_secure_storage`; nunca en SQLite, en `shared_preferences` ni en los registros (SEC-MOB-01, SEC-WEB-06) |
| Copia de seguridad del teléfono | **Propuesta** (no está en SECURITY-BASELINE): dejar que Android respalde la base Drift, que no tiene secretos, para que un invitado recupere su progreso al cambiar de teléfono; y **excluir** del respaldo el archivo de `flutter_secure_storage` con reglas de respaldo, porque el token cifrado no se puede descifrar en otro teléfono. Se confirma al implementar |
| Niveles manipulados | Un nivel descargado solo se guarda si pasa todas las validaciones, y se vuelve a leer con `LevelMapper`: una fila rota se omite (SEC-MOB-06, D-202) |
| Progreso editado a mano en un teléfono con *root* | No se puede evitar en el cliente; el servidor rechaza lo no plausible (RN-COM-108) |

## 8. Formato de la partida guardada

`saved_games.state_json` no es parte del contrato con la API: nunca sale del teléfono. Lo escribe y lo lee el `IGameStateCodec<TState>` de cada variante (ARQ-03-APP, puertos). Reglas:
- guarda el estado completo, el estado del generador (RN-COM-42), el historial de deshacer y el tiempo activo (D-37). El historial es un `UndoSnapshot`: los estados a los que se puede deshacer y rehacer, escritos con el mismo codec del estado, sin movimientos (D-107). El estado actual no se repite en él; la escritura va en la cola del repositorio, fuera del turno. Lo que se escribe es el `SavedGame<TState>` de `GameSession.snapshot()` (D-113), y el codec de una variante con cronómetro siempre escribe su tiempo activo, porque continuar sin él le daría a Fit un tiempo de cero (RN-HF-62);
- `codec_version` sube cuando cambia el formato. El códec puede declarar versiones anteriores compatibles. El de Hexa Sort escribe la versión 3 con los modificadores del nivel y sus contadores actuales. Lee las versiones 1 y 2 como partidas sin modificadores y asigna cero usos de poderes al leer la versión 1. Una fila de versión incompatible o dañada se borra, se registra como advertencia solo con el tipo del error (D-172) y `load` devuelve «no hay partida»; el aviso al jugador va en la pantalla de inicio (NAV-04). El progreso vive en otras tablas;
- las celdas se escriben como en los archivos de configuración (`[q, r]`, D-219) y una partida de Hexa Sort lleva su nivel completo (RN-COM-115, D-165);
- guarda los **usos de poderes** de la partida (RN-POD-16), los **modificadores** del estado con sus contadores (avispas, panales, cera, hielo, piedras, fichas dormidas…, RN-MOD-04) y si la partida está **en rescate** (`inRescue`, RN-POD-22, ARQ-02 §8.1). Agregarlos sube el `codec_version` de la variante. Hexa Lines escribe v3 con flores, cera e hielo. Puede continuar una partida v2 sin modificadores y una v1 con cero usos de poderes y sin modificadores. Hexa Fit escribe v2 con los usos de poderes, el tiempo que detuvo el Reloj de arena y las piezas de una celda de lo que se derritió; lee una v1 con cero usos y sin piezas derretidas;
- cada codec tiene una prueba de ida y vuelta: guardar, leer y comparar que el estado sea idéntico, incluida la siguiente pieza que sale del generador.

