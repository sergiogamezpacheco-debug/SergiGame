# Jefe Grandullón (v0.34.0)

Robot pesado de 4,8 m. Se prueba en JUGAR → "Zona de pruebas · Grandullón" (la nave de montaje de la fábrica, con
la cuna vacía y cuatro coberturas). Todavía no está en la campaña y no da recompensas.

- `scripts/enemies/grandullon.gd`: IA, ataques, escudo, misiles y fases. Valores ajustables al principio; donde hay tres, son los de cada fase.
- `scripts/enemies/grandullon_model.gd`: modelo, poses y sujeción de las armas. La minigun cuelga de la mano derecha y el brazo se coloca solo para llegar a ella.
- `LevelFabrica.arena_only`: su zona. Usa el mapa de caminos de los jefes grandes (`GuardianSerpentino.bake_nav`).

| Ataque | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|
| Ráfaga | arrancan los cañones y un láser marca el punto (0,9 s) | correr de lado | 3 por bala |
| Barrido | abanico rojo (1 s) | saltar o ponerse a cubierto | 9 por bala |
| Misiles | se abre el lanzador (0,8 s) y círculo donde caen (1,3 s) | salir del círculo | 13-22 |
| Pisotón | anillo rojo (0,85 s) | saltar o salir del anillo | 22 |

**Escudo:** aguanta 520 de daño (300 en la fase 3). Si se rompe, 2,5 s aturdido. Bloquea lo que le llega de frente; por los
lados y la espalda, no. Nunca dispara la minigun con él encendido.

**Fases**
1. Contención (100-65 %): un ataque cada vez, un misil, escudo a la defensiva.
2. Asedio (65-30 %): pierde la hombrera izquierda. Avanza con el escudo lanzando misiles por encima; combina tres misiles con un barrido o una ráfaga.
3. Sobrecarga (30-0 %): pierde las placas del pecho y del antebrazo derecho. Cinco misiles seguidos, barrido de ida y vuelta, escudo que falla. La minigun se recalienta: 3 s expuesto.

Aturdido, recalentado o recargando recibe un 35 % más. Los cambios de fase no se pueden saltar con un golpe grande.

**Pruebas:** `godot --headless --fixed-fps 60 --path . res://tests/grandullon_test.tscn` (`ONLY=modelo,ataques,escudo,fases,ia,muerte,arena`).
Capturas: `tests/capture_grandullon.tscn`.
