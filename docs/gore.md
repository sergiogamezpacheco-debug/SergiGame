# Gore y desmembramientos (v0.60.0)

Apartado propio, en `scripts/gore/`. No cambia daños, vidas ni armas: solo lo que se ve.

| Archivo | Qué hace |
|---|---|
| `gore_config.gd` | **Todos los números**, en cinco bloques: sangre, desmembramientos, daño corporal, cuerpos de los zombis y rendimiento. |
| `gore.gd` | Sangre: impactos, salpicaduras y manchas. Ver [sangre-e-impactos.md](sangre-e-impactos.md). |
| `dismember.gd`, `limb_cutter.gd` | Desmembramientos. Ver [desmembramientos.md](desmembramientos.md). |
| `wounds.gd` | Heridas sobre el modelo. Ver [heridas.md](heridas.md). |
| `gore_bodies.gd` | Gore ampliado de los zombis (abajo). |

Los tres primeros ya existían: se han movido aquí y sus tablas han pasado a `GoreConfig` sin cambiar un valor. La campaña se ve igual.

## Lo nuevo, solo en los zombis (`GoreConfig.BODIES`)

- **Sangre:** más oscura (`INFECTED_BLOOD`). Los heridos dejan rastro al andar y los que se arrastran, una franja. Al matar cerca de
  una pared, la salpica. Bajo cada cuerpo se extiende un charco.
- **Según el arma** (`WEAPON_KIND` y `DEATHS`): un tajo corta limpio y lo deja de rodillas; una escopeta revienta la cabeza y lanza el
  cuerpo; una explosión lo voltea y lo destroza; el fuego no deja charco.
- **Trozos:** carne y hueso al arrancar algo. Dos MultiMesh, dos rayos por trozo y nada de cuerpos físicos.
- **Blindados:** donde protege la placa saltan chispas y la marca es de metal. Cada cuarto de vida perdido sueltan pedazos de armadura.
- **Siguen adelante:** sin brazos pegan más flojo, sin una pierna se arrastran y el perro cojea (ya era así desde la Fase 3).

## Opciones del jugador

Configuración > Gráficos > Gore: sangre (poca, normal, mucha), desmembramientos (sí o no) y duración de los restos. Valen para todo el juego.

## Añadir cosas

- Un zombi nuevo: una línea en `BODIES`. Sin ella usa el gore de siempre.
- Un arma nueva: su línea en `IMPACTS`, `CUTS` y `WOUNDS`, y en `WEAPON_KIND` si no es de bala.

## Topes

Trozos 16/32/56 de cada materia, piezas 6/10/14, manchas 24/44/64 y diez charcos, según "Efectos visuales". Al llenarse se quita lo más viejo.

Pruebas: `tests/zombie_gore_test.tscn`, además de `gore_test`, `dismember_test` y `wounds_test`. Capturas y tiempos:
`tests/capture_zombie_upgrade.tscn` (`PERF=1` solo mide).
