# Menús de la progresión (fase 7)

La interfaz solo lee y llama a los sistemas de las fases 1 a 6. No tiene datos, precios ni guardado propios.

## Dónde está cada cosa

| Pantalla | Archivo | Qué usa |
| --- | --- | --- |
| Portada: CONTINUAR, NUEVA PARTIDA, MEJORAS, ARMAMENTO, COLECCIÓN, OPCIONES | `scripts/menu/main_menu.gd` | `Campaign.LEVEL_ORDER`, `Progression.new_game()` |
| Debajo, más pequeños: ELEGIR NIVEL (con las zonas de pruebas), PERSONAJE y SALIR | `main_menu.gd` | lo de antes |
| Mejoras, en lista por categorías y en árbol | `upgrades_screen.gd`, `upgrade_tree.gd`, `upgrade_text.gd` | `Progression.buy_upgrade`, `upgrade_state` |
| Habilidades | `abilities_screen.gd`, `ability_text.gd` | `equip_active`, `equip_passive` |
| Armamento | `weapon_upgrades_view.gd` | `buy_weapon_upgrade`, `WeaponLooks.stage_of` |
| Colección: armas, jefes, coleccionables, secretos y robot | `collection_screen.gd` | `Progression.collection()`, `RewardConfig` |
| Ventanas de confirmación | `confirm_dialog.gd` | — |

- **Continuar** abre el primer nivel de la campaña sin completar; con todos hechos, el último jugado.
- **Nueva partida** avisa de lo que se pierde. Conserva opciones, controles y armas equipadas.
- El **contador de Maná** está arriba a la derecha en todas las pantallas menos opciones y salir. En partida
  sigue el de la fase 2, con su "+N".
- El **cambio** de cada mejora ("Vida máxima: 130 → 145") se calcula con las fórmulas del juego y un nivel más.
- **Confirmaciones:** nueva partida, reiniciar el árbol, restablecer la configuración y compras desde
  `UpgradeConfig.CONFIRM_FROM` (300 de Maná, provisional; solo es un aviso, no cambia precios).
- El **aspecto de las armas** no se compra: la pantalla dice en qué nivel llega cada uno.

## Modificaciones visuales del robot

No hay ninguna definida. Está preparado lo que falta para usarlas: se añaden en `RewardConfig.VISUALS` como
`{id: {"name": nombre, "part": parte}}`, con una de las partes de `UpgradeConfig.VISUAL_PARTS`. La pantalla las lista,
las equipa (`Progression.equip_visual`) y se guardan (`visuals_on`). Falta que el modelo del robot cambie al equiparlas.

## Pruebas

- `tests/progression_menus_test.tscn`: pulsa los botones de todas las pantallas, en cinco tamaños.
- `tests/capture_progression_menus.tscn`: capturas de cada pantalla.
