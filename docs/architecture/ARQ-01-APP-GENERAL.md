# ARQ-01 — Arquitectura general de la app

| Campo | Valor |
|---|---|
| Estado | Borrador para revisión del equipo (Paso 2) |
| Fecha | 2026-11-11 (revisión de coherencia: 12-11) |
| Repositorio | `hexablock-app` (`docs/architecture/ARQ-01-APP-GENERAL.md`) |
| Relacionados | `ARQ-00-SISTEMA.md` (compartido), `ADR-001-tech-stack.md`, `03-REQUISITOS.md` (RNF-01 a 11), `02-RN-TOPOLOGIAS.md` |

## 0. Alcance de este documento

**Decide:** las capas, los paquetes y su grafo de dependencias, qué componente vive en cada capa, los puertos principales, los flujos de alto nivel, dónde se configura cada variante y cada topología, y qué controla el CI.

**No decide** (se deja para los pasos siguientes):
- **Paso 3, motor genérico (lo decide el equipo):** firmas de los genéricos (`TCell`, `TMove`, `TState`), hasta qué capa llega `TCoord` (la coordenada como parámetro genérico ya está decidida: D-07, ARQ-A-09), máquina de estados, modelo de eventos, cómo se implementa deshacer.
- **Paso 4, arquitectura detallada:** firmas de los casos de uso, mapa de patrones (patrón → clase → por qué), aspectos AOP concretos, diagramas oficiales y `EXTENSIBILITY.md`. Hecho en `ARQ-03-APP-DETALLE.md`, `docs/diagrams/` y `docs/EXTENSIBILITY.md` (D-38 a D-43).

**Estados:** ✅ ya decidido (ADR-001 o enunciado) · 🟡 propuesta para que el equipo confirme.

---

## 1. Qué tiene que cumplir esta arquitectura

| Requisito | Qué le exige a la arquitectura |
|---|---|
| RNF-01, 02 (un solo motor genérico, sin condicionales por variante) | El motor no puede **ver** ninguna variante: ni importarla ni nombrarla |
| RNF-03 (5ª variante sin tocar el motor) | Agregar una variante = código nuevo + registro en configuración |
| RNF-04 (topología intercambiable, hasta cubos) | El motor y las reglas dependen de la **abstracción** de topología; su dibujo es otra pieza, en presentación |
| RNF-06 (Clean: el dominio no depende de nada externo) | Dominio sin Flutter, sin base de datos y sin red. Se prueba con `dart test` |
| RNF-07 (casos de uso genéricos) | Los casos de uso no pueden **ver** las variantes |
| RNF-10 (AOP sin librerías) | Los casos de uso tienen una interfaz común que se puede decorar |
| RNF-20 (determinismo) | El azar y el reloj entran por puertos inyectables |
| RNF-34 (offline) | Todo el juego funciona con adaptadores locales; la red es opcional |

## 2. Las cuatro capas

```mermaid
flowchart TB
    subgraph C4[Capa 4 · Frameworks e infraestructura]
        direction TB
        F[Flutter: widgets y painters<br/>Drift / SQLite · dio / HTTP<br/>audio · almacenamiento seguro · preferencias]
        subgraph C3[Capa 3 · Adaptadores de interfaz]
            direction TB
            A[Cubits / ViewModels<br/>repositorios y gateways<br/>mappers y DTOs]
            subgraph C2[Capa 2 · Casos de uso]
                direction TB
                U[casos de uso genéricos<br/>puertos · aspectos AOP]
                subgraph C1[Capa 1 · Entidades / dominio]
                    E[motor genérico<br/>topologías<br/>reglas de las 4 variantes]
                end
            end
        end
    end
    F --> A --> U --> E
```

Las dependencias apuntan **siempre hacia adentro**: una capa puede usar cualquiera más interna (la 4 a la 3, la 2 y la 1) y nunca una más externa.

**Dependencia y llamada no son lo mismo.** Una dependencia es un `import` o una referencia a un tipo, y solo va hacia adentro. Una llamada sí puede ir hacia afuera en tiempo de ejecución: un caso de uso llama a `IProgressRepository`, que declara la capa 2, y quien responde es `LocalProgressRepository` (capa 3) sobre `DriftProgressStorage` (capa 4). La capa interna solo conoce su puerto; la implementación se la entrega el *composition root* (inversión de dependencias). `docs/diagrams/d2/dependencies.md` lista las dependencias resueltas del código, no las llamadas.

**La excepción de composición.** `app/lib/config/` y `main.dart` (capa 4) importan todas las capas, también las variantes y las topologías, porque arman la app: crean las implementaciones, registran los módulos y envuelven los casos de uso con los aspectos. El resto de `app/lib/` no tiene esa licencia, y el script de arquitectura falla si una parte genérica importa una variante (§8).

