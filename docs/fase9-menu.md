# Menú principal, personaje y personalización (v0.9.0)

Al abrir el juego aparece el **menú principal**. Todo lo que eliges en él se guarda solo y
se usa al entrar en la partida. No se ha añadido ninguna mecánica de juego nueva.

![Portada](img/m9_portada.png)

## Pantallas

| Pantalla | Qué hace |
| --- | --- |
| **Portada** | Fondo 3D de una sala de hornos (canal de escoria, braseros con fuego, ascuas, humo, luces rojas y naranjas que parpadean) con la cámara girando despacio. Logo arriba. Botones JUGAR, PERSONAJE Y ARSENAL, CONFIGURACIÓN y SALIR. |
| **Jugar** | Elegir nivel: Fundición Ceniza-4 o Sala de pruebas. Muestra la mejor oleada de cada uno y cuál jugaste por última vez. |
| **Personaje** | Esquirla en 3D, de cuerpo entero, en un pedestal con luz roja. Arrastrar para girarla, pellizcar (o rueda / barra) para acercar, botones de postura (reposo, carrera, salto, caída, deslizar, pared) y equipamiento actual. Apariencia: solo "Estándar" (no hay más todavía, no se ha inventado un sistema de apariencias). |
| **Arsenal** | Armas de fuego y cuerpo a cuerpo por separado. Solo aparecen las 4 armas que existen; en cuerpo a cuerpo se avisa de que todavía no hay ninguna. Cada arma: modelo 3D en un expositor, descripción, estadísticas en barras, EQUIPAR / DESEQUIPAR y FAVORITA. |
| **Configuración** | Pestañas Gráficos, Controles, Audio, Juego y Avanzado (los valores provisionales de prueba que ya existían). La misma pantalla se abre desde la pausa. |
| **Salir** | Pide confirmación y cierra el juego. El botón Atrás de Android vuelve atrás en el menú y, en la portada, pregunta si quieres salir. |

| Personaje | Arsenal |
| --- | --- |
| ![Personaje](img/m9_personaje.png) | ![Arsenal](img/m9_arsenal.png) |

| Configuración | Pausa |
| --- | --- |
| ![Configuración](img/m9_configuracion.png) | ![Pausa](img/m9_pausa.png) |

## Equipamiento en partida

- La rueda de armas muestra **solo las armas equipadas**.
- Las favoritas van primero, y la primera favorita es la que llevas al empezar.
- Siempre tienes que llevar al menos un arma: el botón DESEQUIPAR se bloquea con la última.
- Al marcar una favorita se equipa automáticamente.

## Configuración

| Pestaña | Ajustes |
| --- | --- |
| Gráficos | Calidad (Baja / Media / Alta / Personalizada), escala de renderizado 3D, efectos visuales (bajos / medios / altos: partículas y fragmentos), sombras de la luz principal, límite de FPS (30 / 60 / sin límite), efectos de velocidad y sacudida de cámara. Cambiar una opción suelta pone la calidad en "Personalizada". |
| Controles | Sensibilidad de cámara, sensibilidad de apuntado (solo mientras disparas), invertir eje vertical, modo de cámara, tamaño de los botones, opacidad, joystick flotante, pulsación para deslizar, ventana del doble salto y **Editar distribución táctil** (abre la partida en modo edición, sin enemigos, y al terminar vuelve aquí). |
| Audio | Volumen general, música y efectos (buses de audio separados). |
| Juego | Mostrar FPS, velocidad, indicadores de daño y oleada; vibración al recibir daño; idioma (solo hay español); repetir tutorial. |
| Avanzado | Valores provisionales de movimiento, estamina, gestos y vida, para ajustar probando. |

"Restablecer" vuelve a los valores por defecto **sin** tocar el equipamiento, las favoritas ni el progreso.

## Pausa

Botón "II" arriba a la izquierda (o Atrás en Android):

- **CONTINUAR**.
- **CONFIGURACIÓN**: al cerrarla vuelves a la pausa.
- **REINICIAR NIVEL**: fuera enemigos y proyectiles, vuelves al inicio y las oleadas empiezan desde la primera.
- **VOLVER AL MENÚ PRINCIPAL**: se guarda todo y se descarta la partida.

Al pausar se congela todo el juego (jugador, enemigos, proyectiles y temporizadores de oleadas)
y se sueltan todos los dedos, así no queda ningún disparo ni movimiento enganchado al volver.

## Guardado

Archivo `user://settings.cfg`. Se guarda solo al cambiar algo, al pausar, al volver al menú y
cuando Android manda el juego a segundo plano. Guarda: configuración, disposición de los controles,
armas equipadas, favoritas, apariencia, último nivel y mejor oleada de cada nivel.
Al actualizar el juego se conservan las preferencias del jugador aunque cambien los valores por defecto.

## Estilo

Negro, rojo oscuro y naranja. Letras **Orbitron** (títulos) y **Rajdhani** (texto), ambas con licencia
libre OFL (incluida en `assets/fonts/`). Botones grandes inclinados con un filo naranja, pequeño
hundimiento al pulsar, fundidos entre pantallas. Todo se escala con el lado corto de la pantalla.

## Música

Hay una **música de ambiente provisional** generada por código (zumbido grave de fundición con pulsos lentos),
para que el ajuste de volumen de música haga algo real. No es la música definitiva.

## Archivos

Nuevos: `menu.tscn`, `scripts/menu/main_menu.gd`, `scripts/menu/menu_background.gd`,
`scripts/ui/settings_screen.gd`, `scripts/ui/ui_theme.gd`, `scripts/music.gd`, `assets/fonts/`,
`tests/menu_test.gd` (+ `.tscn`), `tests/capture_menu.gd` (+ `.tscn`).

Modificados: `project.godot` (arranca en el menú, autoload Music, Atrás de Android), `export_presets.cfg`
(versión 0.9.0, permiso de vibración), `scripts/main.gd` (reiniciar nivel, volver al menú, editor al entrar,
récord de oleada, temporizadores que respetan la pausa), `scripts/ui/hud.gd` (menú de pausa y nueva configuración
en lugar del panel de ajustes antiguo), `scripts/settings.gd` (nuevos ajustes, guardado automático, calidad,
audio, vibración, progreso), `scripts/weapons/registry.gd` y cada arma (identificador, estadísticas, armas equipadas),
`scripts/game/weapon_controller.gd`, `fx.gd`, `sfx.gd`, `scripts/ui/look_fire_zone.gd`, `touch_control.gd`,
`combat_overlay.gd`, los dos niveles (sombras configurables), `scripts/enemies/ejecutor.gd` (ver abajo),
`tests/test_runner.gd` y la integración continua.

## Corrección de paso

El Ejecutor infernal podía quedarse atascado en una esquina sin ver al jugador si el sitio que elegía era
inalcanzable. Ahora, si pasan 4 s sin llegar y sin verte, busca otro sitio. Su comportamiento no cambia.
