# Precios de las mejoras de armas

Los calcula `scripts/progression/weapon_price_config.gd`. **Son provisionales**: esta tabla es una copia para revisarlos.

`precio = base de la categoría × potencia × impacto × arma × 1,25 ^ nivel`, redondeado a 5.

- **Base:** daño 100, cadencia 120, recarga 100, efectos 180, especiales 300. La base visual (80) está configurada sin uso:
  el aspecto cambia solo con el nivel del arma y no hay mejoras visuales que comprar.
- **Potencia:** lo que gana un nivel sobre el valor original, comparado con un 6 %. Si se cambia una mejora, su precio cambia solo.
- **Impacto:** cuánto se nota en combate (1 = como el daño del ataque principal).
- **Arma:** cuánto rinde esa mejora en ella. Impacto y arma son estimaciones, no medidas de partidas reales.

Total: 27585 Maná. La campaña actual da unos 3 400 por pasada, unas tres o cuatro mejoras básicas por nivel con enemigos, o un arma completa en toda la campaña.

## Cañón voltaico (3095 Maná)

Factor del arma: un disparo alcanza a todo un grupo.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Descarga más potente | Daño | 1 | 110 | Sube todo el daño del ataque principal |
| Descarga más potente | Daño | 2 | 140 | Un 25 % más que el nivel anterior |
| Descarga más potente | Daño | 3 | 170 | Un 25 % más que el nivel anterior |
| Descarga más potente | Daño | 4 | 215 | Un 25 % más que el nivel anterior |
| Descarga más potente | Daño | 5 | 270 | Un 25 % más que el nivel anterior |
| Batería rápida | Recarga y reutilización | 1 | 150 | Decide cada cuánto se dispara |
| Batería rápida | Recarga y reutilización | 2 | 185 | Un 25 % más que el nivel anterior |
| Batería rápida | Recarga y reutilización | 3 | 230 | Un 25 % más que el nivel anterior |
| Batería rápida | Recarga y reutilización | 4 | 290 | Un 25 % más que el nivel anterior |
| Salto largo | Efectos del arma | 1 | 210 | Solo cuenta con varios enemigos separados |
| Salto largo | Efectos del arma | 2 | 265 | Un 25 % más que el nivel anterior |
| Salto largo | Efectos del arma | 3 | 330 | Un 25 % más que el nivel anterior |
| Cadena estable | Modificaciones especiales | 1 | 530 | Mucho más daño a los grupos |

## Katana infernal (3655 Maná)

Factor del arma: el mayor daño continuo de cerca.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Filo candente | Daño | 1 | 115 | Sube todo el daño del ataque principal |
| Filo candente | Daño | 2 | 145 | Un 25 % más que el nivel anterior |
| Filo candente | Daño | 3 | 180 | Un 25 % más que el nivel anterior |
| Filo candente | Daño | 4 | 225 | Un 25 % más que el nivel anterior |
| Filo candente | Daño | 5 | 280 | Un 25 % más que el nivel anterior |
| Combo rápido | Velocidad de ataque | 1 | 140 | Acelera el combo entero |
| Combo rápido | Velocidad de ataque | 2 | 180 | Un 25 % más que el nivel anterior |
| Combo rápido | Velocidad de ataque | 3 | 220 | Un 25 % más que el nivel anterior |
| Tajo frecuente | Recarga y reutilización | 1 | 110 | Solo el ataque especial |
| Tajo frecuente | Recarga y reutilización | 2 | 140 | Un 25 % más que el nivel anterior |
| Tajo frecuente | Recarga y reutilización | 3 | 175 | Un 25 % más que el nivel anterior |
| Golpes ligeros | Efectos del arma | 1 | 160 | Permite combos más largos |
| Golpes ligeros | Efectos del arma | 2 | 205 | Un 25 % más que el nivel anterior |
| Golpes ligeros | Efectos del arma | 3 | 255 | Un 25 % más que el nivel anterior |
| Rastro ardiente | Efectos del arma | 1 | 150 | Añade muy poco daño por golpe |
| Rastro ardiente | Efectos del arma | 2 | 190 | Un 25 % más que el nivel anterior |
| Rastro ardiente | Efectos del arma | 3 | 235 | Un 25 % más que el nivel anterior |
| Tajo del Samurái | Modificaciones especiales | 1 | 550 | Gran golpe, pero con espera |

