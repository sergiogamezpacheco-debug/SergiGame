# Equilibrio del arsenal (v0.53.0)

Revisión de las 13 armas y los 15 accesorios. Solo se cambió lo que las medidas mostraban mal. No se tocaron enemigos,
jefes, controles, movimiento ni precios.

## Cómo se mide
`tests/arsenal_audit.tscn` dispara cada arma de verdad con un jugador automático (sigue el pecho con un pequeño retraso
y un temblor de 0,6°) y escribe una línea por medida. No es una prueba de la CI.

    WEAPON=ak47,m16:semi WHAT=dps,armor,kill,group,recoil,loose RUNS=5 godot --headless --fixed-fps 60 --path . res://tests/arsenal_audit.tscn
    WEAPON=ak47 WHAT=combos SHARD=0/4 ...     las 1.024 combinaciones, repartidas en cuatro procesos

Combates completos con el jefe moviéndose y atacando: `tests/guardian_audit.tscn`.

## Cambios
| Qué | Antes | Ahora | Por qué |
|---|---|---|---|
| Matadora, distancia | 14 por proyectil a cualquier distancia | completo hasta 8 m, 40 % desde 28 m | era la mejor también de lejos: 113 de daño por segundo a 35 m, el doble que el M16 |
| Matadora, motosierra | 9 por mordisco | 13 | hacía menos que disparar pegado al enemigo |
| Infierno líquido | 48 + 12/s; 55 % a blindados | 75 + 20/s; 80 % a blindados | una llamarada no mataba a un enemigo básico y no vencía al Guardián en 7 minutos |
| Burst Cola | 6 por bola | 8 | la más floja contra enemigos resistentes tras el Infierno |
| Escopeta | 8 × 12,5; 1/s; 0,55 s por cartucho | 8 × 15; 1,2/s; 0,5 s | hacía menos daño que la pistola a cualquier distancia |
| M16 | 14 por bala | 15 | la pistola, más barata y secundaria, lo igualaba hasta 20 m |
| M16 semi, dispersión máxima | 1,1° | 0,35° | pulsando rápido se abría igual que en automático |
| Silenciador | -10 % daño, -8 % retroceso | -7 % daño, -15 % retroceso, -10 % lateral | solo quitaba |
| Empuñadura angular | +8 % retroceso | -8 % retroceso, -15 % apertura, recarga un 8 % más lenta | no mejoraba nada medible |

## Fallos corregidos
- **Lanzamisiles:** el misil corregía hacia un punto 0,9 m por encima de la calavera y le pasaba por encima.
- **Fichas:** Minigun, Burst Cola, Hojas, Brazales y motosierra anunciaban una cadencia algo mayor que la real, porque la
  espera se redondea a pasos de física. Ahora enseñan la real (`Weapon.real_rate`). La cadencia no cambió.

## Sin tocar
AK-47, pistola, Minigun, Katana, Hojas, Brazales, Cañón voltaico y los otros 13 accesorios. La mejor combinación sube el
daño por segundo del AK-47 un 18 % a 10 m y el del M16 un 7 %.

## Pendiente
FPS, temperatura, memoria y tacto en el A53.
