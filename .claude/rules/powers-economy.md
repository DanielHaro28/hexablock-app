---
paths:
  - "docs/plan/poderes-y-miel/**"
  - "docs/requirements/02-RN-ECONOMIA.md"
  - "docs/requirements/02-RN-TIENDA.md"
  - "docs/requirements/02-RN-PODERES.md"
  - "docs/requirements/02-RN-MODIFICADORES.md"
  - "app/assets/shop/**"
  - "app/assets/economy/**"
  - "app/assets/powers/**"
  - "app/assets/modifiers/**"
  - "**/*power*"
  - "**/*rescue*"
  - "**/*wallet*"
  - "**/*spend*"
  - "**/*reward*"
  - "**/*shop*"
  - "**/*economy*"
  - "**/*modifier*"
---

# Poderes, miel, tienda y modificadores

Plan: `docs/plan/poderes-y-miel/README.md` (D-262 a D-271). Reglas: `02-RN-ECONOMIA.md` y `02-RN-TIENDA.md` (compartidos), `02-RN-PODERES.md`, `02-RN-MODIFICADORES.md`, el §14 (poderes) y el §15 (modificadores) de cada `02-RN-HEXA-*.md`, RN-HS-13 y RN-HF-14 en `02-RN-NIVELES.md` y RN-COM-116 en `02-RN-CUENTA-PROGRESO-RANKING.md`.

## Reglas que no se rompen

1. **Las reglas de juego están en los `02-RN-*`.** Si falta una, se abre una `D-*` en `PENDIENTES.md` con opciones y recomendación; no se inventa.
2. **Un poder es un movimiento** (`TMove`) que entra por `playTurn`. Ninguna variante sobrescribe `playTurn` (D-36).
3. **El motor no conoce los poderes por nombre.** `hexa_engine` solo tiene la capacidad genérica `IPowerCapable`, `PowerSpec` y la fase de rescate; los nombres (`sort-hammer`…) viven en `hexa_variants` y en el catálogo.
4. **La economía no entra a la capa 1.** Miel, historial de gastos y tienda son capa 2 hacia afuera; el motor solo sabe que una partida usó poderes.
5. **El teléfono nunca envía miel ganada** (RN-ECO-31). `RewardPolicy` es una función pura del progreso, igual en la app y en la API, con la misma configuración y los mismos `E-ECO-*`.
6. **Un poder nunca empeora la partida** (RN-POD-02): cada poder trae su demostración en la regla y su ejemplo como prueba.
7. **Lo aleatorio sale del generador de la partida** (RN-COM-40). Los modificadores de Lines y Merge no consumen el generador antes de su umbral (RN-MOD-03): los `E-*` existentes no cambian.
8. **Textos en es y en** (ARB), **íconos** en `app/assets/` y **valores** (precios, umbrales, recompensas, límite de usos) en configuración, nunca fijos en el código (RN-COM-04).

## Dónde va cada cosa

- **Capa 1** (`hexa_engine`): `IPowerCapable<TState, TMove>`, `PowerSpec` y la fase `rescue` (RN-POD-20, 21). (`hexa_variants/<variante>`): los movimientos de poder, los modificadores en el estado y en las reglas, y el solucionador de Fit para el Ojo de abeja.
- **Capa 2** (`hexa_application`): `RewardPolicy`, `Wallet`, `UsePowerUseCase` (cobro y movimiento en un solo `IUnitOfWork`, RN-POD-13), `PurchaseItemUseCase`, `GetWalletUseCase` (implementa `IWalletReader`, la lectura por perfil que usan `ApplyMoveUseCase`, `UsePowerUseCase`, `PurchaseItemUseCase` y los de tema y avatar, #370), `SelectThemeUseCase`, `SelectAvatarUseCase`; se amplían `SyncProgressUseCase`, `SaveProgressUseCase` (resultado sin poderes) e `ImportGuestProgressUseCase`. Puertos: `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IShopCatalog`, `IEconomyConfig`, `IWalletGateway`.
- **Capa 3** (`app/lib/adapters/`): una sola acción `GameCubit.usePower(powerId, target)`, `WalletCubit`, `ShopCubit`, los códecs que guardan usos y modificadores, y el gateway de la cartera probado con el contrato.
- **Capa 4** (`app/lib/frameworks/`, `config/`): barra de poderes y diálogo de rescate armados con `availablePowers`, contador de tarros, tienda, temas como tokens de la `ThemeExtension` (D-152), tablas Drift `spend_entries` y `wallet_snapshot`, `app/assets/shop/catalog.json` y `app/assets/economy/economy.json`.
- **API** (`hexablock-api`): módulo `wallet` (`GET /v1/me/wallet`, `POST /v1/me/wallet/spends`), su `RewardPolicy`, la tabla `SpendEntry` y el resultado sin poderes para el ranking. Un cambio del contrato o de un documento compartido va con `/paired-change`; la copia del catálogo y de la configuración de economía en `prisma/seed/` es idéntica a la de la app (RN-TND-02).

## Ejemplos

Cada `E-*` nuevo está en `tool/examples_pending.txt`. El Issue que agrega su prueba (con el ID en el `group`) lo quita de la lista en el mismo PR (D-271).