## Lanzamisiles (3150 Maná)

Factor del arma: daño muy alto en área.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Carga explosiva | Daño | 1 | 110 | Sube todo el daño del ataque principal |
| Carga explosiva | Daño | 2 | 140 | Un 25 % más que el nivel anterior |
| Carga explosiva | Daño | 3 | 170 | Un 25 % más que el nivel anterior |
| Carga explosiva | Daño | 4 | 215 | Un 25 % más que el nivel anterior |
| Cargador hidráulico | Recarga y reutilización | 1 | 150 | Decide cada cuánto se dispara |
| Cargador hidráulico | Recarga y reutilización | 2 | 185 | Un 25 % más que el nivel anterior |
| Cargador hidráulico | Recarga y reutilización | 3 | 230 | Un 25 % más que el nivel anterior |
| Cargador hidráulico | Recarga y reutilización | 4 | 290 | Un 25 % más que el nivel anterior |
| Onda expansiva | Efectos del arma | 1 | 210 | Alcanza a más enemigos |
| Onda expansiva | Efectos del arma | 2 | 260 | Un 25 % más que el nivel anterior |
| Onda expansiva | Efectos del arma | 3 | 325 | Un 25 % más que el nivel anterior |
| Impacto aturdidor | Efectos del arma | 1 | 185 | Da tiempo, no daño |
| Impacto aturdidor | Efectos del arma | 2 | 235 | Un 25 % más que el nivel anterior |
| Corrección afinada | Modificaciones especiales | 1 | 445 | Ayuda a acertar, no sube el daño |

## Minigun doble (3160 Maná)

Factor del arma: mucho daño continuo a distancia.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Munición perforada | Daño | 1 | 110 | Sube todo el daño del ataque principal |
| Munición perforada | Daño | 2 | 140 | Un 25 % más que el nivel anterior |
| Munición perforada | Daño | 3 | 170 | Un 25 % más que el nivel anterior |
| Munición perforada | Daño | 4 | 215 | Un 25 % más que el nivel anterior |
| Munición perforada | Daño | 5 | 270 | Un 25 % más que el nivel anterior |
| Motor de giro | Velocidad de ataque | 1 | 120 | Más balas, pero se calienta igual |
| Motor de giro | Velocidad de ataque | 2 | 150 | Un 25 % más que el nivel anterior |
| Motor de giro | Velocidad de ataque | 3 | 190 | Un 25 % más que el nivel anterior |
| Refrigeración | Recarga y reutilización | 1 | 110 | Solo cuenta al dejar de disparar |
| Refrigeración | Recarga y reutilización | 2 | 140 | Un 25 % más que el nivel anterior |
| Refrigeración | Recarga y reutilización | 3 | 175 | Un 25 % más que el nivel anterior |
| Refrigeración | Recarga y reutilización | 4 | 215 | Un 25 % más que el nivel anterior |
| Cañones resistentes | Efectos del arma | 1 | 180 | Alarga la ráfaga |
| Cañones resistentes | Efectos del arma | 2 | 225 | Un 25 % más que el nivel anterior |
| Cañones resistentes | Efectos del arma | 3 | 280 | Un 25 % más que el nivel anterior |
| Cañones ajustados | Modificaciones especiales | 1 | 470 | Más balas aciertan de lejos |

## Burst Cola (2925 Maná)