| Capa | Qué contiene | Qué **no** puede contener |
|---|---|---|
| **1. Entidades** | Motor genérico (tablero, ciclo de turno, estados, historial, eventos de dominio); abstracciones de topología, fuente de piezas, puntuación, progreso y azar (xorshift32); topologías concretas (hexágonos, cuadrados, triángulos, cubos); reglas, puntuación, fuentes y criterios de mejor intento de las 4 variantes; validadores de niveles; consolidación del progreso | Flutter, Drift, dio, `dart:io`, reloj del sistema, cualquier paquete de terceros |
| **2. Casos de uso** | Casos de uso **genéricos** (iniciar partida, aplicar movimiento, deshacer, rehacer, pausar, guardar progreso, sincronizar, cargar niveles, iniciar y cerrar sesión, importar progreso de invitado, consultar ranking); **puertos** (interfaces) que necesitan; **aspectos** como decoradores que solo dependen de puertos | Implementaciones concretas, Flutter, cualquier nombre de variante |
| **3. Adaptadores** | Cubits (uno por tipo de pantalla, genéricos sobre la variante); presentadores y modelos visuales de la partida; gateways; repositorios locales (`Local*Repository`) sobre las interfaces de almacenamiento que implementa la capa 4 (D-292); mappers dominio ↔ DTO y la serialización del estado de cada variante | Widgets, consultas SQL, detalles HTTP, imports de `app/lib/frameworks/` |
| **4. Frameworks** | Widgets, `CustomPainter` por topología y por contenido de celda, base de datos Drift y sus drivers `Drift*Storage` / `SavedGameStore` / `DriftUnitOfWork`, cliente dio (`DioApiClient`), audio, lectores de assets, almacenamiento seguro (`FlutterSecureKeyValueStore`), preferencias (`PrefsKeyValueStore`), i18n (ARB), `main.dart` y el *composition root* (D-292) | Reglas de juego |

## 3. Paquetes del repositorio (pub workspace)

La regla de dependencia no se deja a la disciplina: **la hace cumplir el gestor de paquetes**. Un paquete solo puede importar lo que declara en su `pubspec.yaml`.

```
hexablock-app/
├── pubspec.yaml                 # workspace: lista los paquetes (un solo pubspec.lock)
├── analysis_options.yaml        # análisis estricto; cada paquete lo incluye
├── packages/
│   ├── hexa_engine/             # Capa 1 · motor genérico y abstracciones
│   ├── hexa_topologies/         # Capa 1 · hexágonos, cuadrados, triángulos, cubos
│   ├── hexa_variants/           # Capa 1 · Lines, Fit, Sort, Merge (una carpeta por variante)
│   └── hexa_application/        # Capa 2 · casos de uso, puertos, aspectos
├── testing/                     # Solo pruebas · nunca se compila en la app (D-177)
│   ├── hexa_test_support/       # fakes, stubs, Testing API y Mothers compartidos (D-56, D-176)
│   └── hexa_variants_test_support/  # Object Mothers de las variantes, para el dominio y la app
├── app/                         # Capas 3 y 4 · aplicación Flutter
│   ├── lib/
│   │   ├── adapters/            # Capa 3
│   │   │   ├── presentation/    #   cubits por tipo de pantalla
│   │   │   ├── repositories/    #   repositorios locales sobre puertos de almacenamiento (D-292)
│   │   │   ├── gateways/        #   implementaciones de los puertos remotos
│   │   │   └── mappers/         #   DTO ↔ dominio, serialización por variante
│   │   ├── frameworks/          # Capa 4
│   │   │   ├── ui/              #   pantallas, widgets, painters (topología × contenido)
│   │   │   ├── persistence/     #   Drift (tablas, migraciones) y drivers de almacenamiento (D-292)
│   │   │   ├── network/         #   dio, interceptores
│   │   │   └── platform/        #   audio, almacenamiento seguro, preferencias y sus repositorios, logger
│   │   ├── config/              #   registro de variantes y topologías
│   │   └── main.dart            #   composition root (get_it)
│   ├── android/                 #   proyecto Android generado por flutter create
│   ├── assets/                  #   niveles incluidos, configuración por variante, audio, l10n
│   └── test/                    #   pruebas de widget, de navegación y de integración
├── tools/                       # scripts de CI (verificación de arquitectura, validador de niveles)
└── docs/
```

### 3.1 Grafo de dependencias permitido

```mermaid
flowchart BT
    ENG[hexa_engine]
    TOP[hexa_topologies] --> ENG
    VAR[hexa_variants] --> ENG
    APPL[hexa_application] --> ENG
    APP[app · Flutter] --> APPL
    APP --> VAR
    APP --> TOP
    APP --> ENG
```

