# Fase 5: integración, optimización y pulido

Versión 0.5.0. No se han añadido mecánicas nuevas; solo arreglos, ajustes de rendimiento y pruebas.

## Sistemas integrados

Joystick de movimiento, zona de cámara y disparo (mantener 0,3 s = disparar; arrastrar antes = solo
cámara; modo bloqueado hasta levantar el dedo), salto y doble salto, deslizamiento, wall-run
automático, estamina, impulsos de velocidad, rueda de armas, 4 armas, 4 enemigos con oleadas, HUD
personalizable y tutorial. Detalle de cada uno en los documentos de las fases 2, 3 y 4.

## Errores encontrados y corregidos en esta fase

| Error | Cómo se encontró | Arreglo |
| --- | --- | --- |
| Los enemigos de suelo se quedaban empujando contra las paredes cian y la pared del fondo | Prueba con el jugador en 6 sitios difíciles | Bordean la pared por un lado; si se atascan en una esquina cambian de lado; tras 5 s sin avanzar fuera de la vista (o 10 s en cualquier caso) reaparecen en un punto de aparición |
| Los enemigos se metían bajo el extremo alto de la rampa y se encajaban | La misma prueba | Cierre bajo la rampa |
| Centinelas atrapados detrás de la pared del fondo | La misma prueba | Su límite de la sala estaba dentro de esa pared; corregido |
| Centinelas que nunca encontraban ángulo de tiro (jugador entre paredes) | La misma prueba | Si no ven al jugador suben por encima de las paredes y se acercan |
| El Dispersor daba un error de script cuando un perdigón no tocaba nada (al disparar al cielo) | Partida simulada | Corregido. Ese error cortaba el disparo |
| El bonus de velocidad del Dispersor contaba desde 10 m/s aunque correr ya es 13 | Revisión | Ahora cuenta desde la velocidad de correr |
| Las trazadoras gruesas tapaban el punto de mira con la Cadena | Capturas | Más finas, semitransparentes y empiezan a 1,3 m de la cámara |

## Optimización para Android

- **Límite de FPS** en el menú: 30, 60 (por defecto) o sin límite. 60 evita que el móvil trabaje de más y se caliente.
- **Resolución 3D** en el menú: automática (por defecto), 100 %, 85 % o 70 %. En automático el 3D
  se dibuja como mucho a 1080 p de lado corto (en pantallas 1440 p, al 75 %). El HUD siempre va a
  resolución nativa, así que los controles se ven nítidos.
- Sin sombras dinámicas ni antialiasing MSAA, una sola luz, niebla ligera, materiales sin texturas.
- Efectos con reserva de objetos (chispas, trazadoras, proyectiles, cargas del Mortero): disparar
  no crea ni borra nodos.
- Máximo 10 enemigos a la vez y 32 proyectiles enemigos.
- Sonidos generados al arrancar (sin archivos), 12 voces.

## Pruebas (resultados reales)

115 pruebas automáticas que inyectan toques reales por el mismo camino que Android. Se ejecutan en
este servidor y en GitHub Actions antes de compilar cada APK. Las de esta fase:

1. **Moverse, saltar y disparar a la vez**: partida simulada con 4 dedos: joystick en zigzag, el dedo de disparo apuntando al enemigo, salto cada 2 s.
2. **Wall-run disparando**: prueba P4-5.
3. **Deslizarse y atacar**: prueba P4-5.
4. **Encadenar**: deslizar, saltar, wall-run y cambiar de arma en el aire sin dejar de disparar.
5. **Cambiar de arma en combate**: 8 de 8 cambios con la rueda sin soltar los otros dedos.
6. **Varios enemigos**: oleadas reales durante 50 s. El jugador automático apunta peor que una persona; se comprueba que hace daño y elimina enemigos, no lo bien que juega.
7. **Agotar y recuperar estamina**: pruebas P3-7 y P3-8.
8. **Muchas pulsaciones**: 3600 toques y arrastres aleatorios con 5 dedos, abriendo menús sin querer. No queda ningún dedo enganchado y después moverse, saltar y disparar funcionan.
9. **Rendimiento en combate**: la lógica del juego cuesta unos 2 ms de media por paso de física con 5-10 enemigos **en la CPU del servidor**.
10. **Reiniciar y cargar**: reiniciar la oleada, morir y recargar la partida 3 veces. No quedan enemigos sueltos ni se acumulan objetos. La partida carga en unos 20-50 ms.

Además: con el jugador en el centro, en la plataforma alta, entre las paredes cian y detrás de un
pilar, ningún enemigo se queda atascado ni sale de la sala durante 10 s.

HUD revisado con capturas en 2400×1080 (móvil 20:9), 1600×720 y 2048×1536 (tablet 4:3): todo
escala con la pantalla y nada tapa el punto de mira.

## Lo que NO se ha podido comprobar

- **FPS, temperatura, batería y memoria en un móvil real**: aquí no hay móvil ni GPU. La memoria
  medida en el servidor es de unos 55 MB, pero en Android será distinta.
- La sensación real con los dedos y el tamaño cómodo de los controles en tu pantalla.
- Pantallas de 90/120 Hz: la física va a 60 Hz. Con el límite de FPS "Sin límite" puede notarse
  algo de tirón. Haría falta activar la interpolación de física y probarla en el móvil.

## Pendiente para tener un juego completo

- Niveles de verdad (ahora hay una sola sala de pruebas en geometría básica).
- Menú principal, pausa, progresión, puntuación.
- Modelos y animaciones de enemigos y armas (ahora son formas simples con avisos visuales).
- Sonido y música definitivos.
- Ajustar valores de armas, enemigos y movimiento tras probar en el móvil.
- Firmar el APK para publicar (ahora es una compilación de depuración).
