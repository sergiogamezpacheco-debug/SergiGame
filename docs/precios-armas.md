# Precios de las mejoras de armas

Los calcula `scripts/progression/weapon_price_config.gd`. Sergio aprobó esta tabla el 2026-12-24 y
`tests/weapon_upgrades_test.gd` comprueba que el juego cobra lo mismo.

`precio = base de la categoría × potencia × impacto × arma × 1,25 ^ nivel`, redondeado a 5.

- **Base:** daño 100, cadencia 120, recarga 100, efectos 180, especiales 300. La base visual (80) está configurada sin uso:
  el aspecto cambia solo con el nivel del arma y no hay mejoras visuales que comprar.
- **Potencia:** lo que gana un nivel sobre el valor original, comparado con un 6 %. Si se cambia una mejora, su precio cambia solo.
- **Impacto:** cuánto se nota en combate (1 = como el daño del ataque principal), según lo medido con cada mejora sola y
  combinada. Zona, alcance y defensa están valoradas con criterio.
- **Arma:** cuánto rinde esa mejora en ella.
- **Límites:** potencia × impacto se queda entre 0,5 y 2,0.

Total: 22600 Maná. La campaña actual da unos 3 400 por pasada: 6,6 campañas para las nueve armas, sin contar el árbol general.

## Cañón voltaico (2825 Maná)

Factor del arma: un disparo alcanza a todo un grupo.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Descarga más potente | Daño | 1 | 110 | Sube todo el daño del ataque principal |
| Descarga más potente | Daño | 2 | 140 | Un 25 % más que el nivel anterior |
| Descarga más potente | Daño | 3 | 170 | Un 25 % más que el nivel anterior |
| Descarga más potente | Daño | 4 | 215 | Un 25 % más que el nivel anterior |
| Descarga más potente | Daño | 5 | 270 | Un 25 % más que el nivel anterior |
| Batería rápida | Recarga y reutilización | 1 | 215 | Decide cada cuánto se dispara |
| Batería rápida | Recarga y reutilización | 2 | 270 | Un 25 % más que el nivel anterior |
| Batería rápida | Recarga y reutilización | 3 | 335 | Un 25 % más que el nivel anterior |
| Batería rápida | Recarga y reutilización | 4 | 420 | Un 25 % más que el nivel anterior |
| Salto largo | Efectos del arma | 1 | 100 | Solo cuenta con varios enemigos separados |
| Salto largo | Efectos del arma | 2 | 125 | Un 25 % más que el nivel anterior |
| Salto largo | Efectos del arma | 3 | 155 | Un 25 % más que el nivel anterior |
| Cadena estable | Modificaciones especiales | 1 | 300 | Mucho más daño a los grupos |

## Katana infernal (2900 Maná)

Factor del arma: el mayor daño contra grupos, de cerca.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Filo candente | Daño | 1 | 115 | Sube todo el daño del ataque principal |
| Filo candente | Daño | 2 | 145 | Un 25 % más que el nivel anterior |
| Filo candente | Daño | 3 | 180 | Un 25 % más que el nivel anterior |
| Filo candente | Daño | 4 | 225 | Un 25 % más que el nivel anterior |
| Filo candente | Daño | 5 | 280 | Un 25 % más que el nivel anterior |
| Combo rápido | Cadencia | 1 | 70 | Acelera los golpes, pero manda la estamina |
| Combo rápido | Cadencia | 2 | 90 | Un 25 % más que el nivel anterior |
| Combo rápido | Cadencia | 3 | 110 | Un 25 % más que el nivel anterior |
| Tajo frecuente | Recarga y reutilización | 1 | 55 | Solo el ataque especial |
| Tajo frecuente | Recarga y reutilización | 2 | 70 | Un 25 % más que el nivel anterior |
| Tajo frecuente | Recarga y reutilización | 3 | 90 | Un 25 % más que el nivel anterior |
| Golpes ligeros | Efectos del arma | 1 | 210 | Más golpes seguidos: en peleas largas suma como el daño |
| Golpes ligeros | Efectos del arma | 2 | 260 | Un 25 % más que el nivel anterior |
| Golpes ligeros | Efectos del arma | 3 | 325 | Un 25 % más que el nivel anterior |
| Rastro ardiente | Efectos del arma | 1 | 105 | Añade muy poco daño por golpe |
| Rastro ardiente | Efectos del arma | 2 | 130 | Un 25 % más que el nivel anterior |
| Rastro ardiente | Efectos del arma | 3 | 160 | Un 25 % más que el nivel anterior |
| Tajo del Samurái | Modificaciones especiales | 1 | 280 | Gran golpe, pero con espera |

