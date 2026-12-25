# Jefe Grandullón (v0.36.0)

Robot pesado de 4,8 m. Jefe del final del **nivel 3** (`LevelFabrica._zone_nave`), tras las
oleadas de su guardia, y de JUGAR → "Zona de pruebas · Grandullón" (`arena_only`: la misma nave, sin guardia). Mientras luchas contra
la guardia se le ve apagado en el trono (`_put_sleeper`: solo una figura); el jefe de verdad la sustituye al aparecer. Su recompensa sigue pendiente (`RewardConfig`, `pending`).

- `scripts/enemies/grandullon.gd`: IA, ataques, escudo, misiles y fases. Valores ajustables al principio; donde hay tres, son los de cada fase.
- `scripts/enemies/grandullon_model.gd`: modelo, poses y sujeción de las armas. La minigun cuelga de la mano derecha y el brazo se coloca solo para llegar a ella.
- `LevelFabrica.arena_only`: su zona. Usa el mapa de caminos de los jefes grandes (`GuardianSerpentino.bake_nav`).

## Presentación (`scripts/enemies/grandullon_intro.gd`)
Sentado y apagado → se levanta y se aparta del trono → parpadeo de los ojos → mira a los dos lados → te ve → ruge → combate.
Unos 15 s; empieza al acercarte a unos 30 m del trono. El jugador no pierde el control ni la cámara. Te ve si estás dentro de lo que abarca su
mirada, o a menos de 9 m, y sin nada en medio; si en 14 s no te encuentra, ruge igual. Mientras dura no ataca, no recibe daño y no
hay barra de vida. El nivel prepara el sitio en `Grandullon.stage`.

`Settings` guarda en `boss_fights` que ya se ha visto (al acabar entera) y los intentos; `grandullon_defeated`, solo al quedarse
sin vida. Con la presentación vista aparece de pie y listo. En la zona de pruebas se ve cada vez que se entra, no al reintentar.

## Combate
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

**Puntería:** las balas van a 68 m/s. Se fija en tu velocidad y en cómo giras con 0,3 s de retraso (`_watch`, `_predict`), y
durante una tanda apenas corrige. Quien no cambia de rumbo recibe; quien cambia, no.

**Misiles:** se reponen solos, uno cada 3,2 / 2,6 / 2 s según la fase, haga lo que haga menos lanzarlos. Si no le quedan
bastantes para un ataque, elige otra arma.

**Escudo:** aguanta 520 de daño (300 en la fase 3). Si se rompe, 2,5 s aturdido. Bloquea lo que le llega de frente; por los
lados y la espalda, no. Nunca dispara la minigun con él encendido. En la fase 1 solo lo enciende si le haces mucho daño.

**Fases**
1. Contención (100-65 %): un arma cada vez.
2. Asedio (65-30 %): pierde la hombrera izquierda. Barrido doble, cortina, avance con escudo y empujón, y algunas combinaciones de dos.
3. Sobrecarga (30-0 %): pierde las placas del pecho y del antebrazo derecho. Barrido triple, cerco y descarga. Tras sus ataques grandes la minigun se recalienta: 3 s expuesto.

Aturdido o recalentado recibe un 35 % más. Los cambios de fase no se pueden saltar con un golpe grande.

**Pruebas:** `godot --headless --fixed-fps 60 --path . res://tests/grandullon_test.tscn` (`ONLY=modelo,ataques,nuevos,esquiva,escudo,fases,ia,muerte,trono,campana,arena`).
Capturas: `tests/capture_grandullon.tscn`.
