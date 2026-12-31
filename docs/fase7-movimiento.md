# Fase 7: movimiento ultrarrápido

> **Cambio de la v0.65.1 (pedido por Sergio):** caminar sube a **10 m/s** y el sprint a **15 m/s**. El deslizamiento y el wall-run suben con él.

> **Cambio de la v0.63.1 (pedido por Sergio):** correr baja de 20 a **12 m/s** y caminar de 14 a 8,5 m/s, para que siga
> siendo más lento que correr. El deslizamiento y el wall-run se calculan a partir de correr, así que también bajan.
> Las cifras de abajo son las de la v0.7.0. Ajustado a la nueva velocidad: el corte de la Persecución del Samurái, la
> Lluvia del Grandullón, la Danza del Ronin y la puntería del Blindado, que ya no se podían dejar atrás. Además, subir escalones despacio ya no se traba en el canto.

Se ha mejorado el movimiento sobre el proyecto actual. Se conservan los controles, el HUD,
las armas, los enemigos y los mapas, y no se ha añadido ninguna mecánica nueva aparte de lo pedido.
Todos los valores son provisionales y se pueden ajustar en el menú de ajustes, en el apartado de pruebas.

## Limitaciones que tenía el movimiento

1. No había diferencia entre caminar y correr: la velocidad era proporcional al joystick, con un máximo de 13 m/s.
2. En el aire, al tocar el joystick, la velocidad se volvía a fijar a la de correr. Al saltar desde un
   deslizamiento o una pared se perdía el impulso en medio segundo, aunque siguieras en el aire.
3. En el aire no se podía frenar para aterrizar en una plataforma: solo se cambiaba de dirección.
4. Cualquier bordillo o escalón, aunque fuera bajo, paraba en seco al jugador.
5. El campo de visión cambiaba poco (+8°) y empezaba a 16 m/s, que es más lento que correr ahora.

## Qué se ha cambiado

- **Caminar y correr.** Con el joystick a medias se camina, con una velocidad proporcional de hasta 14 m/s.
  Con el joystick al borde se corre a 20 m/s (antes 13). Entre el 85 % y el 95 % del recorrido se pasa
  suavemente de caminar a correr.
- **Aceleración casi instantánea.** Se pasa de 0 a 20 m/s en unos 0,09 s (220 m/s²). Al soltar el
  joystick el personaje se para en unos 6 fotogramas, sin deslizarse como sobre hielo.
- **Giros sin perder velocidad.** En el suelo la dirección sigue al joystick al instante y se mantiene la velocidad.
- **Velocidad sobrante.** Lo que pasa de la velocidad de correr se pierde poco a poco en el suelo, no de golpe.
  Se mantienen las frenadas de 0,5 s al terminar de deslizar o el wall-run, como decidiste.
- **Saltos que conservan el impulso.** Al saltar se conserva el 90 % de la velocidad sobrante
  ("Impulso conservado al saltar") y no se pierde en el aire hasta aterrizar. Esto vale para saltar
  corriendo, desde un deslizamiento o desde una pared. Si caes de una pared por agotar la estamina o
  caes de un borde sin saltar, la velocidad baja como antes.
- **Control en el aire.** El joystick gira la trayectoria rápido (720°/s) sin perder velocidad. Si tiras
  hacia atrás, frenas en el aire para aterrizar donde quieras.
- **Choques leves.** Los bordillos y escalones de hasta 0,45 m se suben sin frenar. Los obstáculos más
  altos siguen parando y hay que saltarlos.
- **Deslizamiento y wall-run.** El deslizamiento sigue siendo más rápido que correr: su golpe se suma
  a la velocidad que traes y su velocidad sostenida es al menos 4 m/s mayor que correr (ahora 24 m/s).
  El wall-run también parte de la velocidad con la que llegas. La estamina no ha cambiado.
