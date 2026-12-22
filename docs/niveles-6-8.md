# Niveles 6, 7 y 3 · Zona azteca (v0.18.0, v0.18.1)

> v0.18.1: a petición de Sergio se quitó el nivel 3 Ciudad condenada (su código queda en el
> historial de git) y la Fábrica de guerra pasó a ser el **nivel 3** (id "nivel3"), con la
> primera aparición del Ninja infernal, solo, en la fundición. La campaña tiene 7 niveles.
> Además, los enemigos ya no salen del mapa: Enemy.bounds (los límites de la navegación del
> nivel) los devuelve dentro, y los techos de las naves tienen colisión.

El infierno ha llegado a la superficie. Los niveles 1-5 se quedan como estaban (decisión de
Sergio); los niveles 6-8 abren la zona azteca y preparan la llegada del segundo jefe, el
**Grandullón** (nivel 10), que todavía no está hecho. Tampoco los niveles 9 y 10.

## Nivel 6 · La jungla maldita (`scripts/levels/level_jungla.gd`)
- **A. Claro de llegada:** árboles gigantes, estelas, un ídolo derribado.
- **B. Los senderos:** sendero entre un muro en ruinas (para correr) y la roca. Alternativa: la cueva de los hongos de jade (emboscada).
- **C. El claro de los sacrificios:** pirámide con templo en la cima, templos derruidos con raíces y un muro para correr.
- **D. El barranco:** puente de piedra. Alternativa: islote con santuario y puentes colgantes.
- **E. La pirámide de la jungla:** el claro final con la gran pirámide (se sube por la escalinata) y la puerta de serpientes.

## Nivel 7 · La ciudadela de obsidiana (`scripts/levels/level_ciudadela.gd`)
- **A. La calzada:** camino sobre el foso de lava hasta la puerta derribada.
- **B. Patio de armas:** torres con escalera unidas por puentes (emboscada desde arriba) y trampas de púas en los flancos.
- **C. La gran escalinata:** sube 12 m entre muros para correr.
- **D. La plaza alta:** pirámide central, torres de vigilancia con escalera y trampas.
- **E. Los puentes de obsidiana:** dos puentes sobre la sima apoyados en torres que suben desde el fondo; el norte es la ruta alternativa.
- **F. El santuario:** gran pirámide, pozas de lava, trampa de púas y la puerta de serpientes.

## Nivel 3 (antes 8) · La fábrica de guerra (`scripts/levels/level_fabrica.gd`)
- **A. El descenso:** galería azteca invadida por tuberías.
- **B. La línea de ensamblaje:** cadenas con cuerpos de Condenados a medio montar (el ejército de máquinas), prensas, grúa y cintas.
- **C. La fundición:** suelo de lava con una pasarela fija y, como atajo, islotes unidos por **4 plataformas móviles**.
- **D. Los hornos:** hornos gigantes, canal de metal fundido con puentes, calderas y prensas.
- **E. El Proyecto Grandullón:** en una cuna de montaje, el Juggernaut gigante (×5) a medio terminar, sin vida ni colisión de enemigo, junto al soporte de su minigun de doble cañón. Rótulos: "PROYECTO GRANDULLÓN · UNIDAD 10 · ENSAMBLAJE 87 %".

## Piezas nuevas (`scripts/levels/aztec_props.gd`, LevelAztec)
- **Arquitectura:** pirámides escalonadas (la pendiente de los cuerpos coincide con la escalera, así que no hay escalones que bloqueen), templos de cima, muros tallados con glifos y almenas, cabezas de serpiente, columnas, estelas e ídolos.
- **Ciudadela:** torres de obsidiana, puentes de piedra y la puerta de losas que se hunden.
- **Jungla:** árboles gigantes con raíces y lianas, helechos, raíces sobre ruinas, templos derruidos y cuevas.
- **Fábrica:** trampas de púas con aviso rojo, plataformas móviles que llevan al jugador, máquinas expuestas (cuerpos de enemigos sin IA, en metal de imprimación) y rótulos 3D.

## Enemigos
Solo los que ya existían. No hay ninjas (Sergio los quiere solo en los niveles 3-5) ni
Juggernauts como enemigo normal, para no gastar al futuro jefe.

## Pruebas
`tests/levels_test.tscn` (LEVELS=nivel6,nivel7,nivel8) comprueba en cada nivel:
- el inicio, el recorrido completo con la puerta final y las rutas alternativas (incluidas las escalinatas subidas en diagonal);
- las paredes para correr, la lava y los combates (todos los enemigos tienen camino hasta el jugador);
- el reinicio;
- en el nivel 8, que cada plataforma móvil lleva al jugador (ONLY=move).

Pendiente: probar los FPS en el A53. El nivel 8 es el más pesado: unos 136.000 triángulos y 58 luces falsas, más 2 luces reales sobre el Grandullón.
