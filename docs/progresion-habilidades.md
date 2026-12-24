# Progresión, fase 4: energía y habilidades

El sistema está completo, pero **el juego todavía no tiene habilidades definitivas**: las decide Sergio. Para poder
probarlo hay cinco de prueba, que solo existen en los APK de prueba (compilación de depuración).

## Dónde se cambia todo

`scripts/progression/ability_config.gd`. **Los números son provisionales.**

| Tabla o valor | Qué configura |
| --- | --- |
| `ENERGY_MAX`, `ENERGY_START` | Energía sin mejoras y con la que se empieza cada nivel |
| `ENERGY_REGEN`, `ENERGY_REGEN_DELAY` | Regeneración por segundo y espera después de gastar |
| `ENERGY_CHARGE` | Tamaño de cada carga de la barra |
| `DROPS`, `DROP_DEFAULT` | Energía en partículas de cada enemigo |
| `PASSIVE_LIMIT` | Pasivas equipables a la vez (0 = sin tope). **Sin decidir** |
| `BOUNDS` | Hasta dónde pueden llegar las mejoras de una habilidad |
| `ABILITIES` | Las habilidades del juego (vacía) |
| `TEST_ABILITIES`, `TEST_UPGRADES` | Las de prueba y sus mejoras del árbol |

## Añadir una habilidad

1. Una entrada en `ABILITIES` (los campos se explican al principio del archivo).
2. En `UpgradeConfig.UPGRADES`, categoría `abilities`, una mejora con `"unlocks": id`. Su precio es el de la habilidad y su
   `requires`, los requisitos: mejoras, jefe y secreto, combinables.
3. Opcional: mejoras con `"ability": id` y `"stat"` `power`, `cost`, `cooldown`, `duration` o `radius`.
4. Si hace algo nuevo, una rama en `AbilityRunner._apply()`. Ya existen curar, daño alrededor y cambiar una estadística
   durante un tiempo.

## Cómo funciona

| Archivo | Qué hace |
| --- | --- |
| `scripts/progression/progression.gd` | Energía, desbloqueo, equipamiento, valores con mejoras y efecto de las pasivas |
| `scripts/game/ability_runner.gd` | En la partida: uso, reutilización, regeneración y efectos |
| `scripts/game/energy_orbs.gd` | Partículas de energía, con el mismo vuelo que las de Maná |
| `scripts/ui/ability_button.gd`, `energy_bar.gd` | Los dos botones y la barra |
| `scripts/menu/abilities_screen.gd`, `ability_text.gd` | Pestaña HABILIDADES del menú |

- **Activas:** dos espacios. Se eligen en el menú; con una misión en marcha no se pueden cambiar.
- **Usos guardados** (`charges`): con más de uno se puede repetir sin esperar a que termine la reutilización, si queda energía.
- **Pasivas:** cambian una estadística, dentro del mismo tope que las mejoras (`UpgradeConfig.LIMITS`).
- **Efectos temporales:** van por encima de ese tope, para que se noten siempre. Terminan al morir o salir.
- **Energía:** no se guarda; cada nivel empieza con ella llena. Al morir se conserva la que quede.
- **Reinicio del árbol:** quita y desequipa las habilidades compradas en él. La ventana lo avisa.
- **Guardado:** las compradas salen de los niveles del árbol, así que no hay dos copias del mismo dato.

## Rendimiento

- Sin habilidades activas equipadas no hay barra, partículas ni cálculos por fotograma.
- Las estadísticas se leen al empezar y al cambiar algo. Los botones y la barra solo se redibujan si cambian.
- Las partículas de energía son otra llamada de dibujo, con un tope del 30 % de las de Maná.

## Pruebas

`tests/abilities_test.tscn` (67 comprobaciones), añadida a la compilación automática. Capturas: `tests/capture_abilities.tscn`.
