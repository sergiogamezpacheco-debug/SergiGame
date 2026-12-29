# Zombis: oleadas, noche y supervivencia (modo Zombis, Fase 5, v0.59.0)

Se juega en MODO ZOMBIS > JUGAR. Tras 40 segundos para prepararse llegan diez oleadas con descansos entre medias.
Al terminar la décima sale OLEADAS COMPLETADAS: **el rescate en helicóptero todavía no existe**. PROBAR ZOMBIS y
EXPLORAR siguen igual; en PROBAR ZOMBIS hay además un botón para cambiar entre día, atardecer y noche.

## Archivos

| Archivo | Qué hace |
|---|---|
| `scripts/zombies/waves/wave_config.gd` | Tabla de oleadas: cantidad, tipos, máximo a la vez, lados y descanso. **Provisional.** |
| `waves/zombie_waves.gd` | Lleva la partida: saca zombis, detecta el final, cuenta el descanso y recoloca a los que se pierden. |
| `waves/player_down.gd` | Jugador abatido, cuenta de 60 s y reanimación. |
| `waves/match_hud.gd` | Oleada, zombis que quedan, cuenta atrás, los cuatro civiles y avisos. |
| `night/night_config.gd` | Momento de la luz en cada oleada y todos los números de luces. **Provisional.** |
| `night/farm_night.gd` | Cielo, sol, luna, encendidos, linterna y farolillos. |
| `night/night_lights.gd` | Farolas, focos, interruptores y alambrada. |
| `night/light_switch.gd` | Interruptor de los focos (usa el botón INTERACTUAR). |

## Cómo funciona

- **Dificultad:** más zombis, peores mezclas, más a la vez y más lados. Su vida y su daño no cambian nunca.
- **Luz:** `dusk` avanza poco a poco hacia el valor de cada oleada. Una sola luz con sombras hace de sol y, al ponerse, de luna.
- **Farolas y focos sobre el mapa:** se calculan en el material (como mucho cinco por trozo de mapa). Las luces de verdad solo
  alcanzan a los personajes. El material es una copia para la granja: el de la campaña no se toca.
- **Focos:** se encienden solos la primera vez que anochece. Después manda el interruptor.
- **Linterna:** se enciende sola de noche, sin botón y sin sombras. No alumbra los brazos ni el arma.
- **Abatido:** 60 s en el suelo; los zombis lo dejan y van a por los civiles. Lo reanima otro jugador. Mientras no haya
  multijugador, nadie puede hacerlo.
- **Muerte definitiva** (v0.61.0, `zombie_squad.gd`): sin ayuda en 60 s, el jugador muere y pasa a espectador (`spectator_view.gd`).
  Si el equipo completa la oleada, vuelve al empezar la siguiente dentro de la casa, con el 40 % de la vida y sin recuperar munición.
- **Derrota:** cuando no queda nadie en pie que pueda reanimar. Jugando solo, caer es perder. También si muere un civil.
- **Descansos** (decididos por Sergio): de 30 a 20 segundos.
- **Vida:** no se regenera (`Player.health_regen`, activa por defecto, así que la campaña no cambia).

## Pruebas

`tests/zombie_waves_test.tscn` (en GitHub Actions; `ONLY=` y `SEED=`). Capturas: `tests/capture_zombie_waves.tscn`
(`PERF=1` mide el tiempo de CPU por oleada).

## Desde la v0.60.0

Cajas del ejército en cada oleada: ver [zombis-suministros.md](zombis-suministros.md). El HUD avisa cuando un zombi trepa.
