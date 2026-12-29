# Jefe Grandullón (v0.44.0)

Robot pesado de 6,6 m (4,8 m hasta la v0.43). Jefe del final del **nivel 3** (`LevelFabrica._zone_nave`), tras las
oleadas de su guardia, y de JUGAR → "Zona de pruebas · Grandullón" (`arena_only`: la misma nave, sin guardia). Mientras luchas contra
la guardia se le ve apagado en el trono (`_put_sleeper`: solo una figura); el jefe de verdad la sustituye al aparecer. Al vencerlo da la Minigun doble y 175 de Maná (v0.39.0).

- `scripts/enemies/grandullon.gd`: IA, primeros ataques, escudo, misiles y fases. Valores ajustables al principio; donde hay tres, son los de cada fase.
- `scripts/enemies/grandullon_model.gd`: modelo, poses y sujeción de las armas. La minigun cuelga de la mano derecha y el brazo se coloca solo para llegar a ella.
- `scripts/enemies/grandullon_moves.gd`: los doce ataques de la v0.44 y el vuelo, con sus valores al principio.
- `scripts/enemies/grandullon_gear.gd`: francotirador plegable (derecha de la espalda) y propulsores (espalda y pantorrillas).
- `LevelFabrica.arena_only`: su zona. Usa el mapa de caminos de los jefes grandes (`GuardianSerpentino.bake_nav`), calculado para su tamaño. El trono (`THRONE_SCALE`) crece con él.

## Más lento desde la v0.60.0

Sergio pidió que se sintiera pesado y enorme. Mismo daño, avisos y ataques; solo cambia cómo se mueve él.

| Movimiento | Antes | Ahora |
|---|---|---|
| Andar (fases 1, 2 y 3) | 3,4 / 3,8 / 4,2 m/s | 1,3 / 1,5 / 1,7 m/s |
| Girar | 1,7 / 1,9 / 2,1 rad/s | 1,3 / 1,45 / 1,6 rad/s |
| Empujón | 15 m/s, 0,45 s | 7 m/s, 0,95 s |
| Embestida blindada | 30 m/s, 26 m | 13 m/s, 18 m |
| Retroceso explosivo | 26 m/s, 0,6 s | 12 m/s, 0,95 s |
| Carga propulsada | 36 m/s, 30 m | 15 m/s, 22 m |
| Bombardeo / lluvia en vuelo | 12 / 11 m/s | 7 / 7 m/s |
| Colocarse para el descenso | 26-34 m/s | 14-17 m/s |
| Caza aérea | 40 m/s, 30 m | 19 m/s, 26 m |

No cambian la caída del descenso (46 m/s), las ondas ni los proyectiles: son el golpe, no su paso.

## Presentación (`scripts/enemies/grandullon_intro.gd`)
Sentado y apagado → se levanta y se aparta del trono → parpadeo de los ojos → mira a los dos lados → te ve → ruge → combate.
Unos 15 s; empieza al acercarte a unos 30 m del trono. El jugador no pierde el control ni la cámara. Te ve si estás dentro de lo que abarca su
mirada, o a menos de 9 m, y sin nada en medio; si en 14 s no te encuentra, ruge igual. Mientras dura no ataca, no recibe daño y no
hay barra de vida. El nivel prepara el sitio en `Grandullon.stage`.

`Settings` guarda en `boss_fights` que ya se ha visto (al acabar entera) y los intentos; `grandullon_defeated`, solo al quedarse
sin vida. Con la presentación vista aparece de pie y listo. En la zona de pruebas se ve cada vez que se entra, no al reintentar.

## Combate
### Primeros ataques
| Ataque | Fases | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|---|
| Ráfaga | 1-3 | arrancan los cañones y un láser marca el punto (0,9 s); tres tandas con 0,3 s entre ellas | cambiar de rumbo en cada tanda | 3 por bala |
| Barrido | 1-3 | abanico rojo = bajo; ámbar a la altura del pecho = alto (1 s; 0,45 s entre pasadas) | saltar el bajo, deslizarse bajo el alto, cobertura | 9 por bala |
| Misiles | 1-3 (1, 2 y 3) | se abre el lanzador (0,8 s) y círculo donde caen (1,3 s) | frenar o cambiar de rumbo: caen donde vas a estar | 13-22 |
| Pisotón | 1-3 | anillo rojo (0,85 s) | saltar o salir del anillo | 22 |
| Cortina | 2-3 | franja roja en el suelo (1 s) | cruzarla en las pausas (0,45 s) y salir de los círculos | 5 por bala, 13-22 por misil |
| Empujón | 2 | franja ancha delante de él y el escudo parpadea (0,65 s) | apartarse a un lado | 20 |
| Cerco | 3 | cinco círculos y un hueco | salir por el hueco; el barrido (bajo y alto) empieza por el lado contrario | 13-22 |
| Descarga | 3 | carga el escudo 2,2 s y la onda se encoge a su alrededor | romper el escudo (300), saltar la onda o ponerse a cubierto | 20 |