## Lanzamisiles (2800 Maná)

Factor del arma: daño muy alto en área.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Carga explosiva | Daño | 1 | 110 | Sube todo el daño del ataque principal |
| Carga explosiva | Daño | 2 | 140 | Un 25 % más que el nivel anterior |
| Carga explosiva | Daño | 3 | 170 | Un 25 % más que el nivel anterior |
| Carga explosiva | Daño | 4 | 215 | Un 25 % más que el nivel anterior |
| Cargador hidráulico | Recarga y reutilización | 1 | 210 | Decide cada cuánto se dispara |
| Cargador hidráulico | Recarga y reutilización | 2 | 260 | Un 25 % más que el nivel anterior |
| Cargador hidráulico | Recarga y reutilización | 3 | 325 | Un 25 % más que el nivel anterior |
| Cargador hidráulico | Recarga y reutilización | 4 | 410 | Un 25 % más que el nivel anterior |
| Onda expansiva | Efectos del arma | 1 | 125 | Alcanza a más enemigos |
| Onda expansiva | Efectos del arma | 2 | 155 | Un 25 % más que el nivel anterior |
| Onda expansiva | Efectos del arma | 3 | 195 | Un 25 % más que el nivel anterior |
| Impacto aturdidor | Efectos del arma | 1 | 100 | Da tiempo, no daño |
| Impacto aturdidor | Efectos del arma | 2 | 125 | Un 25 % más que el nivel anterior |
| Corrección afinada | Modificaciones especiales | 1 | 260 | Ayuda a acertar, no sube el daño |

## Minigun doble (2250 Maná)

Factor del arma: mucho daño continuo a distancia.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Munición perforada | Daño | 1 | 110 | Sube todo el daño del ataque principal |
| Munición perforada | Daño | 2 | 140 | Un 25 % más que el nivel anterior |
| Munición perforada | Daño | 3 | 170 | Un 25 % más que el nivel anterior |
| Munición perforada | Daño | 4 | 215 | Un 25 % más que el nivel anterior |
| Munición perforada | Daño | 5 | 270 | Un 25 % más que el nivel anterior |
| Motor de giro | Cadencia | 1 | 95 | Más balas, pero se calienta igual |
| Motor de giro | Cadencia | 2 | 120 | Un 25 % más que el nivel anterior |
| Motor de giro | Cadencia | 3 | 150 | Un 25 % más que el nivel anterior |
| Refrigeración | Recarga y reutilización | 1 | 55 | Solo cuenta al dejar de disparar |
| Refrigeración | Recarga y reutilización | 2 | 70 | Un 25 % más que el nivel anterior |
| Refrigeración | Recarga y reutilización | 3 | 85 | Un 25 % más que el nivel anterior |
| Refrigeración | Recarga y reutilización | 4 | 110 | Un 25 % más que el nivel anterior |
| Cañones resistentes | Efectos del arma | 1 | 100 | Alarga la ráfaga |
| Cañones resistentes | Efectos del arma | 2 | 130 | Un 25 % más que el nivel anterior |
| Cañones resistentes | Efectos del arma | 3 | 160 | Un 25 % más que el nivel anterior |
| Cañones ajustados | Modificaciones especiales | 1 | 270 | Más balas aciertan de lejos |

## Burst Cola (2410 Maná)

