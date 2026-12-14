# Poderes, miel, tienda y modificadores — plan de implementación

| Campo | Valor |
|---|---|
| Estado | **Aprobado** por el equipo el 10-12-2026 (D-262 a D-271). El quinto juego quedó fuera del alcance de esta entrega (D-272, 14-12) |
| Fecha | 2026-12-10 |
| Para quién | El equipo y los agentes: es el punto de partida de cada Issue de estos módulos |
| Prototipo | [`poderes-y-miel.html`](poderes-y-miel.html) (ábrelo en el navegador): maquetas de cada poder y modificador, la tienda, las capas y el quinto juego |
| Origen | El prototipo «Poderes y miel» (08-12, actualizado el 10-12) y el borrador «Economía, poderes y tienda» de @DanielHaro28 (07/08-12) |

## 1. Qué se agrega

Cuatro módulos y una decisión pendiente. Las **reglas** están en los documentos `02-RN-*` y mandan sobre este plan; aquí solo se explica **cómo** se construyen.

| Módulo | Qué hace | Reglas | Repos |
|---|---|---|---|
| **Economía** | La miel: se gana con el progreso (función pura), se gasta en poderes y en la tienda; el servidor guarda el saldo y el inventario de la cuenta | [`02-RN-ECONOMIA.md`](../../requirements/02-RN-ECONOMIA.md) (compartido) | Ambos |
| **Tienda** | Catálogo incluido en la app (copia idéntica en la API): poderes sueltos, paquetes, temas y avatares | [`02-RN-TIENDA.md`](../../requirements/02-RN-TIENDA.md) (compartido) | Ambos |
| **Poderes** | 3 por variante, hasta 3 usos por partida, rescate antes de perder; no cuentan para el ranking | [`02-RN-PODERES.md`](../../requirements/02-RN-PODERES.md) + §14 de cada `02-RN-HEXA-*.md` | App (y el resultado sin poderes en la API) |
| **Modificadores** | Huecos, avispas, cera, piedra, piezas ancladas…: los declara el nivel (Sort, Fit) o aparecen al subir el puntaje (Lines, Merge) | [`02-RN-MODIFICADORES.md`](../../requirements/02-RN-MODIFICADORES.md) + §15 de cada `02-RN-HEXA-*.md`; RN-HS-13 y RN-HF-14 en `02-RN-NIVELES.md` | Ambos (la validación de niveles) |
| **Quinto juego** | **Fuera de esta entrega** (D-272, 14-12): Enjambre, Polen o Néctar 2.0 reservados para una iteración posterior | [`QUINTO-JUEGO.md`](QUINTO-JUEGO.md) | — |

Decisiones: D-262 a D-271, D-272 (cerrada el 14-12) y D-273 (cerrada en TND-02) en [`DECISIONES.md`](../../DECISIONES.md).

## 2. Reglas que no se rompen (resumen para los agentes)

1. **Las reglas de juego están en los `02-RN-*`.** Si un Issue obliga a decidir algo que no está ahí, se abre una `D-*` en `PENDIENTES.md` con opciones y recomendación (CLAUDE.md, regla 5).
2. **Un poder es un movimiento** (`TMove`) que entra por `playTurn`. Ninguna variante sobrescribe `playTurn` (D-36).
3. **El motor no conoce los poderes por nombre.** `hexa_engine` solo tiene la capacidad genérica `IPowerCapable` y la fase de rescate; los nombres (`sort-hammer`…) viven en `hexa_variants` y en el catálogo.
4. **La economía no entra a la capa 1.** La miel, el historial de gastos y la tienda son capa 2 (casos de uso y puertos) hacia afuera. El motor solo sabe que una partida usó poderes.
5. **El teléfono nunca envía miel ganada** (RN-ECO-31). La miel ganada es una función del progreso que calculan igual la app y la API, con la misma configuración y los mismos ejemplos `E-ECO-*`.
6. **Un poder nunca empeora la partida** (RN-POD-02): cada regla de poder trae su demostración y su ejemplo.
7. **Lo aleatorio sale del generador de la partida** (RN-COM-40); los modificadores de Lines y Merge no gastan el generador antes de su umbral (RN-MOD-03), así que los ejemplos existentes no cambian.
8. **Textos en es y en** (ARB), **íconos** desde `app/assets/` y **valores** (precios, umbrales, recompensas) en configuración, nunca fijos en el código (RN-COM-04).

