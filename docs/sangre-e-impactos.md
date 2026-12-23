# Sangre, impactos y salpicaduras (v0.22.0)

Todo está en `scripts/game/gore.gd` (lo crea `Fx`). El `WeaponController` lo llama cuando un arma
hace daño de verdad: los golpes bloqueados o desviados no sangran. No cambia daño, controles,
modelos ni animaciones. Los desmembramientos van aparte: [desmembramientos.md](desmembramientos.md).

## Quién sangra

| Tipo | Enemigos | Qué sueltan |
|---|---|---|
| De carne | Soldado, Francotirador, Depredador óseo, Ninja infernal | Sangre |
| De carne con coraza (`plated`) | Desgarrador, Juggernaut, Samurái infernal, Guardián Serpentino | Sangre y alguna chispa |
| Mecánicos (`biological = false`) | Blindado, Dron, Loupoli | Chispas, metal, aceite oscuro y destellos eléctricos |

Se cambia con una línea en el `_build()` de cada enemigo. Un enemigo nuevo sangra por defecto.

v0.27.0: Sergio pidió mucha más sangre. Se regula con `BLOOD_DROPS`, `BLOOD_STAINS` y `BLOOD_SIZE`
(`gore.gd`) y con el chorro de los muñones (`Dismember._step_wounds`).

## Impacto de cada arma

`Gore.PROFILES`: gotas, velocidad, tamaño del destello, manchas, parte que sale por detrás y efecto propio.

- Cañón voltaico: descarga grande y poca sangre; también en la pared de detrás.
- Minigun: muchos impactos pequeños.
- Lanzamisiles: explosión con brasas, quemadura en el suelo y mucha sangre.
- Matadora: cada perdigón salpica; la motosierra añade cortes.
- Katana infernal: corte largo y estela de gotas que sigue el filo.
- Infierno líquido: llamarada, brasas y ceniza, sin sangre.
- Brazales Serpiente: sangre y gotas verdes brillantes; el veneno sigue goteando.
- Burst Cola: espuma y líquido naranja; el reventón deja un charco.
- Hojas gemelas: cortes pequeños.

## Rendimiento

Reservas fijas; nada se crea ni se destruye en combate. Topes según "Efectos visuales":

| | Bajos | Medios | Altos |
|---|---|---|---|
| Gotas (de cada una de las 2 capas) | 80 | 150 | 220 |
| Manchas | 24 | 44 | 64 |

Las manchas duran 14 s y se deshacen en 2,5 s (`STAIN_LIFE`, `STAIN_FADE`). Con la reserva llena se
recicla la más vieja, y una mancha encima de otra la agranda en lugar de sumarse. Las siluetas
salen de `tools/gen_gore.py` (`assets/textures/impactos.png`).

Pruebas: `tests/gore_test.tscn` (en la CI). Capturas: `tests/capture_gore.tscn` (`ONLY=combate`, `LEVEL=samurai`).
