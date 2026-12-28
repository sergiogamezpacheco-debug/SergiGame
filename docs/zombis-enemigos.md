# Zombis: enemigos e inteligencia (modo Zombis, Fase 3, v0.57.0)

Seis enemigos que cazan al jugador en la GRANJA. Se prueban en MODO ZOMBIS > MAPAS > PROBAR ZOMBIS, con el botón
ZOMBIS (PRUEBA) de arriba. No es una partida: no hay oleadas, Maná ni estadísticas.

## Archivos (`scripts/zombies/enemies/`)

| Archivo | Qué hace |
|---|---|
| `zombie_types.gd` | Todos los números: tipos, inteligencia, gas y aparición. **Son provisionales.** |
| `zombie.gd` | La inteligencia común. Hereda de `Enemy`: armas, sangre, heridas y desmembramientos son los del juego. |
| `zombie_human.gd` | Cuerpo y animaciones de los de dos piernas. |
| `zombi_*.gd` | Lo propio de cada tipo. |
| `zombie_portal.gd` | Puertas y ventanas como pasos entre zonas caminables. |
| `toxic_gas.gd` | Las nubes del traje químico, en una sola llamada de dibujo. |
| `zombie_director.gd` | Dónde y cuándo aparecen. Lo usarán las oleadas. |

Modelos: `tools/gen_zombies.py` (sobre `tools/sdf_sculpt.py`) esculpe los seis y pinta sus texturas en `assets/models/zombies/`.
Voces: `tools/gen_zombie_sounds.py`, de grabaciones CC0 de OpenGameArt ("Zombies Sound Pack", "Dog sounds" y "Dog growl").

## Estados

Reposo, investigación, persecución, ataque, entrada (puerta o ventana), aturdimiento y muerte.

- **Objetivos:** cualquier nodo del grupo `player` o `zombie_targets` con `take_damage(daño, desde)`. Los civiles se
  apuntan a ese grupo; `can_be_targeted()` permite esconderlo.
- **Ruidos:** `hear(sitio)` lo manda a investigar. Servirá para las cajas del ejército.
- **Entrar en la casa:** todas las puertas y una parte de las ventanas, distinta para cada zombi, así que se reparten. Si
  no hay otro camino, valen todas. Por una ventana pasa uno a la vez; quien espera más de 2,2 s busca otra entrada.
- **Atascos:** aparta un paso, recalcula y cambia de entrada. Nunca se teletransporta a otro sitio del mapa.

- **Gas entre habitaciones** (decidido por Sergio en la Fase 4): pasa por puertas abiertas y ventanas rotas y llega más débil
  (`GAS_ROOM_FACTOR`). Paredes, puertas cerradas y cristales enteros lo paran.
- **Barricadas:** ver [zombis-civiles-barricadas.md](zombis-civiles-barricadas.md).

## Pendiente de aprobar

- `explosivo`: reservado en la tabla, con `enabled: false`. Sin guion ni modelo, y el generador lo rechaza.

## Pruebas

`tests/zombie_ai_test.tscn` (en GitHub Actions; `ONLY=` para algunas, `SEED=` para otra semilla). Capturas y tiempos:
`tests/capture_zombie_enemies.tscn` (`PERF=1` solo mide).
