# 02 — Reglas de negocio comunes

| Campo | Valor |
|---|---|
| Estado | Borrador para revisión del equipo |
| Fecha | 2026-11-11 |
| Repositorio | `hexablock-app` (`docs/requirements/02-RN-COMUNES.md`) |
| Relacionados | `01-GLOSARIO.md`, `02-RN-TOPOLOGIAS.md`, `02-RN-HEXA-*.md`, `02-RN-NIVELES.md`, `02-RN-CUENTA-PROGRESO-RANKING.md`, `02-RN-ECONOMIA.md`, `02-RN-TIENDA.md`, `02-RN-PODERES.md`, `02-RN-MODIFICADORES.md` |

---

## 0. Cómo leer estos documentos

### 0.1 Formato de cada regla

Cada regla tiene un **ID estable** (`RN-COM-21`, `RN-HS-42`…) que se cita desde los requisitos, las historias de usuario, las pruebas y los commits. **Un ID nunca se reutiliza**: si una regla se elimina, su ID queda marcado como "retirada".

| Estado | Significado |
|---|---|
| ✅ **Acordada** | Viene del enunciado o la confirmó el profesor. No se cambia sin una nueva fuente |
| 🟡 **Propuesta** | Redactada como recomendación. El equipo la acepta, la ajusta o la cambia en la revisión |
| ⚠️ **Decidir** | Hay varias opciones razonables y hace falta una decisión explícita (aparece en `PENDIENTES.md`) |

### 0.2 Independencia de la topología

El profesor avisó que la forma de las celdas puede cambiar: **triángulos, cuadrados o cubos en 3D** (11-11-2026). Por eso las reglas de este documento y de las variantes usan solo los **conceptos de topología** de `02-RN-TOPOLOGIAS.md` (vecinas, ejes, líneas, direcciones, rayos, giros básicos, órdenes canónicos), sin suponer números propios del hexágono ni que el tablero es plano. Todo lo propio de cada forma de celda está en los anexos de ese documento.

### 0.3 Mapa de documentos de reglas

| Documento | Contenido | Repositorio |
|---|---|---|
| `02-RN-COMUNES.md` | Formato, notación, ciclo de turno, estados, aleatoriedad, puntuación, deshacer, idioma | App |
| `02-RN-TOPOLOGIAS.md` | Conceptos de topología, alcance, tableros por defecto, anexos de cada forma de celda | App |
| `02-RN-HEXA-LINES.md` · `-FIT` · `-SORT` · `-MERGE` | Reglas de cada variante | App |
| `02-RN-NIVELES.md` | Esquema y validaciones de niveles | **Compartido** |
| `02-RN-CUENTA-PROGRESO-RANKING.md` | Perfiles, sincronización, consolidación, ranking | **Compartido** |
| `02-RN-ECONOMIA.md` | Miel: cómo se gana y se gasta, historial de gastos, saldo, sincronización | **Compartido** |
| `02-RN-TIENDA.md` | Catálogo, compra y uso de lo comprado | **Compartido** |
| `02-RN-PODERES.md` | Reglas comunes de los poderes: límite, pago, rescate, ranking (cada poder está en el §14 de su variante) | App |
| `02-RN-MODIFICADORES.md` | Reglas comunes de los modificadores de mapa (cada uno está en el §15 de su variante) | App |

### 0.4 Notación de los ejemplos

Los ejemplos de las variantes usan la topología hexagonal (`02-RN-TOPOLOGIAS.md`, Anexo A), con celdas de **vértice hacia arriba** (*pointy-top*). Cada fila es un valor de `r` (de arriba hacia abajo) y, dentro de la fila, `q` crece hacia la derecha. `.` = celda vacía.

Tablero de radio 2 con las direcciones vistas desde la celda central `0 = (0, 0)`:

```
  . . .      r=-2
 . n N .     r=-1        n = NO (0,-1)    N = NE (+1,-1)
. W 0 E .    r=+0        W = O  (-1, 0)   E = E  (+1, 0)
 . S s .     r=+1        S = SO (-1,+1)   s = SE (0,+1)
  . . .      r=+2
```

