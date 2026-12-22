# Los cinco enemigos (v0.24.0)

Mismos modelos de siempre, con funciones, estadísticas y comportamientos nuevos pedidos por Sergio.
En el código conservan su nombre interno, para no tocar los niveles.

| Enemigo | Modelo (nombre interno) | Vida | Velocidad | Ataque |
|---|---|---|---|---|
| Soldado humanoide | Condenado (`condenado`) | 100 | 4 m/s | Ráfaga de 5 (5 de daño), 1,5 s entre ráfagas, disparando en movimiento |
| Cazador infernal | Desgarrador (`desgarrador`) | 40 | 8 m/s | Se agacha 0,7 s y salta a tu posición prevista (20); si falla, 1,2 s aturdido |
| Blindado pesado | Verdugo (`verdugo`) | 500 | 2 m/s | Minigun en los hombros: 0,9 s de aviso, 3 s a 8 balas/s (5), 2 s de recuperación |
| Francotirador infernal | Ejecutor (`ejecutor`) | 100 | 1,5 m/s | Línea roja 1,2 s (los últimos 0,35 s fija y parpadeando), 35 de daño, 2,5 s de recarga |
| Dron de apoyo infernal | Calavera (`calavera`) | 40 | 4 m/s | Ráfaga de 3 (5) y mejora del 20 % a un aliado a menos de 12 m |

Decisiones no indicadas en el encargo:

- El Blindado conserva su blindaje: el cuerpo recibe el 35 % del daño y el núcleo del pecho x2,5.
- La mejora del Dron acelera cadencia y recargas, y mejora la puntería, pero no acorta los avisos.
  Prefiere Blindado, Francotirador, Soldado y Cazador, por ese orden. Dos drones no repiten aliado.
- Se retiran la embestida y el zarpazo del Cazador, el golpe de área y los proyectiles explosivos del
  Blindado y la bola de fuego del Dron.
- Se apartan entre sí al juntarse, pero no chocan (se atascarían en los pasillos).

La SALA DE PRUEBAS los saca de uno en uno, luego por parejas y al final juntos (`Arena.TRIAL_WAVES`).
Pruebas: `tests/enemies_test.tscn`. Los valores están en las constantes del principio de cada archivo.
Sin medir en un móvil.