Factor del arma: daño directo bajo.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Refresco concentrado | Daño | 1 | 105 | Sube todo el daño del ataque principal |
| Refresco concentrado | Daño | 2 | 130 | Un 25 % más que el nivel anterior |
| Refresco concentrado | Daño | 3 | 160 | Un 25 % más que el nivel anterior |
| Refresco concentrado | Daño | 4 | 200 | Un 25 % más que el nivel anterior |
| Grifo abierto | Velocidad de ataque | 1 | 95 | Más bolas, pero vacía antes el depósito |
| Grifo abierto | Velocidad de ataque | 2 | 115 | Un 25 % más que el nivel anterior |
| Grifo abierto | Velocidad de ataque | 3 | 145 | Un 25 % más que el nivel anterior |
| Gas a presión | Recarga y reutilización | 1 | 90 | Solo cuenta al vaciar el depósito |
| Gas a presión | Recarga y reutilización | 2 | 115 | Un 25 % más que el nivel anterior |
| Gas a presión | Recarga y reutilización | 3 | 145 | Un 25 % más que el nivel anterior |
| Depósito grande | Efectos del arma | 1 | 130 | Alarga la ráfaga |
| Depósito grande | Efectos del arma | 2 | 165 | Un 25 % más que el nivel anterior |
| Depósito grande | Efectos del arma | 3 | 205 | Un 25 % más que el nivel anterior |
| Más espuma | Efectos del arma | 1 | 175 | La espuma alcanza a más enemigos |
| Más espuma | Efectos del arma | 2 | 220 | Un 25 % más que el nivel anterior |
| Más espuma | Efectos del arma | 3 | 275 | Un 25 % más que el nivel anterior |
| Reacción en cadena | Modificaciones especiales | 1 | 455 | Más explosiones en cadena |

## Matadora (2775 Maná)

Factor del arma: dos armas en una.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Postas pesadas | Daño | 1 | 105 | Sube todo el daño de la escopeta |
| Postas pesadas | Daño | 2 | 130 | Un 25 % más que el nivel anterior |
| Postas pesadas | Daño | 3 | 165 | Un 25 % más que el nivel anterior |
| Postas pesadas | Daño | 4 | 205 | Un 25 % más que el nivel anterior |
| Postas pesadas | Daño | 5 | 255 | Un 25 % más que el nivel anterior |
| Dientes afilados | Daño | 1 | 95 | Solo la motosierra |
| Dientes afilados | Daño | 2 | 120 | Un 25 % más que el nivel anterior |
| Dientes afilados | Daño | 3 | 150 | Un 25 % más que el nivel anterior |
| Dientes afilados | Daño | 4 | 185 | Un 25 % más que el nivel anterior |
| Cerrojo ágil | Velocidad de ataque | 1 | 115 | Acelera la escopeta |
| Cerrojo ágil | Velocidad de ataque | 2 | 145 | Un 25 % más que el nivel anterior |
| Cerrojo ágil | Velocidad de ataque | 3 | 180 | Un 25 % más que el nivel anterior |
| Arranque fácil | Recarga y reutilización | 1 | 80 | Ahorra décimas al arrancar la sierra |
| Arranque fácil | Recarga y reutilización | 2 | 100 | Un 25 % más que el nivel anterior |
| Espada larga | Efectos del arma | 1 | 130 | Algo más de margen con la sierra |
| Espada larga | Efectos del arma | 2 | 165 | Un 25 % más que el nivel anterior |
| Cadena furiosa | Modificaciones especiales | 1 | 450 | Mucho más daño, solo con la sierra |

## Infierno líquido (2640 Maná)

Factor del arma: corto alcance y floja contra blindados.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Combustible denso | Daño | 1 | 90 | Sube el daño a todos los alcanzados |
| Combustible denso | Daño | 2 | 115 | Un 25 % más que el nivel anterior |
| Combustible denso | Daño | 3 | 140 | Un 25 % más que el nivel anterior |
| Combustible denso | Daño | 4 | 175 | Un 25 % más que el nivel anterior |
| Bomba de presión | Recarga y reutilización | 1 | 120 | Decide cada cuánto se dispara |
| Bomba de presión | Recarga y reutilización | 2 | 150 | Un 25 % más que el nivel anterior |
| Bomba de presión | Recarga y reutilización | 3 | 190 | Un 25 % más que el nivel anterior |
| Bomba de presión | Recarga y reutilización | 4 | 235 | Un 25 % más que el nivel anterior |
| Fuego pegajoso | Efectos del arma | 1 | 160 | Añade un poco de quemadura |
| Fuego pegajoso | Efectos del arma | 2 | 205 | Un 25 % más que el nivel anterior |
| Fuego pegajoso | Efectos del arma | 3 | 255 | Un 25 % más que el nivel anterior |
| Boquilla larga | Efectos del arma | 1 | 165 | Alcanza a más enemigos |
| Boquilla larga | Efectos del arma | 2 | 210 | Un 25 % más que el nivel anterior |
| Llama fundente | Modificaciones especiales | 1 | 430 | Solo contra blindados |

