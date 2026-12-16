# Equilibrio de velocidad y movimiento de los enemigos (v0.12.0)

Objetivo: un combate frenético pero justo. No se ha tocado la vida ni el daño de ningún enemigo ni el movimiento del jugador. Todos los valores son provisionales y pendientes de probar en el móvil.

## Cambios comunes

- **Aceleración limitada.** Antes los enemigos cambiaban de dirección o se paraban de un fotograma a otro. Ahora, en campo abierto, aceleran y frenan con un límite propio de cada uno, así sus giros son fluidos y se pueden leer. Hay excepciones:
  - Las embestidas y saltos del Desgarrador salen de golpe, porque ya llevan su aviso antes.
  - El Ejecutor se planta en seco al apuntar.
  - Al rodear una pared u obstáculo maniobran sin suavizar. Con el suavizado se quedaban atascados yendo y viniendo junto a la rampa del foso y las barreras de la cinta (lo detectaron las pruebas del mapa).
- **No atraviesan al jugador** (antes solo chocaban con las paredes). Entre ellos no chocan: lo probé y en grupo se atascaban en la Fundición. Excepción: el salto del Desgarrador pasa por encima, para que se pueda esquivar deslizándose por debajo.
- **Puntería:** ningún enemigo apunta a donde vas a estar, solo a donde estás. Si te mueves, los disparos fallan. El láser del Ejecutor te sigue más despacio de lo que corres.
- **Velocidad:** correr (14–20 m/s) es más rápido que cualquier enemigo persiguiéndote.

## Por enemigo

| Enemigo | Antes | Ahora |
|---|---|---|
| Condenado mecánico | 6,5 m/s; cambiaba de lado cada 1,2–2,4 s; aviso de 0,45 s antes de la ráfaga | 5,5 m/s, aceleración 30 m/s²; cambia de lado cada 2,5–4 s; aviso de 0,55 s (el cañón se pone al rojo) |
| Desgarrador | 15 m/s; embestida a 30 m/s; aviso 0,5 s; pausa 0,7 s tras el zarpazo y 1,4 s tras atacar | 11 m/s, aceleración 60 m/s²; embestida a 25 m/s; salto a 20 m/s; aviso de 0,65 s (embestida y salto) y 0,4 s (zarpazo); pausa de 1 s tras el zarpazo y 1,9 s tras atacar |
| Calavera voladora | 7 m/s; invertía el giro a menudo; subía y bajaba a 5 m/s | 6,5 m/s, aceleración 10 m/s² (vuela en curvas suaves); invierte el giro la mitad de veces; sube y baja a 3,5 m/s como máximo |
| Verdugo blindado | 2,8 m/s | Igual de lento, pero arranca y frena despacio (12 m/s²), como algo muy pesado. Su daño y sus avisos (anillo rojo, carga de la ráfaga) no cambian |
| Ejecutor infernal | 8 m/s; a veces elegía sitios de tiro en plataformas a las que no podía subir | 7 m/s, aceleración 35 m/s². Solo elige sitios a su altura; si aun así no llega, viene a buscarte en vez de dar vueltas |

## Pruebas realizadas (PC, sin pantalla)

- `enemies_test`: 59/59 (en 8 ejecuciones seguidas), con 7 pruebas nuevas:
  - Un Desgarrador persiguiendo no atraviesa al jugador (se queda a 1,2 m).
  - Cada uno de los 5 cambia de dirección sin saltos de velocidad mientras el jugador se mueve de lado a lado.
  - Correr es más rápido que cualquiera de ellos.
- También pasan las pruebas anteriores: esquivar la embestida saltando, esquivar el salto deslizándote, esquivar la ráfaga del Verdugo y el disparo del Ejecutor corriendo, etc.
- Resto: controles 134/134, armas 75/75, menú 80/80 y mapa 19/19 (en 6 ejecuciones seguidas: ningún enemigo se atasca).

## No probado

- **No lo he podido probar en Android.** Si es "justo y divertido" solo lo puedes decir tú jugando. Dime qué enemigo sigue siendo demasiado rápido o demasiado fácil y lo ajusto.
