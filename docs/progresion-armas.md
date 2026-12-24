# Progresión, fase 5: mejoras de armas

Cada arma tiene su propio árbol, se paga con Maná y se compra en ARMAS, pestaña MEJORAS del arma elegida.
**Todos los números son provisionales**: los efectos están en `scripts/progression/weapon_upgrade_config.gd` y los
precios se calculan en `weapon_price_config.gd` ([tabla completa](precios-armas.md)).

## Mejoras

| Arma | Daño | Velocidad | Recarga | Efectos | Especial (requisito) | Niveles | Maná |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Cañón voltaico | daño | - | batería | alcance del salto | cada salto conserva más daño (Samurái) | 14 | 2825 |
| Katana infernal | combo | entre golpes | Tajo infernal | estamina, rastro de fuego | daño del Tajo (Samurái) | 19 | 2900 |
| Lanzamisiles | explosión | - | misil | radio, aturdimiento | corrección del vuelo (Guardián) | 15 | 2800 |
| Minigun doble | bala | cadencia máxima | enfriamiento | fuego seguido | menos dispersión (Samurái) | 17 | 2250 |
| Burst Cola | bola | cadencia | depósito | capacidad, radio de la espuma | presión del reventón (Guardián) | 18 | 2410 |
| Matadora | proyectil, sierra | escopeta | arranque de la sierra | alcance de la sierra | mordiscos por segundo (Guardián) | 18 | 2650 |
| Infierno líquido | inicial | - | presión | duración, alcance | daño a blindados (Samurái) | 15 | 1800 |
| Hojas gemelas | tajo, púas | tajos | púas | alcance de las púas | amplitud del tajo (Guardián) | 19 | 2025 |
| Brazales Serpiente | mordisco | mordiscos | no tiene | robo de vida, veneno | duración del veneno (Guardián) | 16 | 2940 |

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

## Cadencia real (v0.32.2)

El combate se calcula 60 veces por segundo. Antes la espera entre ataques se redondeaba hacia arriba y muchos
niveles de cadencia no hacían nada. Ahora `Weapon.fire_interval()` parte de la espera real del arma sin mejoras
(que no cambia) y le aplica la mejora sin redondear; `WeaponController.cooldown` guarda el tiempo que sobra y lo
descuenta de la espera siguiente. En la Katana solo se acortan los golpes: el combo de cuatro y el descanso final
son los mismos.

| Ataques por segundo | Sin mejoras | Nivel 1 | Nivel 2 | Nivel 3 |
| --- | --- | --- | --- | --- |
| Minigun doble (a pleno giro) | 20,0 | 21,0 | 22,0 | 23,0 |
| Burst Cola | 7,5 | 7,9 | 8,25 | 8,6 |
| Hojas gemelas | 6,7 | 6,9 | 7,2 | 7,5 |
| Brazales Serpiente | 7,5 | 7,8 | 8,1 | 8,4 |
| Katana infernal (pasos por combo) | 61 | 59 | 57 | 55 |
| Matadora, escopeta | 1,25 | 1,31 | 1,37 | 1,44 |
| Matadora, motosierra | 12,0 | 13,8 | | |

La ficha del arma muestra la cadencia nominal (24 en la Minigun), algo mayor que la real.

## Robo de vida de los Brazales (v0.32.3)

El arma roba el 5 % del daño (antes, el 10 %) y Sed de sangre suma 1 punto por nivel: 5, 6, 7 y 8 %. El tope de 50 de
vida adicional es el mismo. Con el 10 % se sobrevivía sin esquivar y sin haber gastado Maná.