## Hojas gemelas (2725 Maná)

Factor del arma: daño medio de cerca.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Hojas templadas | Daño | 1 | 100 | Sube todo el daño del ataque principal |
| Hojas templadas | Daño | 2 | 125 | Un 25 % más que el nivel anterior |
| Hojas templadas | Daño | 3 | 155 | Un 25 % más que el nivel anterior |
| Hojas templadas | Daño | 4 | 195 | Un 25 % más que el nivel anterior |
| Hojas templadas | Daño | 5 | 245 | Un 25 % más que el nivel anterior |
| Púas dentadas | Daño | 1 | 90 | Solo las púas, que tienen espera |
| Púas dentadas | Daño | 2 | 115 | Un 25 % más que el nivel anterior |
| Púas dentadas | Daño | 3 | 145 | Un 25 % más que el nivel anterior |
| Muñecas rápidas | Velocidad de ataque | 1 | 100 | Acelera todos los tajos |
| Muñecas rápidas | Velocidad de ataque | 2 | 120 | Un 25 % más que el nivel anterior |
| Muñecas rápidas | Velocidad de ataque | 3 | 155 | Un 25 % más que el nivel anterior |
| Púas listas | Recarga y reutilización | 1 | 85 | Solo las púas |
| Púas listas | Recarga y reutilización | 2 | 105 | Un 25 % más que el nivel anterior |
| Púas listas | Recarga y reutilización | 3 | 130 | Un 25 % más que el nivel anterior |
| Púas listas | Recarga y reutilización | 4 | 165 | Un 25 % más que el nivel anterior |
| Lanzamiento largo | Efectos del arma | 1 | 135 | Solo las púas |
| Lanzamiento largo | Efectos del arma | 2 | 165 | Un 25 % más que el nivel anterior |
| Tajo abierto | Modificaciones especiales | 1 | 395 | Golpea a más enemigos a la vez |

## Brazales Serpiente (3460 Maná)

Factor del arma: daño medio que además cura.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Colmillos largos | Daño | 1 | 105 | Sube todo el daño del ataque principal |
| Colmillos largos | Daño | 2 | 130 | Un 25 % más que el nivel anterior |
| Colmillos largos | Daño | 3 | 165 | Un 25 % más que el nivel anterior |
| Colmillos largos | Daño | 4 | 205 | Un 25 % más que el nivel anterior |
| Mordisco veloz | Velocidad de ataque | 1 | 115 | Más daño y más vida robada |
| Mordisco veloz | Velocidad de ataque | 2 | 140 | Un 25 % más que el nivel anterior |
| Mordisco veloz | Velocidad de ataque | 3 | 175 | Un 25 % más que el nivel anterior |
| Sed de sangre | Efectos del arma | 1 | 275 | Más supervivencia, con el mismo tope |
| Sed de sangre | Efectos del arma | 2 | 345 | Un 25 % más que el nivel anterior |
| Sed de sangre | Efectos del arma | 3 | 430 | Un 25 % más que el nivel anterior |
| Veneno concentrado | Efectos del arma | 1 | 150 | Añade un poco de daño con el tiempo |
| Veneno concentrado | Efectos del arma | 2 | 190 | Un 25 % más que el nivel anterior |
| Veneno concentrado | Efectos del arma | 3 | 235 | Un 25 % más que el nivel anterior |
| Veneno concentrado | Efectos del arma | 4 | 295 | Un 25 % más que el nivel anterior |
| Veneno del Guardián | Modificaciones especiales | 1 | 505 | Un 50 % más de veneno |