| Paquete | Puede depender de | **No** puede depender de | Por qué |
|---|---|---|---|
| `hexa_engine` | Nada (solo el SDK de Dart) | Ningún otro paquete | Es el centro: si el motor no ve las variantes, no puede tener condicionales sobre ellas (RNF-02) |
| `hexa_topologies` | `hexa_engine` | `hexa_variants`, `hexa_application` | Una topología no sabe a qué se juega encima. Agregar una figura nueva es agregar clases aquí; el motor no cambia |
| `hexa_variants` | `hexa_engine` | `hexa_topologies` (solo en pruebas), `hexa_application` | Las reglas usan la **abstracción** de topología (RN-COM-10); así funcionan con cualquiera |
| `hexa_application` | `hexa_engine` | `hexa_variants`, `hexa_topologies` | Si la capa de casos de uso no ve las variantes, no puede haber un caso de uso por juego (RNF-07) |
| `app` | Todos | — | Es la capa externa; el composition root conecta todo |

Los cuatro paquetes de dominio y aplicación no tienen dependencias de terceros. Como dependencias de desarrollo solo tienen `test` y los paquetes de prueba del repo (`hexa_test_support` y, en `hexa_variants`, también `hexa_topologies` y `hexa_variants_test_support`).

`hexa_test_support` depende de `hexa_engine` y `hexa_application`, y solo es `dev_dependency` de la app y de `packages/`; el código de prueba de `testing/` sí puede tenerlo como dependencia (D-177). Su único fin es que los dobles de prueba se escriban una vez (D-56).

`testing/` guarda todo el código de prueba compartido, separado de `packages/`, que queda solo para producción (D-177). `testing/hexa_variants_test_support` depende de `hexa_engine`, `hexa_topologies`, `hexa_variants` y `hexa_test_support`, y es `dev_dependency` de `hexa_variants` y de la app. Compilar la app nunca lo compila.

### 3.2 Qué hay que tocar para extender

| Cambio | Archivos nuevos | Archivos que se modifican | Motor |
|---|---|---|---|
| **5ª variante** | Carpeta en `hexa_variants/`; su mapper en `app/adapters/mappers/`; su painter de contenido de celda en `app/frameworks/ui/`; su configuración en `assets/` | Solo el **registro** en `app/lib/config/` | **Sin cambios** |
| **Nueva topología** | Clase en `hexa_topologies/`; su layout en `app/frameworks/ui/`; su anexo en `02-RN-TOPOLOGIAS.md`; su catálogo de piezas | Solo el **registro** en `app/lib/config/` | **Sin cambios** |
| **Cambio de regla** (por ejemplo, otro puntaje) | Una nueva estrategia de puntuación, o un cambio de configuración | La configuración de la variante | **Sin cambios** |
| **Un poder** | Su `TMove` en la carpeta de la variante; su ícono, sonido y animación en `app/` | `availablePowers` de la variante, el catálogo `app/assets/shop/catalog.json` (y su copia en la API) y los `.arb` | **Sin cambios** |
| **Un modificador** | Su campo en el estado de la variante y su regla en los pasos del turno; su ícono | La configuración de la variante (umbrales) o la sección `variant` de los niveles | **Sin cambios** |
| **Un artículo de la tienda** | Su ícono o su juego de tokens (tema) | Solo el catálogo (y su copia en la API) y los `.arb` | **Sin cambios** |

El paso a paso completo, con las clases y rutas previstas, está en `docs/EXTENSIBILITY.md` (§5 a §7 para poderes, modificadores y tienda; el plan de esos módulos, en `docs/plan/poderes-y-miel/README.md`).

## 4. Componentes por capa

### 4.1 Capa 1 — dominio

