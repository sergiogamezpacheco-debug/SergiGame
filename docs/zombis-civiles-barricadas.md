# Zombis: civiles, órdenes y barricadas (modo Zombis, Fase 4, v0.58.0)

Se prueban en MODO ZOMBIS > MAPAS > PROBAR ZOMBIS. Todavía no es una partida: no hay oleadas, Maná ni estadísticas.

## Archivos (`scripts/zombies/refuge/`)

| Archivo | Qué hace |
|---|---|
| `refuge_config.gd` | Todos los números de civiles y barricadas. **Son provisionales.** |
| `zombie_refuge.gd` | Junta las piezas, apunta el estado de los civiles en `ZombieMatch` y declara la derrota. |
| `civilian.gd` | Órdenes, miedo, escondites y camino de un civil. |
| `civilian_body.gd` | Su modelo y sus animaciones. |
| `barricade.gd`, `barricade_plank.gd` | Los tablones de un acceso y cada tablón (vida, aspecto y rotura). |
| `hammer_hands.gd` | Las manos con el martillo, en primera persona. |
| `refuge_interaction.gd` | El botón INTERACTUAR. |
| `civilian_markers.gd` | Nombre, orden y vida sobre cada civil, y la flecha si está en peligro fuera de la vista. |
| `defeat_screen.gd` | MISIÓN FRACASADA. |

Modelos: `tools/gen_civilians.py`. Madera: `tools/gen_plank_texture.py`. Sonidos: `tools/gen_barricade_sounds.py`, de
grabaciones CC0 de OpenGameArt ("100 CC0 metal and wood SFX", "35 wooden cracks/hits/destructions", "Female Hurt
Grunts & Groans", "15 vocal male strain/hurt/pain/jump sounds" y "grunts of male death and pain").

## Cómo funciona

- **Civiles sin cuerpo físico:** nunca encajonan al jugador ni taponan una puerta. Andan por el mapa de caminos y se apartan.
  Las armas del jugador no les hacen daño.
- **Miedo:** ven un zombi a menos de 7,5 m y buscan un sitio donde no los vea. Con QUÉDATE AQUÍ no salen de su zona salvo que lo
  tengan encima, y vuelven a su sitio al pasar el peligro. Corren 5 s y se cansan.
- **Tablones:** cuatro por acceso, por dentro. Un golpe solo daña uno y lo que sobra no pasa al siguiente. Con uno la puerta ya no
  se abre. Se pueden quitar, y cambiar los que estén estropeados.
- **Clavar** no bloquea nada: disparar, cambiar de arma, alejarse o recibir un golpe lo interrumpe.
- **Zombis:** un acceso tapiado encarece el camino (`PATH_COST`), así que usan otra entrada si compensa el rodeo. Si no, lo
  golpean con su ataque normal, tres a la vez como mucho. Lo dejan si aparece un camino libre o si pasan
  `BASH_BLIND` segundos sin notar a nadie.

- **Desde la v0.60.0** se tapian los 36 accesos de la casa: los 15 de la calle, las 13 ventanas de arriba y las 8 puertas interiores. En las
  interiores los tablones van por el lado desde el que se clavan. Una puerta rota a patadas sigue pudiéndose tapiar.

## Para las fases siguientes

Cualquier objeto del grupo `refuge_interact` con `interact_point()`, `interact_range()`, `interact_options(jugador)` e
`interact(id, jugador)` sale en el botón INTERACTUAR: munición, botiquines y cajas del ejército no tendrán que tocarlo.

## Pruebas

`tests/zombie_refuge_test.tscn` (en GitHub Actions; `ONLY=` para algunas, `SEED=` para otra semilla). Capturas y tiempos:
`tests/capture_zombie_refuge.tscn` (`PERF=1` solo mide).
