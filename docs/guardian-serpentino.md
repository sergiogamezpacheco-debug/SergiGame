# Guardián Serpentino y Brazales Serpiente (v0.20.0)

Jefe de la región de México. **Está solo en su zona de pruebas** (JUGAR → "Zona de pruebas ·
Guardián Serpentino"): falta el visto bueno de Sergio para ponerlo en México 3.

## Jefe — `scripts/enemies/guardian_serpentino.gd`

Todos los valores ajustables están al principio del archivo; donde hay tres, son los de cada fase.

| Ataque | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|
| Zarpazo venenoso | alza el brazo, abanico rojo (0,85 s) | salir del abanico | 28-32 + veneno |
| Lluvia tóxica | círculos rojos donde caen (1,15 s) | salir de los círculos | 14 por bola, charco 10/s |
| Latigazo de cola | se encoge, anillo rojo (0,85 s) | saltar | 22-26 |
| Embestida | se agacha, franja roja (0,95 s) | apartarse de lado | 30-34 |
| Mordedura infernal | echa el brazo atrás, franja estrecha (0,75 s) | apartarse de lado | 26-30 + veneno |
| Furia venenosa | rugido por debajo del 25 % de vida | — | encadena 2-3 ataques |

- Fases: 100-60 % ataques sueltos, 60-25 % encadena dos, 25-0 % Furia. Ningún golpe se salta una fase.
- Veneno: 5 de daño por segundo durante 4 s. No se acumula con los charcos.
- Si choca con una pared en la embestida queda aturdido y recibe un 50 % más.
- Si le ganas la espalda, solo usa cola y lluvia mientras se gira.
- El modelo son unas 60 mallas y 8.500 triángulos: las piezas de cada parte se unen en una.

## Brazales Serpiente — `scripts/weapons/brazales_serpiente.gd`

17 de daño, 8 mordiscos por segundo. El 10 % del daño hecho pasa a vida adicional
(`Player.bonus_health`, tope 50). Envenenan: 14 por segundo durante 3 s; el veneno no roba vida.
Bloqueados en la campaña hasta vencer al Guardián (ajuste `guardian_defeated`); libres en pruebas.

## Para ponerlo en la campaña

En `level_serpiente.gd`, en el encuentro "La puerta de la serpiente": `"overlap": 0`, `"boss": true` y
`"waves": [[["guardian", Vector3(138, D3 + 0.1, 0)]]]`. La recompensa ya funciona sola.

Además, en `_bake_navigation()` del mismo archivo hay que quitar la condición `arena_only` (o pasar solo la
zona de la caverna), para que tenga su mapa de caminos también en la campaña, y liberarlo en `_exit_tree()`.

## Rutas

Mide 4,8 m: el mapa de caminos de los demás enemigos lo mandaba por huecos donde no cabe. Tiene uno propio
(`GuardianSerpentino.bake_nav`) que rodea el altar, los canales de veneno y las escaleras, y no se mete bajo
la galería norte. No sube a los pilares: si estás arriba, ataca con lluvia y mordedura.

## Pruebas

`godot --headless --fixed-fps 60 --path . res://tests/guardian_test.tscn` (variable `ONLY` para una parte).
