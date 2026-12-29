# Mapa GRANJA (modo Zombis, Fase 2, v0.55.0)

Granja aislada de 124 x 124 m con una casa de dos plantas en el centro. Se visita desde MODO ZOMBIS > MAPAS >
EXPLORAR. Solo es el escenario: no hay zombis, civiles, barricadas, recursos ni helicóptero (los tres primeros salen en PROBAR ZOMBIS).

## Archivos (`scripts/zombies/maps/`)

| Archivo | Qué hace |
|---|---|
| `farm_build.gd` | Paleta y obra: muros con huecos, forjados, escaleras, barandillas y tejados. |
| `farm_furniture.gd` | Muebles y objetos de la casa. |
| `farm_outdoor.gd` | Plantas, vallas, caminos, vehículos, maquinaria, molino, silos y pozo. |
| `level_granja.gd` | La distribución del mapa y los puntos para las fases siguientes. |
| `farm_door.gd`, `farm_window.gd` | Puerta de dos hojas y ventana con cristal. |

La textura `assets/textures/granja.png` la genera `tools/gen_farm_textures.py` (12 capas de 512 px).

## Distribución (el sur es +z)

- **Planta baja:** pasillo con escalera, salón y dormitorio al oeste, cocina, baño y despensa al este.
- **Planta alta:** distribuidor, dormitorio principal y cuarto de los niños al oeste, despacho y trastero al este.
- **Sur:** porche, patio, camino de tierra y carretera con el atasco. **Suroeste:** prado del helicóptero.
- **Oeste:** granero con pajar y silos. **Este:** maizal. **Noreste:** molino y cobertizo.
- **Norte:** huerto, pozo, tumbas y frutales. **Noroeste:** trigo.

## Puertas y ventanas

- Las puertas se abren solas a 3,4 m del jugador y se cierran a 4,6 m. Abiertas no chocan.
- El cristal se rompe de un disparo o al saltar a través de él. Se repone al reiniciar.
- Solo miran al grupo `player`. Los zombis las empujan (`force_open()`) o las rompen (`smash()`). `blocked` atranca
  una puerta: no la abre nadie y los caminos la evitan (preparado para las barricadas).
- El suelo caminable se corta en cada puerta y pared. Se cruza por enlaces de navegación, uno por puerta o ventana, cada
  uno con su capa (`ZombiePortal`). Un camino que solo use la capa 1 no sale de la habitación.

## Datos para las fases siguientes (en `LevelGranja`)

| Dato | Para qué |
|---|---|
| `entries` | Los 15 accesos de la planta baja (posición, dirección hacia fuera y tipo): barricadas y entrada de zombis. |
| `rooms` | Un punto despejado de cada habitación: civiles y escondites. |
| `zombie_spawns` | 11 puntos del borde, todos con camino a la casa. |
| `landing` | Centro y radio del prado, sin nada en 25 m de altura. |

## Pruebas

`tests/granja_test.tscn` (en GitHub Actions; `ONLY=rooms,doors` lanza solo algunas). Capturas:
`tests/capture_granja.tscn` y `tests/capture_zombies.tscn`.

**Choque con aristas (corregido en la v0.61.0):** si el jugador choca con su centro alineado a unos 0,1 mm de la arista de una
caja, Godot no lo deja avanzar y solo informa del suelo. `Player._free_false_contact` lo detecta y lo aparta 3 mm.

La Fase 5 añadió farolas, focos, interruptores y una alambrada rota: [zombis-oleadas.md](zombis-oleadas.md).
