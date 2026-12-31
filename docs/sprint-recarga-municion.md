# Sprint, recarga, munición y entrega de objetos (v0.64.0)

## Sprint (`scripts/ui/sprint_button.gd`, `Player.set_sprint`)

- Se mantiene pulsado: **15 m/s** (12 hasta la v0.65.0). Sin él, el joystick al borde va a la velocidad normal (`walk_speed`, 10 m/s; antes 8,5). Antes el borde
  del joystick ya corría a 12 m/s sin gastar.
- El encargo decía «12 km/h» (3,3 m/s, más lento que andar): se ha tomado como los 12 m/s decididos en la v0.63.1.
- La barra llena dura **4,50 s** (`stamina_sprint_time`). Al agotarse se apaga y hay que volver a pulsar. Parado no gasta. La
  recuperación y el mínimo para empezar (10) son los de siempre.
- Deslizar y la carrera por paredes siguen partiendo de la velocidad de sprint. Hay saltos de los niveles 1 y 2 que necesitan sprint; la prueba de
  niveles los hace con la estamina de verdad.

## Recarga y munición

- `reload_button.gd`: solo sale con armas de cargador. Mismos tiempos y animaciones. Recargando no se dispara, tampoco con las
  escopetas de cartucho a cartucho (antes disparar cortaba la recarga).
- `Weapon.ammo_count()`: cargador / reserva. ∞ en campaña; sin cargador, los tiros que quedan; cuerpo a cuerpo, «—».

## Lanzar a un compañero (`scripts/zombies/supplies/hand_over.gd`)

- Al apuntar a un compañero sale LANZAR junto al botiquín. Alcance, puntería y vuelo, PROVISIONALES, en `SupplyConfig.THROW_*`.
- Decide el anfitrión. El objeto cambia de dueño de una vez, al llegar (`FieldKit.hand_over`): si algo falla, sigue siendo de quien
  lo lanzó.
- `catch_hand.gd`: la mano izquierda lo atrapa en primera persona, sin soltar el arma ni bloquear.
- Pastillas y adrenalina: no existen todavía en el juego. Al crearlas, se añaden a `HandOver.ITEMS`.

## Pruebas

`tests/sprint_ammo_test.tscn` y `ONLY=lanzar` de `tests/coop_test.tscn`. Capturas: `tests/capture_sprint.tscn`. Sin probar en teléfonos.