Factor del arma: daño directo bajo.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Refresco concentrado | Daño | 1 | 105 | Sube todo el daño del ataque principal |
| Refresco concentrado | Daño | 2 | 130 | Un 25 % más que el nivel anterior |
| Refresco concentrado | Daño | 3 | 160 | Un 25 % más que el nivel anterior |
| Refresco concentrado | Daño | 4 | 200 | Un 25 % más que el nivel anterior |
| Grifo abierto | Cadencia | 1 | 85 | Más bolas, pero vacía antes el depósito |
| Grifo abierto | Cadencia | 2 | 105 | Un 25 % más que el nivel anterior |
| Grifo abierto | Cadencia | 3 | 130 | Un 25 % más que el nivel anterior |
| Gas a presión | Recarga y reutilización | 1 | 85 | Solo cuenta al vaciar el depósito |
| Gas a presión | Recarga y reutilización | 2 | 105 | Un 25 % más que el nivel anterior |
| Gas a presión | Recarga y reutilización | 3 | 135 | Un 25 % más que el nivel anterior |
| Depósito grande | Efectos del arma | 1 | 145 | Alarga la ráfaga |
| Depósito grande | Efectos del arma | 2 | 180 | Un 25 % más que el nivel anterior |
| Depósito grande | Efectos del arma | 3 | 225 | Un 25 % más que el nivel anterior |
| Más espuma | Efectos del arma | 1 | 90 | La espuma alcanza a más enemigos |
| Más espuma | Efectos del arma | 2 | 110 | Un 25 % más que el nivel anterior |
| Más espuma | Efectos del arma | 3 | 135 | Un 25 % más que el nivel anterior |
| Reacción en cadena | Modificaciones especiales | 1 | 285 | Más presión a los vecinos; se nota poco |

## Matadora (2650 Maná)

Factor del arma: dos armas en una.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Postas pesadas | Daño | 1 | 105 | Sube todo el daño de la escopeta |
| Postas pesadas | Daño | 2 | 130 | Un 25 % más que el nivel anterior |
| Postas pesadas | Daño | 3 | 165 | Un 25 % más que el nivel anterior |
| Postas pesadas | Daño | 4 | 205 | Un 25 % más que el nivel anterior |
| Postas pesadas | Daño | 5 | 255 | Un 25 % más que el nivel anterior |
| Dientes afilados | Daño | 1 | 105 | Solo la motosierra |
| Dientes afilados | Daño | 2 | 130 | Un 25 % más que el nivel anterior |
| Dientes afilados | Daño | 3 | 165 | Un 25 % más que el nivel anterior |
| Dientes afilados | Daño | 4 | 205 | Un 25 % más que el nivel anterior |
| Cerrojo ágil | Cadencia | 1 | 105 | Acelera la escopeta |
| Cerrojo ágil | Cadencia | 2 | 130 | Un 25 % más que el nivel anterior |
| Cerrojo ágil | Cadencia | 3 | 160 | Un 25 % más que el nivel anterior |
| Arranque fácil | Recarga y reutilización | 1 | 55 | Ahorra décimas al arrancar la sierra |
| Arranque fácil | Recarga y reutilización | 2 | 70 | Un 25 % más que el nivel anterior |
| Espada larga | Efectos del arma | 1 | 95 | Algo más de margen con la sierra |
| Espada larga | Efectos del arma | 2 | 120 | Un 25 % más que el nivel anterior |
| Cadena furiosa | Modificaciones especiales | 1 | 450 | Mucho más daño, solo con la sierra |

## Infierno líquido (1800 Maná)

Factor del arma: corto alcance y floja contra blindados.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Combustible denso | Daño | 1 | 50 | Sube la llamarada, no la quemadura |
| Combustible denso | Daño | 2 | 60 | Un 25 % más que el nivel anterior |
| Combustible denso | Daño | 3 | 75 | Un 25 % más que el nivel anterior |
| Combustible denso | Daño | 4 | 95 | Un 25 % más que el nivel anterior |
| Bomba de presión | Recarga y reutilización | 1 | 120 | Decide cada cuánto se dispara |
| Bomba de presión | Recarga y reutilización | 2 | 150 | Un 25 % más que el nivel anterior |
| Bomba de presión | Recarga y reutilización | 3 | 190 | Un 25 % más que el nivel anterior |
| Bomba de presión | Recarga y reutilización | 4 | 235 | Un 25 % más que el nivel anterior |
| Fuego pegajoso | Efectos del arma | 1 | 80 | Añade un poco de quemadura |
| Fuego pegajoso | Efectos del arma | 2 | 100 | Un 25 % más que el nivel anterior |
| Fuego pegajoso | Efectos del arma | 3 | 125 | Un 25 % más que el nivel anterior |
| Boquilla larga | Efectos del arma | 1 | 115 | Alcanza a más enemigos |
| Boquilla larga | Efectos del arma | 2 | 145 | Un 25 % más que el nivel anterior |
| Llama fundente | Modificaciones especiales | 1 | 260 | Solo contra blindados |