## 3. Dónde va cada cosa, capa por capa

El criterio es el del borrador de Daniel: lo que actúa **dentro de una partida** va en la capa 1; lo que pasa **entre partidas**, en la capa 2. La arquitectura detallada está en ARQ-02 §7 y §8 (motor), ARQ-03 §3 y §4 (casos de uso y puertos), ARQ-04 §2 (tablas) y ARQ-00 §5.4 (flujo con la API).

### Capa 1 · Dominio (`packages/hexa_engine`, `hexa_variants`)

| Pieza | Dónde | Qué hace |
|---|---|---|
| `IPowerCapable<TState, TMove>` | `hexa_engine` (capacidad opcional, como `IUndoable`, D-33) | `availablePowers(state)` → lista de `PowerSpec`; `powersUsed(state)`; `rescuePowers(state)`. Sin nombres de variantes |
| `PowerSpec` | `hexa_engine` | `id`, `target` (`none`, `cell`, `twoCells`, `trayPiece`), `isRescue`. Datos, no comportamiento |
| Fase **en rescate** | `hexa_engine` (fases, D-34) | Cuando el turno termina en derrota y `rescuePowers` no está vacío, la partida pasa a `rescue` en vez de `defeat`; solo acepta movimientos de poder de rescate (RN-POD-20, 21) |
| Movimientos de poder | `hexa_variants/<variante>` | `SortHammerMove`, `LinesBombMove`, `FitMeltMove`…: la variante los valida y los aplica en sus pasos del turno (D-36). La cascada, guardar, continuar y deshacer funcionan solos |
| Modificadores | `hexa_variants/<variante>` | En el estado (`SortState.wasps`…) y en las reglas de la variante. Los de Lines y Merge, en el paso del turno que dice su regla, con el generador de la partida |
| Solucionador de Fit | `hexa_variants/hexa_fit` | Para el Ojo de abeja (RN-HF-91): busca soluciones completas con las piezas colocadas; las figuras son chicas |

### Capa 2 · Casos de uso (`packages/hexa_application`)

| Pieza | Qué hace |
|---|---|
| `RewardPolicy` | Función pura: progreso consolidado → miel ganada y regalos (RN-ECO-10 a 14). La API tiene la misma, probada con los mismos `E-ECO-*` |
| `Wallet` | Saldo e inventario a partir de la miel ganada y el historial de gastos (RN-ECO-21) |
| `UsePowerUseCase` | Cobra (inventario o miel) y juega el movimiento en un solo `IUnitOfWork`; si el movimiento es inválido no cobra (RN-POD-13). Sirve para todas las variantes |
| `PurchaseItemUseCase` | Compra un artículo del catálogo (RN-TND-10) |
| `GetWalletUseCase` | Saldo, inventario y ganada para la pantalla |
| `SyncProgressUseCase` (se amplía) | Envía también los gastos pendientes y guarda el saldo que devuelve el servidor (RN-ECO-30, 31) |
| `SaveProgressUseCase` (se amplía) | Guarda el resultado sin poderes aparte (RN-COM-116) |
| `ImportGuestProgressUseCase` (se amplía) | Importa también el historial de gastos del invitado (RN-ECO-35) |
| `SelectThemeUseCase`, `SelectAvatarUseCase` | Eligen entre lo del inventario (RN-TND-20, 21) |
| Puertos | `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IShopCatalog`, `IEconomyConfig`, `IWalletGateway` |

### Capa 3 · Adaptadores (`app/lib/adapters/`)

`GameCubit` gana **una** acción `usePower(powerId, target)` para las cinco variantes; `WalletCubit` (contador de tarros) y `ShopCubit` (tienda); los codecs del estado guardan los usos de poderes y los modificadores (RN-POD-16, RN-MOD-04); el gateway HTTP de la cartera y sus mappers, probados con los ejemplos del contrato.

### Capa 4 · Pantalla y datos (`app/lib/frameworks/`, `config/`)

