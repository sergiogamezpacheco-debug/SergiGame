# SergiGame

FPS móvil frenético (Android). Proyecto en **Godot 4.8**.

Estado: **Fase 3, carrera por paredes, estamina, impulsos de velocidad y gestos de cámara/disparo.** Sin enemigos ni armas definitivas todavía.

## Probar la demo en Android

1. En el móvil, abre la página de releases del repositorio y entra en **"Demo de controles (último build)"**.
2. Descarga `SergiGame.apk` e instálalo (Android pedirá permitir instalar apps de origen desconocido).
3. Se abre en horizontal. La primera vez empieza el tutorial.

El APK se compila solo en GitHub Actions con cada cambio en `main` (workflow `Android APK`).
También queda como artefacto de cada ejecución.

## Controles

| Control | Dónde | Cómo |
| --- | --- | --- |
| Movimiento | Abajo a la izquierda | Joystick en todas las direcciones, sin aceleración |
| Cámara y disparo | Mitad derecha | Mantener quieto 0,3 s = disparar (y arrastrar para apuntar disparando); tocar y arrastrar enseguida = solo cámara |
| Salto / doble salto / deslizamiento | Rectángulo abajo en el centro | Toque corto = salto; dos toques rápidos = doble salto; mantener = deslizar (gasta estamina) |
| Carrera por paredes | Paredes cian | Automática al saltar contra ellas; gasta estamina |
| Rueda de armas | Arriba a la derecha | Mantener, arrastrar hacia el arma y soltar |
| Menú y ajustes | Botón "II" arriba a la izquierda | Sensibilidad, transparencia, editor de controles, tutorial |

En ordenador (solo para depurar): WASD para moverse, espacio para saltar, clic y arrastrar en la mitad derecha para mirar y disparar.

## Estructura

```
main.tscn / scripts/main.gd       Escena principal de la demo
scripts/settings.gd               Ajustes persistentes (disposición del HUD, sensibilidad...)
scripts/ui/touch_router.gd        Reparto de dedos (multitouch) entre controles
scripts/ui/move_stick.gd          Joystick de movimiento
scripts/ui/look_fire_zone.gd      Control combinado de cámara y disparo
scripts/ui/jump_button.gd         Botón de salto / doble salto / deslizamiento
scripts/ui/weapon_wheel.gd        Rueda de armas
scripts/ui/hud.gd                 HUD, menú de ajustes y editor de disposición
scripts/game/player.gd            Jugador provisional (movimiento mínimo para probar controles)
scripts/game/weapon_*.gd          Armas provisionales (hitscan)
scripts/game/tutorial.gd          Tutorial interactivo
scripts/game/test_level.gd        Sala de pruebas en geometría básica
tests/test_runner.gd              Pruebas automáticas de controles
docs/                             Documentos de cada fase
```

## Pruebas automáticas

```
godot --headless --path . res://tests/test_scene.tscn
```

Inyectan eventos táctiles reales (`InputEventScreenTouch` y `InputEventScreenDrag`) por el mismo
camino que Android y comprueban el efecto en el jugador: movimiento, diagonal, cámara, disparo
semi y automático, salto, doble salto, deslizamiento, rueda, combinación de 3 y 4 dedos,
entradas en el mismo fotograma, propiedad de los dedos, resoluciones, editor y guardado de ajustes.
Se ejecutan también en GitHub Actions antes de compilar el APK.

## Documentación

- [Fase 1: concepto y planificación](docs/fase1-concepto-y-planificacion.md)
- [Fase 2: controles táctiles y HUD](docs/fase2-controles-y-hud.md)
- [Fase 3: carrera por paredes, estamina y gestos](docs/fase3-paredes-estamina-gestos.md)
