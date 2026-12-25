# Progresión, fase 6: recompensas de jefes y exploración

Todo lo que se puede cambiar está en `scripts/progression/reward_config.gd`. Las cantidades y los
coleccionables son provisionales.

## Jefes

- La primera victoria en la campaña registra la derrota, desbloquea el arma exclusiva y entrega las recompensas
  secundarias (`reward`: Maná, coleccionables, objetos especiales, modificaciones visuales). Va todo en una escritura inmediata.
- Los jefes llaman a `Progression.defeat_boss(id)` al morir. Las zonas de pruebas no dan nada.
- El Maná que suelta un jefe al morir es el de la fase 2 y no ha cambiado.

| Jefe | Arma | Estado |
| --- | --- | --- |
| Samurái Infernal | Katana infernal | Funciona |
| Guardián Serpentino | Brazales Serpiente | Funciona |
| Grandullón | Minigun doble | Preparado (`pending`): el jefe está al final del nivel 3 (v0.36.0), pero la Minigun sigue disponible hasta que Sergio decida |

Ningún jefe tiene todavía recompensas secundarias.

**Activar el Grandullón:** quitar `pending` y llamar a `Progression.defeat_boss("grandullon")` cuando muera. Desde ese
momento la Minigun queda bloqueada en la campaña hasta vencerlo, también en partidas ya empezadas.

## Secretos

Dos por nivel (18), en rutas alternativas que ya existían. `SecretSpots` los coloca encima del mapa al cargarlo.

- Uno de zona, con una reliquia (coleccionable). Se descubre al entrar.
- Un contenedor destructible con 30 de Maná, lo mismo que un contenedor grande.

Un secreto descubierto no se vuelve a crear. En total suman 270 de Maná, una sola vez por partida.

**Añadir un secreto:** una línea en `RewardConfig.secrets` con `id`, `name`, `kind`, `pos`, `route` y `reward`. Los `id` se guardan: no se cambian.

## Colección (para la fase 7)

`Progression.collection()` devuelve jefes, armas, coleccionables, objetos especiales, secretos y modificaciones
visuales, cada uno con si se tiene o no. Los nombres están en `RewardConfig`.
La señal `reward_granted` avisa de cada recompensa; `RewardNotice` la enseña en la partida.

## Pruebas

- `tests/rewards_test.tscn`: jefes, repetición, zonas de pruebas, secretos, guardado y partida nueva.
- `tests/levels_test.tscn`: recorre las rutas y comprueba que cada secreto se alcanza y que ninguno está en el camino principal.
