# El quinto juego: tres opciones (D-272, fuera de esta entrega)

| Campo | Valor |
|---|---|
| Estado | **Fuera del alcance de esta entrega (D-272, 14-12).** Se reservan las tres opciones para una iteración posterior |
| Fecha | 2026-12-10 (cerrada 2026-12-14) |
| Decisión | D-272 en `docs/DECISIONES.md` |
| Prototipo | [`poderes-y-miel.html`](poderes-y-miel.html), sección «Juegos nuevos»: un dibujo de antes y después de cada uno |

Entra **uno solo**, y no antes del 14-12 (D-271). Cualquiera de los tres usa el mismo motor y entra como cualquier variante: clases nuevas y registro (`EXTENSIBILITY.md` §2, `/new-variant`). En la API: una línea en `GameId`, una estrategia por módulo, como las demás variantes y el contrato con `/paired-change`. Cambia RN-COM-01, que hoy dice que son 4 variantes.

Estas no son reglas todavía: cuando el equipo elija, las reglas se escriben en un `02-RN-HEXA-<NOMBRE>.md` con sus IDs y ejemplos verificados con el simulador, como las demás variantes.

## 1. Hexa Enjambre — reacción en cadena (recomendado)

**Cómo se juega.** Cada celda guarda abejas. Tocas una celda y le sumas una abeja. Cuando una celda tiene **tantas abejas como vecinas**, el enjambre se reparte: una abeja vuela a cada vecina, y si alguna se llena, también se reparte. Un toque bien pensado despierta todo el panal.

**Lo nuevo.** La forma de la celda cambia el juego: un triángulo se reparte con 3 abejas, un cuadrado con 4, un hexágono o un cubo con 6. Las celdas del borde y las vecinas de un hueco aguantan menos. El mismo nivel se juega distinto en cada figura, y el motor no necesita saber cuál es: **solo cuenta vecinas**. Para la defensa, es la mejor muestra del motor genérico.

**Ejemplo.** La celda del centro tiene 5 abejas y 6 vecinas. La tocas: llega a 6 y se reparte. La flor de arriba recibe una abeja y se abre.

**Cómo se gana.** Por niveles: abrir todas las flores con pocos toques. Estrellas por los toques y por la cadena más larga.

**Poderes.** Jalea real (una celda se reparte ya, aunque no esté llena), Brisa (mueve una abeja a una vecina) y Toque extra.

**Modificadores.** Cera (se traga la primera abeja que le llega y se derrite), avispa (hay que llegarle dos veces para espantarla), huecos (cambian cuánto aguantan sus vecinas) y flor que pide dos abejas. Más adelante, un duelo por turnos contra el avispero, como el *Chain Reaction* de dos jugadores.

**Por qué lo recomiendo.** Las reglas caben en una línea, la cascada ya existe en Sort (cola de celdas por evaluar, RN-HS-42), y para verificar un nivel el simulador prueba todas las combinaciones de pocos toques.

**Ojo.** Una cadena podría no terminar nunca: las flores y la cera se quedan con las abejas que reciben, y el simulador revisa cada nivel (como RN-COM-22 exige que la resolución termine). A estos juegos los critican por no traer ideas nuevas; aquí lo nuevo es la figura de la celda y las avispas.

## 2. Hexa Polen — deducir

**Cómo se juega.** El panal está tapado y algunas celdas esconden avispas. Abres una celda y te dice cuántas avispas tiene al lado. Marcas las avispas y abres todo lo demás, como un buscaminas.

**Lo que lo hace bueno.** Cada nivel se resuelve pensando, nunca adivinando: es lo que más elogian de *Hexcells*, y el simulador lo comprobaría antes de incluir el nivel.

**Cómo se gana.** Por niveles: abrir todas las celdas sin avispa. Un error pica y quita una de 3 vidas. Estrellas por no fallar y por tiempo.

**Poderes.** Olfato (abre una celda segura), Escudo (el próximo error no quita vida) y Lupa de fila (dice cuántas avispas hay en una línea).

