# Modo Zombis: estructura (Fase 1, v0.54.0), mapa GRANJA (Fase 2, v0.55.0) enemigos (Fase 3, v0.57.0) y refugio (Fase 4, v0.58.0)

Supervivencia cooperativa: proteger a los civiles refugiados en una casa durante unas 10 oleadas, hasta que
llegue el helicóptero de rescate. **De momento existen la estructura, el menú, el guardado, un mapa que se
puede visitar** ([granja.md](granja.md)) **y los zombis, con una herramienta para probarlos** ([zombis-enemigos.md](zombis-enemigos.md)). También
hay civiles y barricadas ([zombis-civiles-barricadas.md](zombis-civiles-barricadas.md)). No hay
oleadas ni multijugador, y todavía no se puede jugar una partida.

## Qué hay

Todo está en `scripts/zombies/`. La campaña no usa ninguno de estos archivos.

| Archivo | Qué hace |
|---|---|
| `zombie_rules.gd` | Las reglas del modo, todas juntas. Los números marcados PROVISIONAL están por confirmar. |
| `zombie_maps.gd` | Lista de mapas del modo y cuál está elegido. |
| `zombie_match.gd` | Datos de una partida: mapa, jugadores, civiles, oleada, estado, tiempo y resultado. Avisa con señales cuando cambian. |
| `zombie_save.gd` | Estadísticas, última partida y mapa elegido, en `user://zombies.cfg`. |
| `zombie_explore.gd` | La visita a un mapa: escenario, jugador y HUD, sin Maná. EXPLORAR va sin nadie; PROBAR ZOMBIS añade la herramienta. |
| `zombie_panel.gd` | Herramienta de pruebas: genera la cantidad de zombis que se elija. |
| `enemies/` | Los zombis, su inteligencia, el gas y el generador. |
| `refuge/` | Los civiles, sus órdenes, las barricadas, el botón de interactuar y la derrota. |
| `maps/` | Los mapas. |
| `zombie_menu.gd` | El menú: portada, mapas y estadísticas. |

`MainMenu` solo añade el botón MODO ZOMBIS y abre `ZombieMenu`.

## Cómo añadir cada sistema

Cada sistema es un archivo o una carpeta propia en `scripts/zombies/`. Recibe la `ZombieMatch`, lee de
`ZombieRules` y no llama directamente a los demás: cambia la partida y los otros se enteran por sus señales.

| Sistema | Lee o escucha | Cambia |
|---|---|---|
| Mapas | `ZombieMaps.MAPS` | nada |
| Zombis e inteligencia artificial | dificultad, posición de jugadores y civiles | vida de `players` y `civilians` |
| Civiles y refugios | `wave_changed`, zombis cercanos | `hidden`, `alive`; `finish("civilian_died")` |
| Barricadas | zombis cercanos | lo suyo, en el mapa |
| Oleadas | `WAVES`, `REST_TIME`, `difficulty()` | `set_wave()`, `set_state()` |
| Munición, recursos y botiquines | `MAP_AMMO`, `MAP_MEDKITS` | vida de `players` |
| Suministros militares | `ARMY_DROPS`, `CRATE_NOISE_*` | lo suyo, en el mapa |
| Helicóptero de rescate | `state_changed("rescue")` | `finish("rescued")` |
| Multijugador y helipuerto de espera | `to_dict()` y `from_dict()` | la partida entera |

Los jugadores se identifican con un texto (`player1`...), no con una posición, para que valga igual con uno
que con varios. `to_dict()` solo lleva tipos sencillos, así que se puede guardar y enviar.

- **Activar una opción del menú:** en `ZombieMenu._build_home()`, dale una acción. Mientras no la tenga, sale
  apagada con su aviso.
- **Escena de la partida:** tendrá que ser propia. `main.gd` es la de la campaña y no se toca. `Player`, `Hud`,
  `WeaponController`, `Fx` y `Enemy` se pueden reutilizar desde ella.
- **Vida sin regeneración:** la campaña la recupera sola (`health_regen_rate` en `Settings`). El modo debe
  apagarla en su propio jugador, nunca en `Settings`, porque es un ajuste compartido.

## Pruebas

`tests/zombies_test.tscn` (en GitHub Actions). Capturas: `tests/capture_zombies.tscn`.
