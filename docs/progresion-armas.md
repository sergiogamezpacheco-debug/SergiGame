# Progresión, fase 5: mejoras de armas

Cada arma tiene su propio árbol, se paga con Maná y se compra en ARMAS, pestaña MEJORAS del arma elegida.
**Todos los números son provisionales**: los efectos están en `scripts/progression/weapon_upgrade_config.gd` y los
precios se calculan en `weapon_price_config.gd` ([tabla completa](precios-armas.md)).

## Mejoras

| Arma | Daño | Velocidad | Recarga | Efectos | Especial (requisito) | Niveles | Maná |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Cañón voltaico | daño | - | batería | alcance del salto | cada salto conserva más daño (Samurái) | 14 | 3095 |
| Katana infernal | combo | entre golpes | Tajo infernal | estamina, rastro de fuego | daño del Tajo (Samurái) | 19 | 3655 |
| Lanzamisiles | explosión | - | misil | radio, aturdimiento | corrección del vuelo (Guardián) | 15 | 3150 |
| Minigun doble | bala | cadencia máxima | enfriamiento | fuego seguido | menos dispersión (Samurái) | 17 | 3160 |
| Burst Cola | bola | cadencia | depósito | capacidad, radio de la espuma | presión del reventón (Guardián) | 18 | 2925 |
| Matadora | proyectil, sierra | escopeta | arranque de la sierra | alcance de la sierra | mordiscos por segundo (Guardián) | 18 | 2775 |
| Infierno líquido | inicial | - | presión | duración, alcance | daño a blindados (Samurái) | 15 | 2640 |
| Hojas gemelas | tajo, púas | tajos | púas | alcance de las púas | amplitud del tajo (Guardián) | 19 | 2725 |
| Brazales Serpiente | mordisco | mordiscos | no tiene | robo de vida, veneno | duración del veneno (Guardián) | 16 | 3460 |

El nivel del arma es 1 más los niveles comprados. Una arma bloqueada en la campaña también se puede mejorar.
Se ajustan solo variables que el arma ya tenía: ninguna mejora añade ataques. Se conservan el combo de cuatro golpes,
los 8 proyectiles, el tope de la cadena, el sobrecalentamiento y el tope de vida adicional.

## Cómo funciona

- `Weapon.apply_upgrades()` parte siempre del valor original, así que no se acumula. Se llama al crear el arma y
  cuando cambian las mejoras. Lo que sale de otra variable (`energy_regen`, `fire_rate`...) va en `_derive()`.
- `Progression`: `buy_weapon_upgrade`, `weapon_upgrade_state`, `missing_weapon_requirements`, `weapon_level`,
  `weapon_stat`. Las reglas de compra son las mismas funciones que las del árbol general.
- Requisitos: mejoras de la misma arma, jefe, nivel del arma (`weapon_level`) y secreto (preparado; ninguno definido).
- `MAX_RATIO` y `MIN_RATIO`: ninguna variable pasa de 1,6 veces ni baja de 0,6 veces la original.
- Guardado: `weapon_upgrades` y `weapon_spent` (Maná pagado, por si más adelante se quiere devolver).
- "REINICIAR" del árbol general no toca las armas.

## Aspecto

`scripts/weapons/weapon_looks.gd` añade piezas pequeñas encima del modelo original, en su color. Llegan solas al
comprar: líneas luminosas con la primera compra, refuerzos metálicos con la mitad de los niveles y energía girando con
el 90 %. El brillo sube con cada nivel y al disparar.

## Equilibrio pendiente

- Completar todo cuesta 27 585 Maná en armas y 16 110 en el árbol general. Los enemigos de la campaña actual dan unos
  3 400 en una pasada (Japón 2 y casi todo México 3 siguen sin enemigos): hay que subir ingresos o bajar precios.
- Con todo comprado, el daño medido en unos segundos de ataque sube entre un 18 % (Lanzamisiles) y un 57 % (Katana).
  No incluye la recarga más corta: en Cañón, Lanzamisiles e Infierno el total a la larga es mayor.
- Katana, Hojas, Brazales y la sierra suman además el daño cuerpo a cuerpo del árbol general (hasta +70 %).

## Pruebas

`tests/weapon_upgrades_test.tscn` (83 comprobaciones), añadida a la compilación automática.
Capturas: `tests/capture_weapon_upgrades.tscn`.
