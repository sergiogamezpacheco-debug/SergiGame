# Niveles 4 y 5: templos del infierno (v0.17.0)

Los dos últimos niveles de la primera capa. Arquitectura japonesa tradicional tomada por el infierno tecnológico: madera lacada roja y negra, piedra, tejados curvos de teja oscura, papel de shoji, fuego rojo y metal. Mismo sistema que los niveles 1-3 (`LevelBase`: fusión de mallas, oclusores, navegación única, encuentros, puntos de control). Los niveles 1-3 no se han tocado.

Piezas nuevas en `scripts/levels/japan_props.gd` (`LevelJapan`), todas facetadas o compuestas, sin cubos sueltos: torii, pagodas de varios pisos con tejados curvos, salones con columnas, engawa y shoji, torres de vigilancia con escalera, puentes de madera y colgantes, escalinatas de piedra, murallas de castillo (ishigaki) con camino de ronda, puertas de fortaleza, pasillos cubiertos, jardines de piedra, linternas de piedra y de papel, braseros, estandartes, árboles muertos, estatuas oni y estatuas de samurái.

## Nivel 4 · El camino de los mil ninjas (`scripts/levels/level_ninjas.gd`)

Recorrido de oeste a este, subiendo por la montaña hasta la puerta de la fortaleza.

| Zona | Qué hay |
|---|---|
| A · El paso | Sendero de montaña entre acantilados, torii de entrada, linternas, estatua oni |
| B · Jardín de piedra | Jardín destruido, santuario con interior, torre de vigilancia, puente colgante y cornisa |
| C · La escalinata | Gran escalinata de piedra con muros de wall-run a los lados |
| D · El templo de la montaña | Meseta con el templo principal (dos tejados), pagoda, tres torres de vigilancia |
| E · Los puentes del precipicio | Puente de madera de 46 m sobre el abismo, islote y puentes colgantes |
| F · Patio de la puerta | Patio con torres y la gran puerta de la fortaleza (salida) |

- **27 ninjas** en 4 combates y 10 oleadas, desde suelo, torres, tejados y plataformas, mezclados con Condenados, Desgarradores, Loupoli, Depredador, Calaveras, Ejecutores y un Juggernaut. Nunca salen todos a la vez.
- Rutas alternativas: torre del jardín + puente colgante + cornisa; interior del santuario; islote por los puentes colgantes; torre de vigilancia del templo.
- 4 paredes de wall-run comprobadas (franjas ámbar) y 4 puntos de control.

## Nivel 5 · La fortaleza del Samurái (`scripts/levels/level_fortaleza.gd`)

| Zona | Qué hay |
|---|---|
| El camino | Foso de lava con puente y la gran puerta principal entre murallas y pagodas |
| Patio de armas | Murallas con camino de ronda y escaleras, cuerpos de guardia, estatuas de samurái, terraza |
| Los pasillos | Pasillos cubiertos de madera oscura, jardines interiores, santuario |
| Salón ceremonial | Gran salón con columnas, banderas y pagodas a los lados |
| Los puentes | Escalinata y puentes elevados entre islotes sobre la lava, torres y pagoda |
| Sala del trono | Sala de 60 × 48 m con columnas, braseros, estatuas, estrado y trono: arena del jefe |

- **30 ninjas** en 4 combates que van a más (patio, emboscada en los pasillos, salón, puentes), con Verdugo, Ejecutores, Calaveras, Loupoli, Depredadores y Juggernaut.
- Al entrar en la sala del trono empieza el combate contra el **Samurái infernal** con su presentación (ver `docs/samurai.md`). Al caer aparece el verdadero jefe final, el **Ronin carmesí** (ver `docs/ronin-carmesi.md`). Al vencerlo se abre la puerta norte del patio del trono y se sale del nivel.
- Rutas alternativas: jardines interiores, islote norte por los puentes estrechos, camino de ronda de la muralla norte. 4 paredes de wall-run comprobadas y puntos de control antes de cada zona.

## Katana bloqueada hasta vencer al Ronin carmesí

Desde la v0.39.0 la da el Ronin (`ronin_defeated`), no el Samurái. Lo demás de este apartado sigue igual.

- En la campaña (niveles 1-5) la Katana infernal no se puede usar hasta vencer al Samurái en el nivel 5. En el arsenal sale como **BLOQUEADA EN CAMPAÑA** con una nota; si estaba equipada, en campaña se sustituye por otra arma.
- Al vencerlo en la campaña se desbloquea para siempre (se guarda en la partida, `samurai_defeated`) y llega ya con su habilidad especial, el **Tajo infernal**.
- En los niveles de pruebas (Entrenamiento, Bestias, Samurái, Sala de pruebas) se puede usar siempre. Vencer al Samurái en su zona de pruebas **no** la desbloquea en la campaña.

## Pruebas

`tests/levels_test.tscn` recorre los dos niveles con el jugador automático: ruta principal, rutas alternativas, paredes de wall-run, caminos de navegación de todos los enemigos, combates, puerta de salida y reinicio (`LEVELS=nivel4` o `LEVELS=nivel5`).

Construcción en el entorno de pruebas: nivel 4 en unos 180 ms (unos 87.000 triángulos, 77 luces); nivel 5 en unos 220 ms (unos 129.000 triángulos, 104 luces). **Falta medir los FPS en el móvil.**
