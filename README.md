# SergiGame

FPS móvil frenético (Android). Proyecto en **Godot 4.8**.

Estado: **menú principal, personaje y arsenal, configuración y pausa** (v0.9.0), sobre los enemigos del infierno tecnológico, el movimiento ultrarrápido y el mapa Fundición Ceniza-4. **No es un juego terminado**: falta más contenido (niveles, progresión, armas cuerpo a cuerpo, sonido y música definitivos) y probarlo a fondo en móviles reales. Todos los valores son provisionales.

## Probar la demo en Android

1. En el móvil, abre la página de releases del repositorio y entra en **"Demo de controles (último build)"**.
2. Descarga `SergiGame.apk` e instálalo (Android pedirá permitir instalar apps de origen desconocido).
3. Se abre en horizontal, en el menú principal. Pulsa CONTINUAR (o ELEGIR NIVEL); la primera vez empieza el tutorial.

El APK se compila solo en GitHub Actions con cada cambio en `main` (workflow `Android APK`).
También queda como artefacto de cada ejecución.

## Controles

| Control | Dónde | Cómo |
| --- | --- | --- |
| Movimiento | Abajo a la izquierda | Joystick en todas las direcciones, sin aceleración |
| Cámara y disparo | Mitad derecha | Mantener quieto 0,3 s = disparar (y arrastrar para apuntar disparando); tocar y arrastrar enseguida = solo cámara |
| Salto / doble salto / deslizamiento | Rectángulo abajo en el centro | Toque corto = salto; dos toques rápidos = doble salto; mantener = deslizar (gasta estamina) |
| Esquiva lateral | Botones con flechas a los lados del salto | Un toque = una esquiva a ese lado; gasta el 25 % de la estamina |
| Carrera por paredes | Paredes con franjas ámbar | Automática al saltar contra ellas; gasta estamina |
| Armas (principal y secundaria) | Dos rectángulos arriba a la derecha | Tocar uno saca esa arma |
| Apuntar, agacharse, disparar | Botones redondos | Apuntar: mantener. Agacharse: un toque y otro. Disparar: opcional, en Configuración |
| Objetos médicos | Tres rectángulos a la izquierda | Un toque saca o guarda; el disparo lo usa; mantener suelta uno |
| Pausa | Botón "II" arriba a la izquierda o botón Atrás de Android | Continuar, Configuración, Reiniciar nivel, Volver al menú principal |

En ordenador (solo para depurar): WASD para moverse, espacio para saltar, Q y E para esquivar, clic y arrastrar en la mitad derecha para mirar y disparar.

## Estructura

```
menu.tscn / scripts/menu/         Menú principal (escena de arranque), fondo 3D, personaje y arsenal
main.tscn / scripts/main.gd       Partida: nivel, jugador, HUD, oleadas, reinicio y vuelta al menú
scripts/settings.gd               Guardado: configuración, equipamiento, favoritas, progreso, controles
scripts/music.gd                  Música de ambiente provisional (generada por código, bus "Music")
scripts/ui/settings_screen.gd     Pantalla de Configuración (la misma en el menú y en la pausa)
scripts/ui/ui_theme.gd            Estilo visual de la interfaz (colores, letras Orbitron y Rajdhani)
scripts/ui/touch_router.gd        Reparto de dedos (multitouch) entre controles
scripts/ui/move_stick.gd          Joystick de movimiento
scripts/ui/look_fire_zone.gd      Control combinado de cámara y disparo
scripts/ui/jump_button.gd         Botón de salto / doble salto / deslizamiento
scripts/ui/dodge_button.gd        Botones de esquiva izquierda y derecha
scripts/ui/weapon_slots.gd        Las dos armas, con su silueta y su munición
scripts/ui/hud.gd                 HUD, menú de pausa y editor de disposición
scripts/game/player.gd            Jugador: movimiento, paredes, estamina, vida y reaparición
scripts/game/weapon_controller.gd Disparo, impactos y daño comunes a todas las armas
scripts/weapons/                  Un archivo por arma + registry.gd (lista de armas)
scripts/enemies/                  Un archivo por enemigo + proyectiles enemigos
scripts/game/arena.gd             Oleadas de enemigos
scripts/game/foundry_level.gd     Mapa Fundición Ceniza-4 (Fase 6)
scripts/art/                      Materiales, modelos de Esquirla y del robot, y brazos en primera persona
scripts/game/sfx.gd, fx.gd        Sonidos procedurales y efectos de impacto (con reserva de objetos)
scripts/ui/combat_overlay.gd      Vida, aviso de daño, calor del arma, oleadas
scripts/game/tutorial.gd          Tutorial interactivo
scripts/game/test_level.gd        Sala de pruebas en geometría básica
tests/test_runner.gd              Pruebas automáticas de controles
docs/                             Documentos de cada fase
```

## Pruebas automáticas

```
godot --headless --path . res://tests/test_scene.tscn     # controles, movimiento, combate
godot --headless --path . res://tests/foundry_test.tscn   # mapa Fundición y brazos
godot --headless --path . res://tests/enemies_test.tscn   # los cinco enemigos
godot --headless --path . res://tests/menu_test.tscn      # menú, arsenal, configuración, pausa y guardado
```

Inyectan eventos táctiles reales (`InputEventScreenTouch` y `InputEventScreenDrag`) por el mismo
camino que Android y comprueban el efecto en el jugador: movimiento, diagonal, cámara, disparo
semi y automático, salto, doble salto, deslizamiento, rueda, combinación de 3 y 4 dedos,
entradas en el mismo fotograma, propiedad de los dedos, resoluciones, editor y guardado de ajustes,
carrera por paredes y estamina, y el combate de la Fase 4 (armas, enemigos, daño, oleadas).
Se ejecutan también en GitHub Actions antes de compilar el APK.

## Documentación

- [Fase 1: concepto y planificación](docs/fase1-concepto-y-planificacion.md)
- [Fase 2: controles táctiles y HUD](docs/fase2-controles-y-hud.md)
- [Fase 3: carrera por paredes, estamina y gestos](docs/fase3-paredes-estamina-gestos.md)
- [Fase 4: armas, combate y enemigos](docs/fase4-combate.md)
- [Fase 5: integración, optimización y pruebas](docs/fase5-integracion.md)
- [Fase 6: protagonista y mapa de prueba](docs/fase6-personaje-y-mapa.md)
- [Fase 7: movimiento ultrarrápido](docs/fase7-movimiento.md)
- [Enemigos del infierno tecnológico](docs/enemigos-infierno.md)
- [Menú principal, personaje y personalización](docs/fase9-menu.md)
- [Personaje robot](docs/personaje-robot.md)
- [Desmembramientos](docs/desmembramientos.md)
