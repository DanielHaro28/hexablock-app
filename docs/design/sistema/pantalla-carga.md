# Pantalla S01 · Carga y error de lectura

La primera pantalla: carga normal en máx. 1,5 s y, si la lectura de datos falla, un error tranquilo con las acciones en la zona del pulgar.

## Carga

- Scaffold + SafeArea, Column centrada, padding h 24, arriba 152, fondo `bg` (splash nativo con `bg`: sin destello blanco).
- Mancha hexagonal 280×310 (R 150, esquinas 20% de R) en `blob`; Abi tomando su té 200×200 centrada, animada (ver «Sorbo de Abi»). Componente `Splash`.
- Nombre «Honeycomb Buzzle» (D-293) en `display`, margen arriba 24, `Semantics(header: true)`. Lema «Rompecabezas para una tarde tranquila» en `body`, `ink-soft`, ancho máx. 320.
- HoneyProgressBar 200×8, margen abajo 12; estado «Abriendo tu panal… 68 %» en `note-strong`, `ink-soft`, liveRegion. Versión en `note`, margen 40 / 32.
- Sin botones: no hay nada que tocar en 1,5 s. Tiempo mínimo visible 800 ms.

## Error de lectura

- Arriba 88; mancha 210×230 (R 110) con Abi y su taza 170×170, quieta: sin vapor ni destellos. Es la misma pose de la carga, así que Abi no cambia de dibujo al pasar al error.
- Título «No pudimos leer tu progreso» en `title`, liveRegion, ancho 342. Mensaje en `body` `ink`, ancho 326.
- Aviso StatChip borde `success` + icono check: «No tocamos tu progreso» (D-288).
- Acciones en el tercio inferior: PillButton primario «Reintentar» (icono retry) y secundario «Jugar sin guardar», 342 de ancho, alto mín. 56, texto hasta 2 líneas, separación 16. Nota «No se guardará nada hasta que vuelvas a abrir la app.» en `note`, `ink-soft`.

## Animación

| Elemento | Tiempo | Curva |
| --- | --- | --- |
| Mancha | 0–240 ms · escala 0,92 → 1 + fundido | easeOutCubic |
| Abi | 80–280 ms · sube 12 dp | easeOutBack |
| Nombre y lema | 160–360 ms · fundido + sube 8 | easeOut |
| Barra | 240–1300 ms · cada avance en 180 ms | easeOut |
| Sorbo de Abi | desde 300 ms, bucle de 1 200 ms mientras carga (ver abajo) | easeInOut |
| Salida | 1300–1500 ms · fundido a Inicio 200 ms | easeInOut |
| Pasar a error | 220 ms · fundido cruzado; la taza se detiene: sin vapor, destellos ni bucle | easeInOut |
| Botones de error | 220 ms · suben 16 dp, 40 ms entre uno y otro | easeOutCubic |
| Reintentar | 180 ms · vuelve a la carga con la barra en 0 | easeOut |
| Reducir movimiento | 180 ms · solo fundidos; Abi quieta con el vapor visible | linear |

## Sorbo de Abi

Seis cuadros de 200 ms (1 200 ms en total), en bucle mientras dura la carga. Solo se mueven partes del dibujo de Abi con su taza, con sus colores y su trazo de 4 px; sin halos ni degradados.

| Cuadro | Tiempo del bucle | Qué pasa |
| --- | --- | --- |
| 1 · Reposo | 0–200 ms | Ojos cerrados; el vapor sube y se desvanece (dos hilos, 200 ms de diferencia) |
| 2 · Antenas | 200–400 ms | Antenas ±8° con dos rayitas `rose` a cada lado; el cuerpo sube 4 dp |
| 3 · Contenta | 400–600 ms | Ojos felices (arcos hacia arriba); el destello crece |
| 4 · Alas | 600–800 ms | Las alas se abren 22° y vuelven; el destello llega a 1,2× |
| 5 · Sorbo | 800–1 000 ms | La taza se inclina −10° y sube 3 dp; las alas aletean |
| 6 · Reposo | 1 000–1 200 ms | Todo vuelve al cuadro 1 |

En una carga de 1,5 s se ve un bucle completo; si dura más, se repite. El pétalo se mece todo el tiempo (hasta 18°).

## Decidido por el equipo

- El error se muestra si la lectura falla o tarda más de 4 s. Lo que llegue después se descarta (D-288).
- El aviso del error dice «No tocamos tu progreso» (en inglés, «We didn’t touch your progress», D-288).
- El error ofrece «Reintentar» y «Jugar sin guardar» (D-145, RN-COM-114).
- Abi se anima separando el dibujo en capas, en `app/assets/mascot/sip/` (D-289).
