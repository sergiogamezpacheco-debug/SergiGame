# Progresión, fase 3: árbol general de mejoras

Se compra en el menú: PERSONAJE Y ARSENAL > MEJORAS. La pantalla es provisional; la definitiva es de la fase 7.

## Cambiar las mejoras

Todo está en `scripts/progression/upgrade_config.gd`. **Los números son provisionales.**

| Tabla | Qué configura |
| --- | --- |
| `UPGRADES` | Nombre, categoría, precio de cada nivel, lo que sube, requisitos y parte del robot |
| `LIMITS` | Tope de cada estadística, se sumen las mejoras que se sumen |
| `ARMOR_MAX_SHARE` | Parte máxima de un golpe que puede quitar la armadura |
| `REFUND_SHARE` | Parte del Maná que devuelve el reinicio. **Sin decidir**: 0,5 es solo un valor de prueba |
| `TEST_MANA` | Botón "+500" para probar. A 0 desaparece |

El nivel máximo es el número de precios. Con uno solo, la mejora es única.

## El árbol

| Mejora | Niveles | Requisito |
| --- | --- | --- |
| Vida máxima | 5 | Ninguno |
| Armadura | 4 | Vida 1 |
| Reducción de daño | 3 | Armadura 2 **o** Vida 3 |
| Vida máxima avanzada | Única | Samurái y Vida 3 |
| Velocidad de movimiento | 4 | Ninguno |
| Velocidad de deslizamiento | 3 | Movimiento 1 |
| Velocidad de carrera por paredes | 3 | Movimiento 2 **o** Deslizamiento 1 |
| Velocidad de movimiento avanzada | Única | Guardián y (Deslizamiento 2 **o** Pared 2) |
| Daño cuerpo a cuerpo | 5 | Ninguno |
| Daño cuerpo a cuerpo avanzado | Única | Samurái, Cuerpo a cuerpo 3 y (Armadura 1 **o** Movimiento 2) |

Ninguna excluye a otra: se pueden tener todas en la misma partida.

**Solo preparado:** las tres de Energía (se ven, pero no se pueden comprar hasta que haya habilidades en la fase 4),
la categoría Sistemas especiales (vacía) y el requisito de secreto (ninguna mejora lo usa hasta la fase 6).

## Efectos en el jugador

`Player._apply_upgrades()` lee las estadísticas al empezar y al cambiar una mejora, nunca por fotograma.

- **Armadura:** resta una cantidad fija a cada golpe, hasta un 40 % de ese golpe.
- **Reducción de daño:** después, quita un porcentaje.
- **Movimiento:** multiplica los valores de Configuración, sin cambiarlos. Deslizamiento y pared suman m/s. La
  velocidad máxima del juego (45 m/s) sigue mandando.
- **Cuerpo a cuerpo:** todo golpe que pasa por `melee_sweep`, incluida la motosierra de la Matadora. No cambia los
  disparos, las púas de las Hojas gemelas ni el fuego y el Tajo infernal de la Katana.

## Compra, reinicio y guardado

- `Progression.buy_upgrade(id)` comprueba requisitos, nivel y Maná, y guarda el cobro y el nivel juntos.
- Se guarda lo que se pagó por cada mejora, así que el reinicio es correcto aunque luego cambien los precios.
- `Progression.reset_upgrades()` quita todas las mejoras generales y devuelve la parte configurada.

## Conexiones para otras fases

- Aspecto del robot: `Progression.visual_progress("arms" | "legs" | "chest" | "head" | "energy_fx")` da el avance de 0 a 1.
- Interfaz: `upgrade_state(id)` y `missing_requirements(id)`.
- Fase 4: poner precio y valor a las mejoras de Energía y quitar `"ready": false`.

## Pruebas

`tests/upgrades_test.tscn` (51 comprobaciones), añadida a la compilación automática.

En `levels_test` se corrigió la comprobación de enemigos clavados: miraba un solo instante y fallaba por azar
con el Ejecutor, también sin las mejoras. Ahora mira los 10 segundos completos.