| Componente | Paquete | Responsabilidad |
|---|---|---|
| Motor genérico | `hexa_engine` | Ciclo de turno validar → aplicar → resolver → evaluar → notificar (RN-COM-20); estados de la partida; historial para deshacer y rehacer; eventos de dominio |
| Abstracción de topología | `hexa_engine` | `Coord` y `GridTopology<TCoord extends Coord>` (D-07, opción A): Las operaciones de RN-COM-10: celdas, vecinas ordenadas, ejes, líneas, direcciones, rayos, giros, normalización |
| Abstracciones de variante | `hexa_engine` | Reglas, fuente de piezas, puntuación, modelo de progreso y **fábrica de variante** (Abstract Factory, obligatorio) |
| Azar | `hexa_engine` | Puerto de azar con semilla e implementación xorshift32 (RN-COM-40 a 45) |
| Progreso | `hexa_engine` | Modelo de progreso genérico y **consolidación** (RN-COM-83), parametrizada por el criterio de mejor intento de cada variante |
| Topologías concretas | `hexa_topologies` | Anexos A a D de `02-RN-TOPOLOGIAS.md`: por cada figura, su coordenada y su topología (`HexCoord` + `HexTopology`, `SquareCoord`, `TriCoord`, `CubeCoord`…). Aquí vive también **`HexBoard<TCell>`**, el nombre que usa el enunciado para el tablero hexagonal: **no** puede vivir en `hexa_engine`, porque usa la topología hexagonal |
| Variantes | `hexa_variants` | Por variante: reglas, puntuación, fuente de piezas, criterio de mejor intento, validador de niveles (estructural y geométrico) y su fábrica |
| Poderes y rescate | `hexa_engine` (genérico) y `hexa_variants` (cada poder) | `IPowerCapable` y `PowerSpec` (sin nombres de poderes) y la fase en rescate en el motor; los movimientos de poder (`SortHammerMove`…) y los modificadores (`SortState.wasps`…) en cada variante (ARQ-02 §7.1, §8.1; D-266, D-267, D-270) |

### 4.2 Capa 2 — casos de uso y puertos

**Casos de uso genéricos** (los nombres siguen el enunciado §3.4; las firmas están en `ARQ-03-APP-DETALLE.md` §3):