### Ataques de la v0.44 (`grandullon_moves.gd`)
| Ataque | Desde la fase | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|---|
| Descarga de plomo (`plomo`) | 1 | franja (1 s); 3,8 s disparando mientras gira | cambiar de sentido: tarda en frenar el giro | 2,5 por bala |
| Salva (`salva`) | 1 | lanzador (0,95 s) y cinco círculos en cruz | salir por una diagonal | 13-22 por misil |
| Golpe sísmico (`sismico`) | 1 | puño en alto y aro naranja (1 s) | saltar la onda o cubrirse | 20 |
| Embestida blindada (`blindada`) | 1 | franja y escudo (1 s) | apartarse; si falla, 1,6 s expuesto; si choca, 2,2 s | 24 |
| Disparo de precisión (`precision`) | 2 | láser (1,1-1,25 s); fijo y grueso los últimos 0,32 s | cambiar de rumbo cuando engorda | 26 |
| Retroceso explosivo (`retro`) | 2 | círculo a sus pies (0,55 s) | alejarse o saltar | 14 y 3 por bala |
| Carga propulsada (`carga`) | 2 | franja y círculo donde acaba (0,9 s) | salir del círculo; si falla, 1,5 s expuesto | 28 (14 al paso) |
| Fuego cruzado (`cruzado`) | 2 | franja a un lado y láser | quedarse en el lado libre y girar con el láser | 5 por bala, 26 |
| Bombardeo (`bombardeo`) | 3 | despegue (0,6 s) y círculos | salir de los círculos | 13-22 por misil, 26 |
| Lluvia de plomo (`lluvia`) | 3 | círculo (0,75 s) | cambiar de rumbo: va más despacio que tú | 3,5 por bala |
| Descenso devastador (`descenso`) | 3 | círculo grande (1,35 s) | salir y saltar la onda | 30 y 20 (nunca los dos) |
| Caza aérea (`caza`) | 3 | franja (0,85 s), tres pasadas | apartarse a un lado | 18 |

**Vuelo:** despegue, uno o varios ataques, aterrizaje y 1,5-1,8 s expuesto; 7 s hasta el siguiente. Solo despega con 9,4 m libres encima y
solo aterriza donde cabe. Si acaba subido a la pasarela o a la escalera, baja solo.

**Decisiones** (`_weights`, `_choose`, `_chain`): cada ataque tiene un peso según distancia, altura, cobertura, cómo corres, misiles, escudo,
propulsores y fase. El último ataque pesa 0 y los cinco últimos, menos. Combinaciones: retroceso → precisión, bombardeo → descenso,
misiles → minigun, precisión → carga… El segundo siempre da su aviso entero.

**Presión:** desde la fase 2, mientras dispara la minigun suelta un misil cada 1-1,2 s (guarda dos).

**Puntería:** las balas van a 68 m/s. Se fija en tu velocidad y en cómo giras con 0,3 s de retraso (`_watch`, `_predict`), y
durante una tanda apenas corrige. Quien no cambia de rumbo recibe; quien cambia, no.

**Misiles:** se reponen solos, uno cada 3,2 / 2,6 / 2 s según la fase, haga lo que haga menos lanzarlos. Si no le quedan
bastantes para un ataque, elige otra arma.

**Escudo:** aguanta 520 de daño (300 en la fase 3). Si se rompe, 2,5 s aturdido. Bloquea lo que le llega de frente; por los
lados y la espalda, no. Nunca dispara la minigun con él encendido. En la fase 1 solo lo enciende si le haces mucho daño.

**Fases**
1. Contención (100-65 %): un arma cada vez. Francotirador plegado dentro de su funda y propulsores apagados.
2. Asedio (65-30 %): pierde la hombrera izquierda y despliega el francotirador (2,8 s). Impulsos hacia delante y hacia atrás, barrido doble, cortina, empujón y combinaciones.
3. Sobrecarga (30-0 %): pierde las placas del pecho y del antebrazo derecho y enciende los propulsores. Vuela, barrido triple, cerco y descarga. Tras sus ataques grandes la minigun se recalienta: 3 s expuesto.

Aturdido, recalentado, tras fallar una carga o al aterrizar recibe un 35 % más. Los cambios de fase no se pueden saltar con un golpe grande.

**Pruebas:** `godot --headless --fixed-fps 60 --path . res://tests/grandullon_test.tscn` (`ONLY=modelo,ataques,nuevos,doce,esquiva,escudo,fases,impulsos,ia,muerte,trono,campana,arena`).
Capturas: `tests/capture_grandullon.tscn`.
`PHASE=1..3` limita la parte `esquiva` a una fase y `LAG=15` hace que el jugador automático reaccione un cuarto de segundo tarde.
