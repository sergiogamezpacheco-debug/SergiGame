# Zombis: cajas del ejército (v0.60.0)

Lo que obliga a salir de la casa. Los números están en `scripts/zombies/supplies/supply_config.gd` y **son provisionales**.

| Archivo | Qué hace |
|---|---|
| `supply_config.gd` | Cuántas por oleada, dónde caen, cuánto duran y qué llevan. |
| `supply_crate.gd` | La caja: paracaídas, golpe, humo y apertura con INTERACTUAR. |
| `supply_drops.gd` | Elige el sitio, las lanza, hace el ruido y reparte el contenido. |
| `supply_markers.gd` | Marca en pantalla con la distancia y el tiempo que queda. |

- Caen a entre 17 y 36 m de la casa, en sitios a los que se llega andando (se comprueba con el mapa de caminos), y van variando.
- Una por oleada hasta la quinta y dos desde la sexta. Se quedan 100 segundos.
- Llevan 40 de vida y la munición de las armas equipadas. **La munición todavía no es limitada**: eso es de la Fase 6.
- El golpe solo atrae a los zombis a menos de `ZombieRules.CRATE_NOISE_RADIUS` (25 m), durante unos segundos (`Zombie.lure`). No crea ninguno.

## Para la Fase 6

`SupplyConfig.CONTENTS` es una lista: botiquines, munición por arma u otros recursos se añaden ahí y en `SupplyDrops.give`. El
helicóptero solo tendría que llamar a `drop(sitio)`. Hoy la caja baja sola, sin helicóptero.

Pruebas: `tests/zombie_supplies_test.tscn`.
