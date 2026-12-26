# Guardián Serpentino y Brazales Serpiente (v0.20.0, en campaña desde la v0.21.0, combate ampliado en la v0.38.0)

Jefe final de México 3, en la caverna del corazón del templo (v0.21.0, con el visto bueno de Sergio).
También está en su zona de pruebas (JUGAR → "Zona de pruebas · Guardián Serpentino").

## Jefe — `scripts/enemies/guardian_serpentino.gd`

Todos los valores ajustables están al principio del archivo; donde hay tres, son los de cada fase.

| Ataque | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|
| Zarpazo venenoso | alza el brazo, abanico rojo (0,85 s) | salir del abanico | 28-32 + veneno |
| Lluvia tóxica | círculos rojos donde caen (1,15 s) | salir de los círculos | 14 por bola, charco 10/s |
| Latigazo de cola | se encoge, anillo rojo (0,85 s) | saltar | 22-26 |
| Embestida | se agacha, franja roja (0,95 s) | apartarse de lado | 30-34 |
| Mordedura infernal | echa el brazo atrás, franja estrecha (0,75 s) | apartarse de lado | 26-30 + veneno |

Ataques añadidos en la v0.38.0 (los de una fase siguen en las siguientes):

| Desde | Ataque | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|---|
| Fase 1 | Erupción venenosa | círculos rojos (1,15 s) | salir de los círculos | 18 |
| Fase 1 | Minas tóxicas | bolsas con cerco rojo | no acercarse a 2,3 m; estallan solas a los 9 s | 18 |
| Fase 2 | Cazador venenoso | franja roja antes de cada embestida (0,85 / 0,62 s) | de lado, 3-4 veces | 18-20 |
| Fase 2 | Brazo perseguidor | echa el brazo atrás (0,85 s) | cambiar de dirección: corrige 58° en total y sigue recto | 24-26 |
| Fase 2 | Salto depredador | círculo rojo (1,5 s) | salir del círculo y saltar la onda | 28-30, onda 14 |
| Fase 2 | Grietas venenosas | líneas rojas (0,95 s) | ponerse entre ellas | 10/s |
| Fase 2 | Charcos expansivos | círculo del tamaño final | apartarse; crecen hasta 3,5 m | 12 y 10/s |
| Fase 2 | Zona contaminada | círculo de 9 m (1,9 s) | salir; dura 7 s (`zone_time`) | 10/s |
| Fase 3 | Río tóxico | franja roja (1,4 s) | salir de la franja o saltar | 10/s |
| Fase 3 | Anillo venenoso | anillo rojo y flecha turquesa (1 s) | salir por la flecha | 18 |
| Fase 3 | Oleada venenosa | carriles rojos (1,35 s) | saltar o usar el carril libre | 22 |

- Fases: 100-60 % viene hacia ti; 60-25 % te rodea y encadena hasta dos; 25-0 % (Furia) guarda la distancia,
  envenena andando y encadena 2-3. Ningún golpe se salta una fase.
- Combinaciones (`FOLLOW`): veneno que te mueve y luego caza, o al revés. Un ataque solo empieza si su golpe
  cae después de lo que ya está marcado (`LEAD`), y nunca recibes dos golpes en menos de 0,5 s.
- Ruta de escape: `escape_ways()` cuenta las salidas a pie. No coloca los venenos que te dejarían con menos de 4.
  También hay un tope de arena envenenada (`venom_share`) y de venenos grandes a la vez (`big_max`).
- Venenos en `guardian_hazards.gd`: reserva fija de 72 piezas, sin cuerpos de física.
- Cinemática en `guardian_intro.gd` (17 s): entrada, ocho desagües, presencia, aparición, amenaza y combate. En la
  campaña solo sale la primera vez (`boss_fights["guardian"]`); al reintentar el combate empieza en 1 s.
- Veneno: 5 de daño por segundo durante 4 s. No se acumula con los charcos.
- Si choca con una pared en la embestida queda aturdido y recibe un 50 % más.
- Si le ganas la espalda, solo usa cola y lluvia mientras se gira.
- El modelo son unas 60 mallas y 8.500 triángulos: las piezas de cada parte se unen en una.

## Brazales Serpiente — `scripts/weapons/brazales_serpiente.gd`

17 de daño, 8 mordiscos por segundo. El 5 % del daño hecho pasa a vida adicional
(`Player.bonus_health`, tope 50). Envenenan: 14 por segundo durante 3 s; el veneno no roba vida.
Bloqueados en la campaña hasta vencer al Guardián (ajuste `guardian_defeated`); libres en pruebas.

## Rutas

Mide 4,8 m: el mapa de caminos de los demás enemigos lo mandaba por huecos donde no cabe. Tiene uno propio
(`GuardianSerpentino.bake_nav`) que rodea el altar, los canales de veneno y las escaleras, y no se mete bajo
la galería norte. No sube a los pilares: si estás arriba, ataca con lluvia y mordedura.

## Pruebas

`godot --headless --fixed-fps 60 --path . res://tests/guardian_test.tscn` (variable `ONLY` para una parte).

`guardian_combat_test.tscn`: ataques nuevos con un jugador automático que esquiva, fases, límites, cinemática y
reintentos (`ONLY`, `ATTACK`). `guardian_audit.tscn`: tiempo y daño de cada arma (`WEAPON`, `RUNS`).
`capture_guardian_fight.tscn`: capturas (`ONLY=cine` o `ataques`).

Si se queda subido a un altar o a un puente contigo abajo, baja de un salto con su aviso, en cualquier fase (v0.42.0): desde ahí no tiene camino de vuelta y antes repetía lluvia y erupción el resto del combate.