Barra de poderes y diálogo de rescate (se arman solos con `availablePowers`); contador de tarros; pantalla de tienda; temas como otro juego de tokens de la `ThemeExtension` (D-152); avatares; tablas de Drift `spend_entries` y `wallet_snapshot`; `app/assets/shop/catalog.json` y `app/assets/economy/economy.json`; íconos de poderes y modificadores en `app/assets/powers/` y `app/assets/modifiers/` (los del prototipo, en el estilo de Abi).

### API (`hexablock-api`)

Módulo `wallet` (NestJS, mismo estilo que `progress`): `GET /v1/me/wallet` (saldo, ganada, gastada, inventario, historial) y `POST /v1/me/wallet/spends` (lote idempotente por id, cada entrada aceptada o rechazada con su motivo). `RewardPolicy` en el dominio, con la misma configuración que la app. Tabla `SpendEntry` en Prisma; copia del catálogo y de la configuración de economía en `prisma/seed/`. El progreso gana el resultado sin poderes y el ranking lo usa (RN-COM-100, 116). Todo cambio del contrato, con `/paired-change`.

## 4. Orden y bloqueos

Hay **dos bloqueos fuertes**: el motor de poderes (POD-01) y la miel en la app (ECO-01). Para que nadie espere días, cada uno se entrega en dos partes: **primero las interfaces** (un PR chico, el primer día) y después la lógica. Con las interfaces fusionadas, los demás ya pueden programar contra ellas. Los **modificadores no dependen de nada**: se pueden empezar ya.

```
POD-01 motor ─── PR 1: interfaces (día 1) ──┬─ HS-06 · HL-07 · HM-06 · HF-07 (poderes de cada juego)
                                            ├─ POD-02 usar un poder (también necesita ECO-01 PR 1) ── POD-03 barra y rescate
                                            └─ ECO-05 resultado sin poderes (también necesita ECO-04)
ECO-01 miel ──── PR 1: tipos y puertos (día 1) ─┬─ POD-02
                                                ├─ TND-01 tienda ── TND-02 temas y avatares (D-273)
                                                └─ ECO-02 sincronizar (también necesita ECO-03)
Sin bloqueos: ECO-03 · ECO-04 · T-29 (API) · HS-07 · HL-08 · HM-07 · HF-08 (modificadores)
```

| Issue | Puede empezar | Espera a |
|---|---|---|
| POD-01, ECO-01 | **Ya** (primero su PR de interfaces) | — |
| ECO-03, ECO-04, T-29 (API) | **Ya** | — |
| HS-07, HL-08, HM-07, HF-08 (modificadores) | **Ya** | HS-07 y HF-08: T-29, solo antes de fusionar sus niveles nuevos |
| HS-06, HL-07, HM-06, HF-07 (poderes de cada juego) | Con el PR 1 de POD-01 | Para verlos en pantalla, POD-03 |
| POD-02 | Con el PR 1 de POD-01 y el de ECO-01 | — |
| POD-03 | La parte visual (íconos del prototipo, widgets con datos de prueba) **ya** | POD-02, para conectarla |
| TND-01 | La pantalla **ya**; la compra, con el PR 1 de ECO-01 | — |
| TND-02 | — | TND-01 (D-273 cerrada) |
| ECO-02 | — | ECO-01 y ECO-03 (el contrato de la cartera) |
| ECO-05 | Con el PR 1 de POD-01 | ECO-04, para sincronizar el resultado sin poderes |

**Primer día:** Daniel empieza por POD-01 (interfaces), David por ECO-01 (tipos y puertos) y Diana por HF-08 y la parte visual de POD-03 y TND-01. Los bloqueos también están marcados en GitHub («Blocked by» en cada Issue).

Dos piezas compartidas tienen dueño fijo para no pisarse:
- **El catálogo de la tienda** (`catalog.json`, el puerto `IShopCatalog` y su lector) es de ECO-01, porque POD-02 necesita el precio de cada poder. TND-01 agrega las validaciones y la pantalla.
- **La base local:** la versión 3 de Drift es de ECO-01 (tablas de la miel) y la 4, de ECO-05 (resultado sin poderes) (ARQ-04 §6).

## 5. Issues y reparto

