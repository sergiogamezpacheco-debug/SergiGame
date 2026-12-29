# Modo Zombis: estructura (Fase 1, v0.54.0), mapa GRANJA (Fase 2, v0.55.0) enemigos (Fase 3, v0.57.0), refugio (Fase 4, v0.58.0), oleadas (Fase 5, v0.59.0) suministros (Fase 6, v0.62.0) y cooperativo con rescate (Fase 7, v0.63.0)

Supervivencia cooperativa: proteger a los civiles refugiados en una casa durante unas 10 oleadas, hasta que
llegue el helicóptero de rescate. **Existen la estructura, el menú, el guardado, un mapa que se
puede visitar** ([granja.md](granja.md)) **y los zombis, con una herramienta para probarlos** ([zombis-enemigos.md](zombis-enemigos.md)). También
hay civiles y barricadas ([zombis-civiles-barricadas.md](zombis-civiles-barricadas.md)). Desde la
Fase 5 se puede jugar: diez oleadas, del día a la noche ([zombis-oleadas.md](zombis-oleadas.md)). La munición es
limitada y el ejército lanza cajas desde un helicóptero ([zombis-suministros.md](zombis-suministros.md)). El helipuerto, el rescate final y
el cooperativo están en [zombis-cooperativo.md](zombis-cooperativo.md).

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
| `waves/` | Las oleadas, el jugador abatido y la interfaz de la partida. |
| `night/` | El paso del día a la noche y las luces. |
| `transport/`, `rescue/`, `net/` | Helipuerto y helicóptero, rescate final y partidas en grupo. |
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
| Oleadas (hecho) | `WaveConfig` | `set_wave()`, `set_state()` |
| Munición, botiquines y suministros (hecho) | `AmmoConfig`, `SupplyConfig`, `CRATE_NOISE_*` | vida, `medkits` y `plates` de `players` |
| Helicóptero de rescate | `state_changed("rescue")` | `finish("rescued")` |
| Multijugador y helipuerto de espera | `to_dict()` y `from_dict()` | la partida entera |

Los jugadores se identifican con un texto (`player1`...), no con una posición, para que valga igual con uno
que con varios. `to_dict()` solo lleva tipos sencillos, así que se puede guardar y enviar.

- **Activar una opción del menú:** en `ZombieMenu._build_home()`, dale una acción. Mientras no la tenga, sale
  apagada con su aviso.
- **Escena de la partida:** `zombie_explore.gd` con `playing`. `main.gd` es la de la campaña y no se toca. `Player`, `Hud`,
  `WeaponController`, `Fx` y `Enemy` se pueden reutilizar desde ella.
- **Vida sin regeneración:** el modo la apaga en su propio jugador (`Player.health_regen`), nunca en `Settings`, que es compartido.

## Pruebas

`tests/zombies_test.tscn` (en GitHub Actions). Capturas: `tests/capture_zombies.tscn`.