- **Velocidad máxima.** Sube de 40 a 45 m/s.
- **Sensación de velocidad.** El campo de visión se abre de forma progresiva, con una curva suave: empieza
  1 m/s por encima de correr y llega a +12° unos 15 m/s más arriba. Se suaviza despacio para que no
  dé tirones. Las líneas de velocidad de los bordes empiezan 3 m/s por encima de correr. Los dos
  efectos se pueden desactivar con "Efectos de velocidad". No se ha añadido ningún efecto costoso.

## Archivos modificados

- `scripts/game/player.gd`: movimiento libre nuevo (`_move_free`), caminar y correr (`target_speed`),
  impulso al saltar (`_keep_momentum_on_jump`), subida de bordillos (`_try_step_up`) y campo de visión.
- `scripts/settings.gd`: valores nuevos y versión de ajustes 10. Se aplican los valores por defecto nuevos,
  pero se conservan tu disposición de controles y tu sensibilidad.
- `scripts/ui/hud.gd`: deslizadores nuevos en el menú.
- `scripts/ui/speed_lines.gd`: las líneas dependen de la velocidad de correr.
- `tests/test_runner.gd` y `tests/foundry_test.gd`: pruebas nuevas y ajustes para la nueva velocidad.
- `project.godot` y `export_presets.cfg`: versión 0.7.0.

## Parámetros (todos ajustables en el menú)

| Parámetro | Antes | Ahora |
|---|---|---|
| Velocidad al caminar (`walk_speed`) | no existía | 14 m/s |
| Velocidad al correr (`move_speed`) | 13 m/s | 20 m/s |
| Aceleración en el suelo (`ground_accel`) | instantánea | 220 m/s² |
| Pérdida de velocidad sobrante (`over_speed_decel`) | no existía | 35 m/s² |
| Aceleración en el aire (`air_accel`) | instantánea | 60 m/s² |
| Giro en el aire (`air_turn`) | instantáneo | 720°/s |
| Impulso conservado al saltar (`jump_keep`) | no existía | 0,9 |
| Velocidad máxima (`max_speed`) | 40 m/s | 45 m/s |
| Campo de visión extra | +8° desde 16 m/s | +12°, progresivo desde correr + 1 m/s |
| Escalón que se sube (`STEP_HEIGHT`) | no había | 0,45 m |

## Pruebas automáticas (ejecutadas, con controles táctiles simulados)

En `tests/test_runner.gd` las pruebas P7 usan el joystick y el botón de salto de verdad, con eventos táctiles:

1. Movimiento normal: con el joystick a medias se va a 7,5 m/s; se pasa a correr en 4 fotogramas y se para en 6.
2. Carrera a máxima velocidad: a 20 m/s. Corriendo, el campo de visión no cambia. Deslizando se abre
   hasta unos 94° sin cambios de más de 0,63° por fotograma.
3. Cambios de dirección: giros de 90° y de 180° en 2 fotogramas sin perder velocidad.
4. Saltos: saltar desde un deslizamiento conserva unos 27,6 de 28,2 m/s en el aire y la velocidad baja a
   20 m/s a los 0,6 s de aterrizar. Saltar corriendo mantiene 20 m/s. Tirar hacia atrás frena en el aire.
5. Transiciones: carrera, salto, deslizamiento al aterrizar (pico de 31,6 m/s) y salto otra vez, sin bajar de 20 m/s.
6. Choques: un bordillo de 0,35 m se sube sin frenar y un muro de 1 m sigue parando.

Todas las pruebas anteriores siguen pasando, con dos ajustes por la nueva velocidad:
- La prueba del deslizamiento empieza al fondo de la sala para no chocar con la pared.
- En la repisa de la Fundición, el bot frena encima, como haría un jugador.

Resultado: 133 de 133 en la sala de pruebas y 19 de 19 en la Fundición.

## Pendiente

- Probarlo con tus dedos en el móvil. La sensación de "control absoluto" no se puede comprobar de forma automática.
- Los enemigos no se han tocado. Con el jugador más rápido puede que algunos sean ahora demasiado fáciles.
- Los mapas se diseñaron para 13 m/s. Puede que algunos saltos de la Fundición sean ahora más fáciles de lo previsto.