## Hojas gemelas (2025 Maná)

Factor del arma: daño medio de cerca.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Hojas templadas | Daño | 1 | 100 | Sube todo el daño del ataque principal |
| Hojas templadas | Daño | 2 | 125 | Un 25 % más que el nivel anterior |
| Hojas templadas | Daño | 3 | 155 | Un 25 % más que el nivel anterior |
| Hojas templadas | Daño | 4 | 195 | Un 25 % más que el nivel anterior |
| Hojas templadas | Daño | 5 | 245 | Un 25 % más que el nivel anterior |
| Púas dentadas | Daño | 1 | 50 | Solo las púas, que tienen espera |
| Púas dentadas | Daño | 2 | 65 | Un 25 % más que el nivel anterior |
| Púas dentadas | Daño | 3 | 80 | Un 25 % más que el nivel anterior |
| Muñecas rápidas | Cadencia | 1 | 60 | Acelera todos los tajos |
| Muñecas rápidas | Cadencia | 2 | 75 | Un 25 % más que el nivel anterior |
| Muñecas rápidas | Cadencia | 3 | 95 | Un 25 % más que el nivel anterior |
| Púas listas | Recarga y reutilización | 1 | 50 | Solo las púas |
| Púas listas | Recarga y reutilización | 2 | 65 | Un 25 % más que el nivel anterior |
| Púas listas | Recarga y reutilización | 3 | 80 | Un 25 % más que el nivel anterior |
| Púas listas | Recarga y reutilización | 4 | 100 | Un 25 % más que el nivel anterior |
| Lanzamiento largo | Efectos del arma | 1 | 90 | Solo las púas |
| Lanzamiento largo | Efectos del arma | 2 | 115 | Un 25 % más que el nivel anterior |
| Tajo abierto | Modificaciones especiales | 1 | 280 | Golpea a más enemigos a la vez |

## Brazales Serpiente (2940 Maná)

Factor del arma: su daño y su velocidad también curan.

| Mejora | Tipo | Nivel | Precio en Maná | Justificación |
| --- | --- | --- | --- | --- |
| Colmillos largos | Daño | 1 | 115 | Sube todo el daño del ataque principal |
| Colmillos largos | Daño | 2 | 145 | Un 25 % más que el nivel anterior |
| Colmillos largos | Daño | 3 | 180 | Un 25 % más que el nivel anterior |
| Colmillos largos | Daño | 4 | 225 | Un 25 % más que el nivel anterior |
| Mordisco veloz | Cadencia | 1 | 75 | Más daño y más vida robada |
| Mordisco veloz | Cadencia | 2 | 90 | Un 25 % más que el nivel anterior |
| Mordisco veloz | Cadencia | 3 | 115 | Un 25 % más que el nivel anterior |
| Sed de sangre | Efectos del arma | 1 | 300 | Más supervivencia, con el mismo tope |
| Sed de sangre | Efectos del arma | 2 | 380 | Un 25 % más que el nivel anterior |
| Sed de sangre | Efectos del arma | 3 | 470 | Un 25 % más que el nivel anterior |
| Veneno concentrado | Efectos del arma | 1 | 105 | Añade un poco de daño con el tiempo |
| Veneno concentrado | Efectos del arma | 2 | 130 | Un 25 % más que el nivel anterior |
| Veneno concentrado | Efectos del arma | 3 | 160 | Un 25 % más que el nivel anterior |
| Veneno concentrado | Efectos del arma | 4 | 200 | Un 25 % más que el nivel anterior |
| Veneno del Guardián | Modificaciones especiales | 1 | 250 | Un 50 % más de veneno |
