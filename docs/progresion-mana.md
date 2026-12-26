# Progresión, fase 2: Maná

El Maná es la única moneda de mejoras. Se suma en `Progression` (fase 1) y todavía no se puede gastar.

## Cambiar las cantidades

Todo está en `scripts/progression/mana_config.gd`. **Los valores son provisionales.**

| Tabla | Qué configura |
| --- | --- |
| `ENEMIES`, `BOSSES` | Maná de cada enemigo y jefe |
| `OBJECTS` | Maná de cada tipo de contenedor |
| `CONTAINERS` | En qué nivel, dónde y de qué tipo hay contenedores |
| `ENCOUNTERS` | Encuentros con recompensa adicional, una vez por partida |
| `TRAINING_GIVES_MANA` | Si se gana Maná fuera de la campaña (no desde la v0.41.0: decisión de Sergio). Sin él, Ceniza-4 no tiene contenedores |

## Cómo funciona

- `ManaDrops` (`scripts/game/mana_drops.gd`) escucha `Arena.enemy_killed`, la rotura de contenedores y
  `Campaign.encounter_cleared`. Cada enemigo u objeto queda marcado al soltar su Maná: no puede darlo dos veces.
- `ManaOrbs` (`mana_orbs.gd`) dibuja las partículas: saltan 0,3 s y vuelan en curva hacia donde esté el jugador.
  El Maná se suma al llegar. Verde, azul y rojo se alternan y valen lo mismo.
- `ManaContainer` (`mana_container.gd`) se rompe de un golpe. Usa el grupo `targets` de las dianas, que las armas ya
  comprueban en disparos, golpes cuerpo a cuerpo y explosiones; no se ha tocado ningún arma.
- `ManaCounter` (`scripts/ui/mana_counter.gd`) está arriba a la izquierda y se puede poner tal cual en los menús.

## Rendimiento

- Una llamada de dibujo para todas las partículas, sin física ni rayos, y sin coste cuando no hay ninguna.
- Tope de 70, 110 o 160 a la vez según "Efectos visuales". Si no caben, su valor se suma a las que ya vuelan.
- Con la reserva llena: unos 0,16 ms por fotograma en el ordenador de pruebas, sin gráficos. Falta medirlo en un móvil.
- Al salir del nivel o de la aplicación se cobra y se guarda lo que quede en el aire.

## Límites actuales

- Los contenedores solo están en la Fundición Ceniza-4: colocarlos en la campaña es de la fase 6.
- Las púas de las Hojas gemelas y el Tajo infernal de la Katana solo buscan enemigos y no rompen contenedores
  (tampoco derribaban las dianas).
- Al morir en la campaña, el encuentro se repite y sus enemigos vuelven a dar Maná. Se revisará en la fase 8.

## Pruebas

`tests/mana_test.tscn` (34 comprobaciones), añadida a la compilación automática. Capturas: `tests/capture_mana.tscn`.
