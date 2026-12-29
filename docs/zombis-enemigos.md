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

## Escalada y patadas (v0.60.0)

- **Escalar:** todos los granjeros y uno de cada cuatro normales (`climber` en `ZombieTypes`). Suben por la fachada a las ventanas de
  arriba, al tejado del porche y, por la chimenea, al tejado. Suben a 1,7 m/s: se oyen los arañazos y sale un aviso en pantalla.
  Con un 30 % de su vida en daño se sueltan y caen. El recorrido lo pone cada mapa (`climb_routes`).
- **Patadas:** ya no abren las puertas, las derriban. Cada puerta aguanta lo suyo (`RefugeConfig.DOOR_*`: calle 150, granero 110, interior
  75) y cada tipo pega lo suyo (`kick`). Con tablones, primero caen los tablones. El perro embiste.
- Una puerta derribada no se vuelve a cerrar hasta reiniciar.

- Los tablones de una ventana rota frenan parte del gas (`GAS_PLANK_FACTOR`), pero no lo paran.

## Infectado explosivo (v0.61.0)

- Obrero de cantera con casco amarillo, chaleco naranja y cartuchos atados al pecho. `zombi_explosivo.gd`, `zombie_blast.gd` y los
  números `BLAST_*` de `ZombieTypes`.
- A 2,8 m de alguien a la vista activa el detonador: 2,5 s de cuenta, pitidos cada vez más seguidos, piloto rojo, círculo con el
  alcance y segundos en pantalla. Mientras cuenta anda a 1,5 m/s.
- Radio de 4 m y daño lineal: entero en el centro, el 15 % en el borde. Una pared lo para; una puerta cerrada o los tablones dejan
  pasar el 40 %. A un civil sano nunca lo mata.
- Muerto antes de activarse no explota. Ya activado, la cuenta sigue (`BLAST_DEATH_CANCELS` permite cambiarlo).
- En las oleadas: `EXPLOSIVE`, `EXPLOSIVES` y `EXPLOSIVES_AT_ONCE` en `WaveConfig`. Hoy, de 1 a 3 desde la quinta y nunca dos a la vez.

## Pruebas

`tests/zombie_ai_test.tscn` (en GitHub Actions; `ONLY=` para algunas, `SEED=` para otra semilla). Capturas y tiempos:
`tests/capture_zombie_enemies.tscn` (`PERF=1` solo mide).