**Modificadores.** Celda «?» que no dice su número, pistas de línea en el borde y panales grandes en 3D.

**A favor y en contra.** Solo cuenta vecinas, así que funciona en las 4 figuras, y usa la avispa nueva. Pero comprobar que un nivel nunca obliga a adivinar es mucho más difícil que simular una cadena: el esfuerzo es alto.

## 3. Hexa Néctar 2.0 — girar y conectar

**Cómo se juega.** Cada celda tiene un tramo de camino; tocarla lo gira. Cuando un camino une la colmena con una flor, el néctar corre por él y la flor se abre.

**Lo nuevo.** Néctar de dos colores (miel y lavanda) que no se pueden mezclar, flores que piden su color y puentes donde dos caminos se cruzan sin tocarse. Las reseñas de juegos de tuberías dicen que girar es satisfactorio, pero que aburre si basta con encontrar unas pocas piezas clave: los colores y los puentes lo evitan.

**Cómo se gana.** Por niveles: todas las flores abiertas. Estrellas por pocos giros.

**Poderes.** Giro gratis (no cuenta), Ver el camino (marca una celda mal girada) y Puente (vuelve una celda un cruce).

**Modificadores.** Tramo fijo, piedra, flor que pide dos caminos y viento (una celda que gira sola cada 3 toques).

**Ojo.** Girar en cubos es difícil: habría que elegir el eje, como al rotar en Fit (RN-HF-31).

## 4. Comparación

| Juego | Se parece a | Cómo se gana | Figuras | Esfuerzo | Riesgo |
|---|---|---|---|---|---|
| Enjambre | *Chain Reaction*, *Game of Splash* | Niveles y estrellas | Las 4, y cada una se juega distinto | Medio | Cadenas que no terminan |
| Polen | Buscaminas, *Hexcells* | Niveles, estrellas y vidas | Las 4 | Alto | Comprobar que no haya que adivinar |
| Néctar 2.0 | *Infinity Loop*, tuberías | Niveles y estrellas | 2D; 3D difícil | Medio | Girar en cubos |

Se descartaron en la búsqueda: un juego de pintar el tablero de un color en pocos toques (*KAMI 2*), porque se parece a Enjambre y sus reseñas critican los saltos de dificultad, y uno de sumar números en líneas (*Hexologic*), porque las reseñas dicen que dura poco y se parece demasiado a otros. *Hexa Jardín* (colocar piezas y armar patrones, como *Calico* y *Cascadia*) se cambió por Enjambre: tenía demasiadas reglas de puntaje que probar.

## 5. Para decidir

1. ¿Cuál de los tres, ninguno u otro?
2. ¿Usa el sistema de poderes y la miel desde el principio? (Sí, si la decisión llega a tiempo: es una variante más para `IPowerCapable` y para `RewardPolicy`.)
3. ¿Quién lo hace? Lo natural es repartirlo por capas, como las variantes actuales.

## 6. Referencias

- [Chain Reaction (Brilliant)](https://brilliant.org/wiki/chain-reaction-game/), [Game of Splash](https://www.producthunt.com/products/game-of-splash/reviews) y [la reseña de Splode](https://www.pocketgamer.com/splode/review/): la celda estalla al llegar a su número de vecinas; «simple pero adictivo», aunque se critica que no trae ideas nuevas.
- [Hexcells](https://en.wikipedia.org/wiki/Hexcells) y [su reseña en Kotaku](https://kotaku.com/hexcells-logic-puzzle-game-matthew-brown-best-ever-steam-2000717605): deducción sin adivinar.
- [Juegos de tuberías](https://www.commonsensemedia.org/app-reviews/piperoll) y [comentarios en itch.io](https://itch.io/post/13019078): girar es satisfactorio, pero aburre si basta con hallar las piezas clave.
- [KAMI 2 en Pocket Gamer](https://www.pocketgamer.com/kami-2/review/) y [Hexologic en Nintendo World Report](https://www.nintendoworldreport.com/review/47374/hexologic-switch-review): las opciones descartadas.