Un Issue por PR; los de más de unas 8 h van en PR apilados (D-137). Cada Issue cita sus reglas y sus ejemplos `E-*`, y quita sus ejemplos de `tool/examples_pending.txt` al agregar las pruebas (D-271). Cada poder incluye su ícono, sus textos, su sonido y su animación (RN-POD-42).

| Historia | Título | Capas | Horas | Responsable |
|---|---|---|---|---|
| POD-01 | Capacidad de poderes y estado de rescate en el motor | 1 | 6 | @DanielHaro28 |
| POD-02 | Usar un poder: `UsePowerUseCase` y `GameCubit.usePower` | 2 · 3 | 5 | @DanielHaro28 |
| POD-03 | Barra de poderes, contador de tarros y diálogo de rescate | 4 | 6 | @dicpc |
| ECO-01 | Historial de gastos, saldo e inventario en la app (`RewardPolicy`, Drift) | 2 · 3 · 4 | 7 | @DavidCR20 |
| ECO-02 | Sincronizar el saldo con la API e importar el del invitado | 2 · 3 | 5 | @DavidCR20 |
| ECO-03 | Cartera en la API: endpoints, `RewardPolicy` y contrato (api) | API | 8 | @DavidCR20 |
| ECO-04 | Resultado sin poderes en el progreso y el ranking (api) | API | 4 | @DavidCR20 |
| T-29 | Validar los modificadores de los niveles en la API (RF-82, RN-HS-13, RN-HF-14) (api) | API | 2 | @DavidCR20 |
| ECO-05 | Resultado sin poderes en el progreso de la app | 2 · 3 | 3 | @DanielHaro28 |
| TND-01 | Tienda: catálogo, compra y pantalla | 2 · 3 · 4 | 8 | @dicpc |
| TND-02 | Temas y avatares comprables | 4 | 5 | @dicpc |
| HS-06 | Poderes de Hexa Sort | 1 · 4 | 4 | @DanielHaro28 |
| HS-07 | Modificadores de Hexa Sort y niveles 11 a 15 | 1 · niveles | 6 | @DanielHaro28 |
| HL-07 | Poderes de Hexa Lines | 1 · 4 | 3 | @DanielHaro28 |
| HL-08 | Modificadores de Hexa Lines | 1 · 4 | 4 | @DanielHaro28 |
| HM-06 | Poderes de Hexa Merge | 1 · 4 | 3 | @DavidCR20 |
| HM-07 | Modificadores de Hexa Merge | 1 · 4 | 4 | @DavidCR20 |
| HF-07 | Poderes de Hexa Fit (con el solucionador del Ojo de abeja) | 1 · 4 | 6 | @dicpc |
| HF-08 | Modificadores de Hexa Fit y niveles 16 a 18 | 1 · niveles | 5 | @dicpc |

**Horas por persona:** @DanielHaro28 31 h (motor, Sort, Lines y el progreso de la app, su área), @DavidCR20 33 h (API, sincronización y Merge, su área) y @dicpc 30 h (interfaz, tienda y Fit, su área). Son unas 94 h en 4 días: hay que empezar por lo que bloquea (§4) y, si el tiempo no alcanza, los modificadores son lo primero que se corta (cada uno es independiente).

## 6. Cómo agregar algo nuevo

La guía paso a paso (un poder, un modificador, un artículo de la tienda o una variante) está en [`EXTENSIBILITY.md`](../../EXTENSIBILITY.md) §5 a §7. Para un agente: `/new-variant` para una variante y `.claude/rules/powers-economy.md` para todo lo de este plan.

## 7. Riesgos

| Riesgo | Cómo se controla |
|---|---|
| No alcanzan los 4 días | Orden de §4; los modificadores se cortan primero; ningún Issue depende de un modificador |
| La app y la API calculan distinta miel | Una sola configuración compartida y los mismos `E-ECO-*` en las pruebas de los dos repos |
| Un poder deja la partida sin salida | RN-POD-02 y un ejemplo por poder; `levelcheck.py` juega los niveles con modificadores |
| El Ojo de abeja es lento en figuras grandes | Las figuras de Fit son chicas; `levelcheck.py` mide el tiempo del solucionador en cada nivel |
| Los ejemplos pendientes no se vacían a tiempo | `check_examples_covered.dart` falla si un ejemplo ya probado sigue pendiente; la lista se revisa cada día |