| Caso de uso | Qué hace | Puertos que usa |
|---|---|---|
| `StartGameUseCase` | Crea una partida de cualquier variante a partir de su configuración (y nivel, si aplica) | Registro de variantes, `ILevelSource`, semilla |
| `ApplyMoveUseCase` | Aplica un movimiento con el motor | — |
| `UndoMoveUseCase` / `RedoMoveUseCase` | Deshace o rehace, si la variante lo permite | — |
| `PauseGameUseCase` / `ResumeGameUseCase` | Pausa y reanuda; al pausar, guarda la partida (RN-COM-33) | `ISavedGameRepository` |
| `SaveProgressUseCase` | Guarda el resultado en el perfil activo y lo marca como pendiente de enviar | `IProgressRepository`, `ISyncOutbox` |
| `SyncProgressUseCase` | Envía los resultados pendientes y consolida las respuestas (D-49) | `IProgressGateway`, `IProgressRepository`, `ISyncOutbox`, `ISessionStore` |
| `LoadLevelsUseCase` | Junta los niveles incluidos y los descargados, los ordena y marca el estado de cada uno para el perfil activo (los valida el *mapper* al leerlos, SEC-MOB-06; D-185) | `ILevelSource`, `IProgressRepository`, `IProfileRepository` |
| `ResolveNextLevelUseCase` | Dice qué nivel sigue al actual en orden de selección, o que era el último o ya no está (D-228) | `ILevelSource` (con `LevelCatalog`, que lee los incluidos y los descargados una vez) |
| `RegisterUseCase` / `LoginUseCase` / `LogoutUseCase` | Cuenta y sesión | `IAuthGateway`, `ISessionStore`, `IProfileRepository` |
| `ImportGuestProgressUseCase` | Consolida el progreso de invitado en la cuenta | `IProgressRepository`, `IProfileRepository` |
| `GetLeaderboardUseCase` | Consulta el ranking | `ILeaderboardGateway` |
| `SyncLeaderboardUseCase` | (nombre del enunciado) Envía resultados que cuentan para el ranking; puede unificarse con `SyncProgressUseCase` | `IProgressGateway` |
| `UsePowerUseCase` | Cobra el poder (inventario o miel) y juega su movimiento en una sola unidad de trabajo, para todas las variantes (RN-POD-13) | `IWalletReader` (el saldo, #370), `ISpendLedgerRepository`, `IUnitOfWork`, `ISavedGameRepository`, `IClock` |
| `PurchaseItemUseCase` / `GetWalletUseCase` | Compra en la tienda; saldo, miel ganada e inventario (con `RewardPolicy` y `Wallet`, servicios puros) | `PurchaseItemUseCase`: `IWalletReader` (#370), `IShopCatalog`, `ISpendLedgerRepository`; `GetWalletUseCase`: `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IShopCatalog`, `IEconomyConfig` |
| `SelectThemeUseCase` / `SelectAvatarUseCase` | Eligen un tema o un avatar del inventario (RN-TND-13, 20, 21) | `IThemeRepository`, `IProfileRepository`, `IShopCatalog` e `IWalletReader` (#370) |

**Puertos** (interfaces definidas en `hexa_application`):

| Puerto | Responsabilidad | Implementación (capa 3 sobre driver de capa 4, D-292) |
|---|---|---|
| `IProgressRepository` | Progreso por perfil, `gameId` y figura (D-27) | `LocalProgressRepository` (capa 3) → `DriftProgressStorage` (capa 4) |
| `IProfileRepository` | Perfil activo (invitado o cuenta) | `LocalProfileRepository` (capa 3) → `DriftProfileStorage` (capa 4) |
| `IUnitOfWork` | Leer, consolidar y escribir como una sola transacción (D-158) | `DriftUnitOfWork` (capa 4) |
| `ILevelSource` / `ILevelRepository` | Leer los niveles incluidos y descargados / además, guardar una descarga con su cursor (#369) | `LocalLevelRepository` (capa 3) → `AssetLevelSource` + `DriftDownloadedLevelStorage` (capa 4) |
| `ISyncOutbox` | Resultados pendientes de enviar (una marca en cada fila, D-49) | `LocalSyncOutbox` (capa 3) → `DriftProgressStorage` (capa 4) |
| `ISavedGameRepository` | Partida en curso guardada por perfil, variante y figura (D-37) | `LocalSavedGameRepository` (capa 3) → `SavedGameStore` (capa 4) |
| `IProgressGateway` | Enviar y recibir el progreso del servidor | `HttpProgressGateway` (capa 3) → `DioApiClient` (capa 4) |
| `ILevelGateway` | Descargar niveles | `HttpLevelGateway` (capa 3) → `DioApiClient` (capa 4) |
| `ILeaderboardGateway` | Consultar el ranking | `HttpLeaderboardGateway` (capa 3) → `DioApiClient` (+ `MemoryLeaderboardCache`) |
| `IAuthGateway` | Registro e inicio de sesión | `HttpAuthGateway` (capa 3) → `DioApiClient` (capa 4) |
| `ISessionStore` | Guardar y borrar el JWT | `LocalSessionStore` (capa 3) → `FlutterSecureKeyValueStore` (capa 4) |
| `ISettingsRepository` | Idioma, audio, figura de las celdas (D-25) y símbolos de las fichas (D-295) | `LocalSettingsRepository` (capa 3) → `PrefsKeyValueStore` (capa 4) |
| `IThemeRepository` | Tema elegido por perfil (RN-TND-20); el avatar lo guarda `IProfileRepository` (RN-TND-21) | `LocalThemeRepository` (capa 3) → `PrefsKeyValueStore` (capa 4) |
| `IClock` | Hora actual y tiempo activo | `SystemClock` (capa 4; en pruebas: `FakeClock`) |
| `IConnectivity` | Saber si hay red | `ConnectivityAdapter` (capa 4) |
| `ILogger` | Registro estructurado (lo usan los aspectos, no los casos de uso) | `PlatformLogger` (capa 4) |
| `ISpendLedgerRepository` / `IWalletSnapshotRepository` | Historial de gastos por perfil y último saldo del servidor (RN-ECO-20, 31) | `LocalSpendLedgerRepository` / `LocalWalletSnapshotRepository` (capa 3) → `DriftSpendLedgerStorage` / `DriftWalletSnapshotStorage` (capa 4) |
| `IShopCatalog` / `IEconomyConfig` | Catálogo de la tienda; tabla de recompensas, logros y límite de poderes | `AssetShopCatalog` / `AssetEconomyConfig` (capa 4) |
| `IWalletGateway` | Enviar los gastos y traer el saldo de la cuenta | `HttpWalletGateway` (capa 3) → `DioApiClient` (capa 4) |
| `IWalletReader` | El saldo del perfil para los casos de uso que cobran o validan (#370) | `GetWalletUseCase` (capa 2) |

**La partida activa** también es de la capa 2: `ActiveGameSession` guarda la `GameSession` y no la deja ver a presentación; `GameLifecycleCoordinator` decide cómo se empieza, se reemplaza y se sale, `GameProgressConsolidator` guarda el récord o el nivel ganado, y `GameProjector` proyecta el estado a contratos sin tipos del motor. `GameCubit` solo los coordina (detalle en `ARQ-03-APP-DETALLE.md` §4).

**Aspectos** (decoradores en `hexa_application/aspects/`): envuelven cualquier caso de uso y solo dependen de puertos (`ILogger`, `IClock`, `ISessionStore`). Como envuelven el caso de uso **genérico**, aplican a las 4 variantes sin cambios (§3.5 del enunciado). Elegidos (D-40, D-41): registro, métricas, errores con reintentos y sesión, en ese orden de adentro hacia afuera; detalle en `ARQ-03-APP-DETALLE.md` §5.

### 4.3 Capa 3 — adaptadores

| Componente | Responsabilidad |
|---|---|
| **Cubits** por tipo de pantalla | `GameCubit` (genérico: sirve para las 4 variantes, con una sola acción `usePower`), `LevelSelectCubit`, `HomeCubit`, `SettingsCubit`, `AccountCubit`, `LeaderboardCubit`, `WalletCubit` (contador de tarros), `ShopCubit` (tienda), `ThemeCubit` y `AvatarCubit` (tema y avatar), `LevelExitsCubit` (qué sigue al terminar un nivel), `BootCubit` (arranque), `SyncCubit` y `SignOutCubit`. Escuchan los eventos de dominio y exponen un estado listo para dibujar |
| **Presentadores de partida** | `ProjectedGamePresenter` traduce las proyecciones de la capa 2 a modelos visuales con `GamePresentationAdapter` y el `IVariantPresentationMapper` de cada variante, sin importar el motor ni Flutter |
| **Gateways** | Implementan los puertos remotos sobre dio; traducen errores HTTP a errores de aplicación |
| **Repositorios locales** | `LocalProfileRepository`, `LocalProgressRepository`, `LocalLevelRepository`, `LocalSavedGameRepository`, `LocalSettingsRepository`, `LocalThemeRepository`, `LocalSpendLedgerRepository`, `LocalWalletSnapshotRepository`, `LocalSessionStore` y `LocalSyncOutbox` implementan los puertos con las reglas de traducción, sobre interfaces de almacenamiento (`ProfileStorage`, `ProgressStorage`, `SavedGameStorage`, `DownloadedLevelStorage`, `SpendLedgerStorage`, `WalletSnapshotStorage`, `KeyValueStore`, `SecureKeyValueStore`, `BundledLevelSource`) que implementan los drivers de la capa 4 (D-292) |
| **Mappers** | Dominio ↔ DTO de la API; **serialización del estado de cada variante** (para pausar y guardar); traducción dominio ↔ registros planos en los repositorios locales de capa 3 (D-292) |

### 4.4 Capa 4 — frameworks

| Componente | Responsabilidad |
|---|---|
| **UI** | Pantallas y widgets. El tablero se dibuja combinando dos estrategias: el **layout de la topología** (dónde está cada celda y en qué celda cayó el toque) y el **pintor del contenido** de cada variante (color, pila, número, pieza). La barra de poderes y el diálogo de rescate se arman solos con `availablePowers`; el contador de tarros, la tienda, los temas (otro juego de tokens de la `ThemeExtension`, D-152) y los avatares son comunes a todas las variantes. Íconos en `app/assets/powers/` y `app/assets/modifiers/` |
| **Audio** | Fachada (`AudioFacade`, con `audioplayers`, D-150) que recibe un `SoundId`: no hay audio en los casos de uso. La pantalla toca el sonido de cada evento al animarlo, y el `EventSounds` de cada variante, entregado por su `VariantModule`, dice cuál es (D-166) |
| **Persistencia** | Drift: tablas `profiles`, `level_results`, `records`, `downloaded_levels`, `level_sync_cursors`, `saved_games`, `spend_entries` y `wallet_snapshot` (D-37, D-48, D-49, D-263; columnas en `ARQ-04-APP-DATOS.md`), y los drivers sin reglas de negocio: `DriftProfileStorage`, `DriftProgressStorage`, `DriftUnitOfWork`, `SavedGameStore`, `DriftDownloadedLevelStorage`, `DriftSpendLedgerStorage`, `DriftWalletSnapshotStorage`, `AssetLevelSource`, `AssetEconomyConfig` y `AssetShopCatalog` (D-158, D-292). Cuando la app no guarda (RN-COM-114), los mismos puertos se arman en memoria (`frameworks/persistence/memory/`: `Memory*Repository`, `MemorySessionStore`, `MemorySyncOutbox`, `MemoryUnitOfWork`, `BundledLevelRepository`) |
| **Red** | dio con interceptores: token JWT, tiempo de espera, traducción de errores |
| **Plataforma** | `flutter_secure_storage` (`FlutterSecureKeyValueStore`), `shared_preferences` (`PrefsKeyValueStore`), `connectivity_plus` (`ConnectivityAdapter`), `PlatformLogger`, `SystemClock` y `SystemDelay` (D-292) |
| **Composition root** | `main.dart` + `get_it` (`app/lib/config/`): `DeviceStorage` junta todos los puertos que guardan algo del jugador, sobre el dispositivo o en memoria (D-145); después crea las demás implementaciones, aplica los decoradores y registra variantes y topologías |

## 5. Configuración: variantes y topologías

| Qué | Dónde | Ejemplo |
|---|---|---|
| Qué variantes existen | Registro en `app/lib/config/` | `hexa-lines` → fábrica de Hexa Lines (dominio) + mapper + pintor de contenido (presentación) |
| Qué topologías existen | Registro en `app/lib/config/` | `hex` → topología hexagonal + layout hexagonal |
| Parámetros de cada variante | `assets/config/<gameId>.json` | por topología: forma del tablero y catálogo; además pesos, fórmula de puntaje, ficha objetivo |
| Niveles incluidos | `assets/levels/<gameId>/*.json` | Validados en CI con el validador de niveles |

**Figura elegida por el jugador (D-25):** `GetCellShapeUseCase` dice con qué figura se juega y `ActiveCellShape` (en `app/lib/adapters/presentation/settings/`) la guarda para las pantallas; el *composition root* la despacha con la función genérica de ARQ-A-09 y la partida queda creada con su `TCoord`. Mientras exista una partida en curso o en pausa, la opción está bloqueada en Ajustes y `UpdateSettingsUseCase` rechaza el cambio (RN-TOP-31, D-275). Las figuras que aparecen en Ajustes son las registradas en `app/lib/config/` (RN-TOP-30), y la sección solo aparece si hay más de una (DIS-07).

## 6. Flujos principales

### 6.1 Un movimiento

```mermaid
sequenceDiagram
    autonumber
    participant W as Widget (capa 4)
    participant C as GameCubit (capa 3)
    participant D as Decorador de logging (capa 2)
    participant U as ApplyMoveUseCase (capa 2)
    participant E as GameEngine (capa 1)
    participant A as AudioFacade (capa 4)
    W->>C: gesto traducido a movimiento (con el layout de la topología)
    C->>D: ejecutar(movimiento)
    D->>U: ejecutar(movimiento)
    U->>E: aplicar(movimiento)
    E->>E: validar, aplicar, resolver, evaluar
    E-->>U: nuevo estado + eventos en orden
    U-->>D: resultado
    D->>D: registra entrada, salida y duración
    D-->>C: resultado
    C-->>W: estado para dibujar (proyectado por GameProjector y el presentador, con animaciones por evento)
    W->>A: sonido de cada evento al animarlo (EventSounds, D-166)
```

### 6.2 Fin de partida y progreso

Fin de partida → `SaveProgressUseCase` consolida el resultado en el perfil activo (Drift) y lo marca como pendiente → si hay conexión y sesión, `SyncProgressUseCase` envía los resultados pendientes y guarda lo consolidado (D-49) (ver `ARQ-00-SISTEMA.md` §5.1).

### 6.3 Arranque

`main.dart` → crea la base de datos y los adaptadores → registra variantes y topologías → envuelve los casos de uso con los aspectos → lee el perfil activo → muestra el inicio → en segundo plano, si hay conexión, envía la cola y busca niveles nuevos.

## 7. Errores

| Tipo | Dónde nace | Cómo se maneja |
|---|---|---|
| **Movimiento inválido** | Dominio | No es un error: el motor devuelve "inválido" y el estado no cambia (RN-COM-21) |
| **Nivel inválido** | Dominio (validador) | Se descarta el nivel y se registra |
| **Error de red o de servidor** | Gateway (capa 3) | Se traduce a un error de aplicación (sin conexión, sesión vencida, conflicto, validación); el juego sigue |
| **Error de persistencia** | Repositorio (capa 3) | Se traduce a un error de aplicación; las escrituras son transaccionales (RNF-35) |
| **Error inesperado** | Cualquier capa | Lo captura un aspecto o el cubit; nunca se muestra un stack al jugador |

El dominio **no lanza excepciones de infraestructura** porque no la conoce. Los adaptadores lanzan excepciones tipadas, los casos de uso devuelven un `Either` con el fallo o el resultado, y hacia la pantalla siempre llega un `Either` (D-39, D-160, D-161, `ARQ-03-APP-DETALLE.md` §2).

## 8. Controles automáticos en CI

| Control | Cómo | Requisito |
|---|---|---|
| El dominio no importa Flutter ni paquetes externos | Los `pubspec.yaml` de los paquetes de dominio no los declaran: no compila | RNF-06 |
| El motor no ve las variantes | `hexa_engine` no depende de `hexa_variants`; además, un script falla si el código del motor (fuera de comentarios) contiene un **identificador** de variante (`dart`, `gameId`, `folder` leídos de `tools/variants.json`, además de `hexa_variants`; D-130) | RNF-02 |
| El motor no ve las figuras | `hexa_engine` no depende de `hexa_topologies`; además, el mismo script falla si aparece un identificador de figura: `HexCoord`, `HexTopology`, `SquareCoord`, `TriCoord`, `CubeCoord`, `HexBoard` o `hexa_topologies` | RNF-04 |
| Las partes genéricas de la app no ven las variantes | El mismo script falla si `app/lib/adapters/presentation/game/`, `app/lib/frameworks/ui/board/`, `app/lib/frameworks/ui/game/`, `app/lib/config/registries.dart` o `variant_module.dart` nombran una variante de `tools/variants.json` | RNF-03 |
| Registro único de variantes | `_checkVariantRegistry` comprueba que las carpetas de `packages/hexa_variants/lib/src/`, las de `app/assets/levels/` y los `enum` `gameId` y `levelGameId` de `docs/contracts/schemas/common.schema.json` coinciden con `tools/variants.json` | D-130, SEC-API-06 |
| Las tarjetas de Inicio abren variantes registradas | `registerDependencies` llama a `checkGameCatalog`, que lanza `StateError` al arrancar si una tarjeta no tiene módulo, un módulo no tiene tarjeta, un `gameId` se repite o una tarjeta por niveles no coincide con su `LevelVariantModule` y sus registros; `game_catalog_check_test.dart` lo prueba en el job `flutter` (#373) | RNF-03 |
| Los casos de uso no ven las variantes | `hexa_application` no depende de `hexa_variants` | RNF-07 |
| Ningún caso de uso llama al logger | Script que busca usos de `ILogger` fuera de `aspects/` | RNF-10 |
| Cada rol de la app importa del dominio solo lo que su responsabilidad necesita | La dirección de las dependencias no basta: un *widget* de capa 4 puede importar el dominio sin romperla. `_appRoles` de `tool/check_architecture.dart` da a cada carpeta de `app/lib/` un rol y los paquetes de dominio (`hexa_engine`, `hexa_topologies`, `hexa_variants`) que no puede ver: *widgets* (`frameworks/ui/`): ninguno, muestran modelos de presentación (#363, #364); disposiciones por figura (`frameworks/ui/topologies/`): sin variantes, son geometría (D-92); *drivers* (resto de `frameworks/`), repositorios, *gateways* y presentadores genéricos: sin figuras ni variantes; presentadores y proyecciones de cada variante (`adapters/presentation/<carpeta de tools/variants.json>/`): sin figuras, construyen los movimientos de su variante; *mappers* y *codecs*: todo, traducen; `config/` y `main.dart`: todo, porque el *composition root* ensambla las capas (ARQ-01 §6), y siguen pasando por los demás controles del script. Sigue alias, rutas relativas, URIs `package:hexablock_app` y reexportaciones a cualquier profundidad, y el error dice archivo, línea, rol y paquete. Un archivo en una carpeta sin rol falla. Antes de mirar la app, el script corre la matriz sobre un `app/lib/` de prueba (`_roleFixtures`) con importaciones permitidas y prohibidas, y falla si la juzga mal (#374) | RNF-06, RNF-07, RNF-10 |
| Una acción pasa una vez por los aspectos | `app/test/config/game_wiring_aspects_test.dart` arma una partida con `GameWiring` y la `AspectChain` real: jugar registra y mide `ApplyMove` una sola vez (D-40) y la vista previa mide `CheckMove` sin registrarlo (D-138) (#374) | RNF-10, D-138 |
| Los adaptadores no ven la capa 4 | El mismo script falla si un archivo de `app/lib/adapters/` importa algo de `frameworks/`, `package:drift`, `package:shared_preferences`, `package:flutter_secure_storage` o `package:flutter/` | D-292 |
| El código generado está al día | El job `flutter` corre `build_runner` en `app/` y falla si algún `*.g.dart` cambia o aparece sin subir (#149) | ARQ-04 §6 |
| Niveles incluidos válidos | Validador de niveles sobre `assets/levels/` | RF-83 |
| Paridad de idiomas | Script que compara las claves de los ARB y falla si un ARB repite una clave (#284) | RNF-50 |

> Se buscan **identificadores completos** y no palabras sueltas: buscar `sort`, `tri` o `hex` daría falsos positivos con `List.sort()`, `String` o el propio nombre `hexa_engine`.

## 9. Decisiones de este documento

Las decisiones están en `docs/DECISIONES.md` (D-67). Los IDs propios de este documento se conservan:

| ID | Dónde está ahora |
|---|---|
| ARQ-A-01 | `DECISIONES.md` (cuatro capas) |
| ARQ-A-02 | D-21 |
| ARQ-A-03 | D-21 |
| ARQ-A-04 | D-21 |
| ARQ-A-05 | `DECISIONES.md` (Paso 4) |
| ARQ-A-06 | `DECISIONES.md` (Paso 4) |
| ARQ-A-07 | `DECISIONES.md` (Paso 4) |
| ARQ-A-08 | `DECISIONES.md` (Paso 4) |
| ARQ-A-09 | D-07 |

Las preguntas del Paso 3 que estaban aquí se respondieron en `ARQ-02-MOTOR.md` (D-29 a D-36).