Las celdas se escriben como `(q, r)`. Las pilas de Hexa Sort se escriben **de abajo hacia arriba** (`GRR`: abajo G, arriba R).

**Cada ejemplo de estos documentos se convierte en al menos una prueba automatizada.** Los ejemplos se verificaron con un simulador de referencia antes de publicarse.

---

## 1. Variantes y configuración general

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-01 | La suite tiene exactamente 4 variantes, identificadas por su `gameId`: `hexa-lines`, `hexa-fit`, `hexa-sort`, `hexa-merge`. El `gameId` es la dimensión obligatoria de todo el progreso, el ranking y los niveles | Enunciado §5.2 | ✅ |
| RN-COM-02 | Hexa Lines y Hexa Merge son **sin fin**: no tienen niveles y su progreso es el puntaje máximo. Hexa Fit y Hexa Sort son **por niveles** | Enunciado §1.5, §5.1 | ✅ |
| RN-COM-03 | Hexa Fit tiene **al menos 15 niveles** y Hexa Sort **al menos 10**, diseñados a mano, con dificultad creciente y cargados desde archivos de configuración (no desde el código) | Enunciado §5.1 | ✅ |
| RN-COM-04 | Los parámetros de cada variante que podrían cambiar (tamaño del tablero, ficha objetivo, catálogo de piezas, pesos, fórmulas de puntaje) se leen de **configuración**, no se escriben fijos en las reglas | Enunciado §3.1 (cambios "confinados a nuevas clases o a configuración") | ✅ |

## 2. Topología

Movida a **`02-RN-TOPOLOGIAS.md`** (reglas RN-COM-10 a 19, alcance, tableros por defecto y anexos de hexágonos, triángulos, cuadrados y cubos).

## 3. Ciclo de un turno

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-20 | Todo movimiento sigue el mismo ciclo: **validar → aplicar → resolver → evaluar fin de partida → notificar**. Ninguna variante se salta pasos; si una variante no tiene resolución, ese paso no hace nada | Enunciado §3.1, §3.3 (Template Method) | ✅ |
| RN-COM-21 | Un **movimiento inválido** no cambia el estado de la partida, no suma puntos, no cuenta como movimiento y no genera piezas ni fichas nuevas | Enunciado §1.4 + consistencia | 🟡 |
| RN-COM-22 | La **resolución** se repite hasta que el tablero queda **estable** (ningún efecto automático más es posible). Cada variante demuestra que su resolución siempre termina | Enunciado §1.3 ("hasta que no haya más movimientos posibles") | ✅ |
| RN-COM-23 | El fin de partida se evalúa **después** de terminar la resolución, nunca a mitad de ella. Si en el mismo turno se cumplen la condición de victoria y la de derrota, **gana la victoria** | Diseño | 🟡 |
| RN-COM-24 | Mientras la partida está **resolviendo, en pausa o terminada**, no acepta movimientos | Enunciado §3.3 (State) | ✅ |
| RN-COM-25 | Cada paso visible de la resolución (una línea eliminada, una transferencia, una fusión) se notifica **en orden**, para que la interfaz, el sonido y la analítica puedan reaccionar y animar | Enunciado §3.3 (Observer) | ✅ |

