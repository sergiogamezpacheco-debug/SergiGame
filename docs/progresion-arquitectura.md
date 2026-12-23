# Progresión, fase 1: arquitectura

Estructura interna. No hay todavía mejoras, habilidades, precios ni cantidades: el juego se comporta igual que antes.

## Piezas

| Archivo | Qué hace |
| --- | --- |
| `scripts/progression/progression.gd` | Autoload `Progression`: el único punto de entrada para los demás sistemas. Avisa con señales y no tiene `_process` |
| `scripts/progression/progression_data.gd` | Forma de los datos guardados, limpieza al cargar y conversión de versiones antiguas |
| `scripts/progression/progression_catalog.gd` | Definiciones de mejoras generales y de armas (vacío hasta las fases 3 y 5) |
| `scripts/settings.gd` | Sigue siendo quien guarda. Ahora incluye la clave `progression` y escribe de forma segura |

Dependencias en un solo sentido: enemigos, mapas, armas e interfaz llaman a `Progression`, y esta usa `Settings`.
`Settings` no conoce `Progression`.

## Cómo se conecta cada sistema

| Sistema | Llamada | Fase |
| --- | --- | --- |
| Enemigos y objetos | `add_mana(cantidad)` | 2 |
| Jefes y encuentros | `claim_reward(id, {"mana", "collectibles", "visuals"})`, una sola vez por partida | 2 y 6 |
| Exploración | `unlock("secrets", id)`, `unlock("collectibles", id)`, `unlock("visuals", id)` | 6 |
| Estadísticas del jugador | `stat("health_max", valor_base)` al empezar y con la señal `upgrades_changed` | 3 |
| Habilidades | `use_energy`, `add_energy`, `equip_active`, `equip_passive` | 4 |
| Armas | `weapon_stat(arma, variable, valor_base)`, `weapon_upgrade_level` | 5 |
| Interfaz | Las consultas anteriores, `list(tipo)` y las señales `mana_changed`, `energy_changed`, `upgrades_changed`, `abilities_changed`, `unlocked`, `game_reset` | 7 |
| Regiones y poscampaña | `level_done(nivel)`, `campaign_done()` | 3 y 6 |

Añadir una mejora es una línea en el catálogo; añadir un dato guardado, una línea en `blank()` y otra en `clean()`.

## Guardado

- Un solo archivo, `user://settings.cfg`, para configuración, campaña y progresión.
- Se escribe en un temporal y luego se cambia el nombre, con copia anterior (`.bak`). Si el archivo está dañado, se usa la copia.
- Las compras, desbloqueos y recompensas se guardan al final del fotograma. El Maná y la energía, como mucho cada 2 segundos:
  un cierre forzado puede perder hasta 2 segundos de Maná recogido. Pausar o salir guarda siempre.
- La marca "recompensa entregada" y su contenido van en la misma escritura.
- `new_game()` borra progresión, campaña, jefes y récords en una sola escritura, y conserva configuración y equipamiento.
- Los guardados anteriores conservan su campaña y sus armas, y empiezan con la progresión vacía.

## Pendiente

- `new_game()` no tiene botón: no hay "Partida nueva" en el menú, que no se toca en esta fase.
- `Player.HEALTH_MAX` es una constante usada por el jugador, el HUD y las pruebas. La fase 3 tendrá que pasarla a variable.
- El Maná gastado en cada mejora, necesario para la devolución parcial, se añadirá con las compras (fase 3).
- La energía máxima no tiene valor: hasta la fase 4 es 0 y no se puede usar.

## Pruebas

`tests/progression_test.tscn` (27 comprobaciones), añadida a la compilación automática.
