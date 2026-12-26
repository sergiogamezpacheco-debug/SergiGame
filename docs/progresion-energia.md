# Rama Energía del árbol

Once mejoras en tres subdivisiones. **Valores y precios provisionales**, a la espera de que Sergio los apruebe.

| Mejora | Identificador | Por nivel | Niveles | Precios | Requisitos |
| --- | --- | --- | --- | --- | --- |
| **Capacidad** | | | | | |
| Reservorio ampliado | `energy_max` | +20 de energía máxima | 3 | 150, 260, 420 | Ninguno |
| Núcleo reforzado | `energy_core` | +1 uso guardado en cada habilidad activa | 1 | 600 | Reservorio 3 |
| Reserva de emergencia | `energy_reserve` | Conserva 5 al quedarse sin energía | 2 | 120, 200 | Reservorio 1 |
| **Recuperación** | | | | | |
| Regeneración acelerada | `energy_regen` | +15 % | 3 | 200, 340, 540 | Reservorio 1 |
| Absorción energética | `energy_pickup` | +10 % de las partículas | 3 | 100, 170, 280 | Ninguno |
| Conversión de combate | `energy_on_kill` | +1 por enemigo | 2 | 180, 320 | Daño cuerpo a cuerpo 1, y Regeneración 2 o Absorción 2 |
| Reciclaje energético | `energy_recycle` | +2 por tres bajas seguidas | 2 | 250, 400 | Conversión 1 |
| **Potencia** | | | | | |
| Amplificación | `ability_power` | +8 % | 3 | 250, 420, 650 | Reservorio 1 |
| Eficiencia energética | `ability_saving` | -4 % de coste | 3 | 170, 290, 460 | Amplificación 1 |
| Reutilización optimizada | `ability_haste` | -5 % de espera | 3 | 170, 290, 460 | Amplificación 1 |
| Sobrecarga | `ability_overload` | +25 % de potencia por +50 % de energía | 1 | 800 | Eficiencia 2 y Reutilización 1 |

`energy_max`, `energy_regen` y `ability_power` ya existían (fase 3): solo cambian de nombre, y las partidas conservan
sus niveles.

## Frenos (`AbilityConfig`)

- **Núcleo:** las cargas de la barra son solo divisiones de la energía total, así que no se pueden subir aparte. Lo que
  sube son los usos guardados de cada habilidad. Cada uso sigue costando su energía.
- **Reserva:** nunca más de la mitad de lo que cuesta la habilidad equipada más barata, y una vez cada 20 s.
- **Reciclaje:** la racha se pierde si pasan más de 4 s entre dos bajas.
- **Conversión y Reciclaje juntos:** como mucho 8 de energía cada 10 s.
- **Sobrecarga:** sale sola si la barra está al 95 % o más, así no hace falta otro control. El botón lo avisa con un aro
  amarillo y enseña el coste mayor. Una vez cada 20 s, y no se gasta en curar una herida pequeña.
- **Topes** de `BOUNDS`: potencia, como mucho el doble; coste y espera, como poco la mitad.

## Código

- Valores: `UpgradeConfig.UPGRADES`, `LIMITS` y `GROUPS` (subdivisiones). Frenos: `AbilityConfig`.
- Efectos en la partida: `scripts/game/ability_runner.gd`. Potencia, coste y espera: `Progression.ability_value()`.
- Pruebas: `tests/energy_test.tscn`.