## 4. Estados de la partida

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-30 | Una partida está siempre en uno de estos estados: **en juego**, **resolviendo**, **en pausa**, **victoria** o **derrota/fin** | Enunciado §3.3 | ✅ |
| RN-COM-31 | Transiciones permitidas: en juego → resolviendo → (en juego \| victoria \| derrota); en juego ↔ en pausa. Desde victoria o derrota solo se puede **reintentar**, ir al **siguiente nivel**, empezar una **nueva partida** o **salir**. Excepción: Hexa Merge permite **seguir jugando** tras la victoria (RN-HM-40) | Enunciado §5.1, P-06 | ✅ |
| RN-COM-32 | Si la app pasa a **segundo plano**, la partida en juego pasa a **en pausa** automáticamente | HU NAV-04, D-37 | ✅ |
| RN-COM-33 | **Partida guardada:** la partida en curso se guarda en el dispositivo **después de cada turno válido** y al pasar la app a segundo plano. Se guarda el estado completo (RN-COM-42 incluido el generador), el historial de deshacer y el tiempo activo. Hay **una** partida guardada por perfil, variante y figura. **No se guarda** el turno que termina la partida (D-110), y el de una victoria que permite **seguir jugando** se guarda cuando el jugador elige seguir (D-112) | D-37, D-110, D-112 | ✅ |
| RN-COM-34 | Si la app se cierra o el sistema la termina con una partida guardada, al volver a abrir esa variante se ofrece **Continuar**: la partida vuelve **en pausa** desde el último movimiento. El tiempo con la app cerrada o en segundo plano **no** cuenta como tiempo activo. Si la app se cerró en la pantalla de una victoria que permite seguir jugando, sin que el jugador eligiera, la partida vuelve desde el turno anterior a la victoria: repetir la jugada da la misma victoria (RN-COM-41, D-112) | D-37, D-111, D-112 | ✅ |
| RN-COM-35 | La partida guardada se **borra** cuando la partida termina (victoria sin seguir jugando, derrota o salir) o cuando el jugador empieza una nueva de la misma variante y figura. El borrado sigue a cualquier guardado pendiente, así que una partida terminada nunca reaparece (D-110) | D-37, D-110 | ✅ |
| RN-COM-114 | **Jugar sin guardar.** Si al abrir la app no se pueden leer los datos del dispositivo, el jugador puede **reintentar** o **jugar sin guardar**. En esa sesión la app **no escribe nada** en el dispositivo (progreso, récords, partida guardada, perfil, ajustes ni resultados pendientes de sincronizar) y **no sincroniza**; lo que juegue vive solo en memoria. Al volver a abrir la app, intenta leer de nuevo. Así no pisa lo que no pudo leer | D-145 | 🟡 |
| RN-COM-115 | **Partida guardada de un nivel actualizado.** Si el servidor actualiza un nivel (sube su `version`, RN-COM-72, 77) mientras hay una partida guardada de ese nivel, la partida **continúa con la versión con la que empezó**: el estado guardado lleva la figura, las piezas y los umbrales que usa (RN-COM-33). La versión nueva rige desde la siguiente partida de ese nivel | D-165 | 🟡 |

## 5. Aleatoriedad y determinismo

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-40 | Todo lo aleatorio (piezas de Hexa Lines, pilas de Hexa Sort, fichas nuevas de Hexa Merge) sale de un **generador aleatorio inyectable con semilla**. Ninguna regla usa el reloj ni un generador global | Enunciado §1.4, §3.1 | ✅ |
| RN-COM-41 | **Determinismo:** con la misma configuración, la misma semilla y la misma secuencia de movimientos, el estado final es idéntico en cualquier ejecución y en cualquier dispositivo | Enunciado §1.4 | ✅ |
| RN-COM-42 | El **estado del generador** es parte del estado de la partida: se guarda al pausar o salir y se restaura al deshacer (para que deshacer no permita "volver a tirar los dados") | Diseño | 🟡 |
| RN-COM-43 | Algoritmo: **xorshift32** implementado en el dominio, con estado de 32 bits. Motivo: es determinista entre plataformas y versiones del SDK, y su estado es un solo entero fácil de guardar. Si la semilla es 0, se usa una constante fija distinta de 0 | Equipo | ✅ D-14 (11-11) |
| RN-COM-44 | Para elegir al azar entre `n` opciones se usa `siguiente() mod n`. Para una probabilidad del `p %` se usa `siguiente() mod 100 < p` | Diseño | 🟡 |
| RN-COM-45 | Si no se indica semilla, la partida usa una semilla nueva al azar y la **registra** en el estado, para poder reproducir la partida | Diseño | 🟡 |

