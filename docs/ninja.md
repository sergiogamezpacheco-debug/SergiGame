# Ninja infernal (v0.16.0)

Secuaz demoníaco del Samurái infernal. Low-poly facetado como los demás: armadura negra, capucha en punta con el rostro oculto, dos ojos rojos rasgados, bufanda roja, katana al rojo y tres shurikens colgados a la espalda. No es un jefe ni sustituye al Samurái.

Dificultad media-alta sin inflarle la vida: **150** (Condenado 55, Depredador 75, Juggernaut 650). Lo peligroso es que se mueve, esquiva y desvía disparos.

## Habilidades

| Habilidad | Qué hace | Aviso | Cómo se esquiva |
|---|---|---|---|
| Shurikens | Lanza 2 o 3 estrellas (8 de daño cada una) que corrigen el rumbo como mucho 18° en total durante 0,45 s | Brazo atrás con la estrella brillando (0,45 s) | Corriendo de lado |
| Corte rápido | Se lanza hacia ti a 15 m/s (girando poco a poco) y da dos tajos seguidos (15 cada uno) | Katana alzada parpadeando (0,32 s) | Retrocediendo o saltando; si falla, se queda 0,9 s recuperándose |
| Desplazamiento sombrío | Al recibir un disparo, a veces (60 %) salta de lado o hacia atrás a 17 m/s, con humo oscuro | Animación de inclinación y humo | Descansa 2,6 s entre uno y otro |
| Ataque descendente | Salta y cae katana abajo; onda de choque de 3 m (22 de daño) | Anillo rojo donde va a caer y ojos parpadeando (0,7 s) | Saliendo del anillo |
| Desvío de proyectiles | Con la katana desvía algunos disparos frontales (55 %) | Chispa y sonido metálico | Ver abajo |
| Último ataque | Con muy poca vida (18 %) se lanza a por ti y da un último corte (20) | Grito y humo rojo | Apartándote; después muere con el siguiente golpe |

## Cómo vencer su guardia

- Solo desvía **impactos directos frontales** de 30 de daño o menos: balas de Minigun, perdigones de Matadora y bolas de Burst Cola.
- **No desvía** explosiones, rayos del Cañón voltaico, misiles, llamaradas, armas cuerpo a cuerpo, púas de las Hojas ni disparos por la espalda.
- Tras **4 desvíos seguidos** se le rompe la guardia 3 s (la katana se apaga). Recupera un desvío cada 1,3 s.
- Mientras ataca, se aparta o se recupera no desvía. Recuperándose recibe un **40 % más** de daño.
- Punto débil: la cabeza (x2,2).
- Un golpe enorme (más de 60 por encima de lo que le queda) lo mata sin último ataque. Su último ataque no le cura ni le da otra fase.

## Dónde aparece

- **Nivel 3, Ciudad condenada**: en *La avenida*, como tercera oleada y **solo**, para conocerlo.
- **Zona de pruebas · Bestias**: oleada 6 solo y oleada 7 con Loupoli y Depredador.
- **Niveles 4 y 5**: se meterá cuando existan (decidido por Sergio). Nunca en los niveles 1 y 2.

## Archivos

- `scripts/enemies/ninja_infernal.gd`: el enemigo. Todos los valores están arriba, en **valores ajustables**.
- `scripts/enemies/enemy_projectiles.gd`: nuevo tipo `shuriken` (estrella que gira y corrige un poco el rumbo).
- `scripts/game/sfx.gd`: sonidos `ninja_throw`, `ninja_dash`, `ninja_parry`, `ninja_slash`, `ninja_cry` (provisionales).
- `scripts/game/arena.gd`, `scripts/levels/level_ciudad.gd`, `scripts/menu/main_menu.gd`: aparición.
- `tests/beasts_test.gd` (`ONLY=ninja`): 28 pruebas del Ninja más la zona de pruebas. `tests/capture_beasts.gd` (`KINDS=ninja`) hace capturas y poses.

## Pendiente

- Probar en el A53 la dificultad, la visibilidad de los shurikens y los FPS.
- Sonidos provisionales.
