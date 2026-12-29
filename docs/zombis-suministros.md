# Zombis: suministros, munición y botiquines (cajas en v0.60.0; Fase 6 en v0.62.0)

Lo que obliga a salir de la casa. Los números están en `scripts/zombies/supplies/ammo_config.gd` y `supply_config.gd`, y **son
provisionales**. La campaña no usa nada de esto.

| Archivo | Qué hace |
|---|---|
| `ammo_config.gd` | Tipo de munición, reserva inicial, máximo y paquete de cada arma. |
| `supply_config.gd` | Cajas, helicóptero, botiquines, chapas y puntos del mapa. |
| `field_kit.gd` | Lo que lleva un jugador: reservas por arma, botiquines y chapas. Uno por jugador. |
| `shared_loot.gd` | Lo que hay dentro de una caja o un punto. Se descuenta al coger, así que no se duplica. |
| `supply_helicopter.gd` | El helicóptero: llega, suelta las cajas y se va. Sin colisión; no se le puede hacer daño. |
| `supply_crate.gd`, `supply_drops.gd` | La caja, y quien elige el sitio, el contenido y el ruido. |
| `map_pickup.gd`, `loot_mesh.gd` | Botiquines y latas de munición repartidos por el mapa, y sus modelos. |
| `medkit_hands.gd`, `medkit_button.gd`, `kit_hud.gd` | Animación de curarse, su botón y los avisos. |
| `supply_markers.gd` | Marca en pantalla con la distancia y el tiempo que queda. |

## Munición

- `Weapon.stock` es la reserva. Con `uses_stock` en falso (campaña, EXPLORAR) el arma se comporta como siempre.
- Cada arma lleva la suya. El tipo solo decide qué paquetes le valen. Un paquete da más o menos el mismo daño en todas.
- Katana, Hojas gemelas, Brazales y la motosierra de la Matadora no gastan: nunca se queda uno sin defensa.
- En partida se empieza con la reserva inicial. En PROBAR ZOMBIS, con todo lleno.

## Cajas y helicóptero

- Una por oleada hasta la quinta y dos desde la sexta. Caen a entre 17 y 36 m de la casa, en sitios a los que se llega andando.
- El helicóptero llega desde una dirección distinta cada vez. De noche lleva un foco encendido.
- Cuatro clases de caja: de munición, médica, de ingenieros y variada. Se quedan 100 segundos; abiertas, 45 mientras quede algo.
- El golpe atrae a los zombis a menos de `ZombieRules.CRATE_NOISE_RADIUS` (25 m) durante 11 segundos. No crea ninguno. La mitad de
  los que ya persiguen a alguien lo dejan para ir a mirar, salvo que lo tengan a menos de 9 m.

## Botiquines y chapas

- Botiquín: 50 de vida, 1,7 segundos, tres como máximo. Si un golpe lo corta antes de hacer efecto, no se gasta. No reanima a nadie.
- Chapa: el siguiente tablón que se clava sale reforzado.

## Para el multijugador

Cada jugador tiene su `FieldKit`, y lo compartido es `SharedLoot`: quien coge primero se lo lleva. Está probado con cuatro jugadores
simulados. **No hay red todavía.**

Pruebas: `tests/zombie_supplies_test.tscn`. Capturas: `tests/capture_supplies.tscn`.