**Fuente del algoritmo (RN-COM-43):** G. Marsaglia, "Xorshift RNGs", *Journal of Statistical Software* 8(14), 1–6, 2003, [doi:10.18637/jss.v008.i14](https://doi.org/10.18637/jss.v008.i14). Desplazamientos (13, 17, 5), con periodo 2³² − 1 sobre todos los estados menos el 0. El ejemplo de 32 bits del artículo tiene una errata en el segundo paso (`y=(y>>17)`); la forma general del mismo artículo, que es la que usamos, es `y^=y>>b`.

**Ejemplo E-COM-1 (xorshift32).** Con semilla `12345`, los primeros 4 valores son `3336926330`, `1697253807`, `2816511904`, `1955480042`. Esta secuencia es una prueba del generador.

## 6. Puntuación y tiempo

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-50 | El puntaje es un **entero ≥ 0**. Dentro de una partida solo **sube**, salvo al deshacer, que restaura el puntaje anterior | Diseño | 🟡 |
| RN-COM-51 | Cada variante define su **política de puntuación** y la documenta en su archivo de reglas. Las fórmulas usan solo enteros; si hay multiplicadores fraccionarios, se redondea **hacia abajo una sola vez**, al final del cálculo del turno | Enunciado §5.1 | ✅ (fórmulas: 🟡) |
| RN-COM-52 | El **tiempo** de una partida es **tiempo activo**: no cuenta las pausas ni el tiempo en segundo plano. Se mide en milisegundos y se muestra como `mm:ss`. Deshacer no lo retrocede: el tiempo no es parte del estado que se restaura (RN-COM-61, D-106) | HU NAV-04, HF-06 | 🟡 |

## 7. Deshacer y rehacer

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-60 | Disponibilidad: **Hexa Lines no**, **Hexa Fit ilimitado + rehacer**, **Hexa Sort no**, **Hexa Merge 1 movimiento** | Enunciado §1.5, §5.1 | ✅ |
| RN-COM-61 | Deshacer restaura **todo** el estado anterior al movimiento: tablero, bandeja, puntaje, contadores y estado del generador aleatorio. La única excepción son los contadores que la regla de una variante prohíbe cambiar al deshacer, como los movimientos de Hexa Fit (RN-HF-61): esos se conservan (D-109). El tablero y el generador vuelven siempre | Diseño | 🟡 |
| RN-COM-62 | Hacer un movimiento nuevo después de deshacer **descarta** lo que se podía rehacer | HU HF-05 | ✅ |
| RN-COM-63 | No se puede deshacer una vez que la partida terminó en derrota, ni en rescate, ni para revertir un turno que empezó en rescate (RN-POD-24, D-281). Tras la victoria de Hexa Fit tampoco (el nivel ya quedó registrado). En Hexa Merge, después de la victoria se sigue pudiendo deshacer mientras se sigue jugando | Diseño, D-281 | ✅ D-281 (14-12) |

## 8. Niveles → `02-RN-NIVELES.md` (compartido)

Reglas RN-COM-70 a 76 y formato de los niveles de Hexa Fit y Hexa Sort.

## 9. Progreso, perfiles y sincronización → `02-RN-CUENTA-PROGRESO-RANKING.md` (compartido)

Reglas RN-COM-80 a 90 y ejemplo E-COM-2.

## 10. Ranking → `02-RN-CUENTA-PROGRESO-RANKING.md` (compartido)

Reglas RN-COM-100 a 108.

## 11. Idioma, audio y ajustes

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-COM-110 | Idiomas: **español e inglés**. En el primer arranque se usa el idioma del sistema si es uno de los dos; si no, inglés. El jugador puede cambiarlo en ajustes sin reiniciar | Enunciado §5.1, HU NAV-03 | ✅ |
| RN-COM-111 | Música y efectos se pueden silenciar **por separado**; la elección se conserva entre sesiones | Enunciado §5.1, HU NAV-02 | ✅ |
| RN-COM-112 | Los nombres de los niveles y los textos de reglas existen en **ambos idiomas** | Enunciado §5.1 | ✅ |
| RN-COM-113 | En Ajustes también se elige la **figura de las celdas**, que no puede cambiar durante una partida → `02-RN-TOPOLOGIAS.md`, RN-TOP-30 a 34 | Equipo | ✅ D-25 (11-11) |
| RN-COM-117 | Cada color de ficha lleva un **símbolo**. Los símbolos **se ven por defecto**; el jugador puede ocultarlos en Ajustes › Accesibilidad, y la elección se conserva entre sesiones. Vale para todas las variantes con fichas de color | RNF-51, HU NAV-09 | ✅ D-295 (13-12) |
