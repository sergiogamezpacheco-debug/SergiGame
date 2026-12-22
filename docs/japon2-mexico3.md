# Japón 2 y México 3 (v0.19.0)

Solo escenarios (desde la v0.21.0, México 3 tiene al Guardián Serpentino como jefe final; ver guardian-serpentino.md). La puerta final se abre al acercarse
(encuentro con una oleada vacía) y el nivel se completa al cruzarla.

## Orden de la campaña

| Nº | id | Nombre |
|---|---|---|
| 1–3 | nivel1–nivel3 | Despertar, Fundición, La Fábrica de Guerra |
| 4 | nivel4 | Japón 1 · El Camino de los Mil Ninjas |
| 5 | **japon2** | **Japón 2 · La Capital Caída** |
| 6 | nivel5 | Japón 3 · El Templo del Samurái (antes "La Fortaleza del Samurái") |
| 7 | nivel6 | México 1 · La Jungla Maldita |
| 8 | nivel7 | México 2 · La Ciudadela de Obsidiana |
| 9 | **mexico3** | **México 3 · El Templo de la Serpiente** |

Los `id` antiguos no cambian, así que las partidas guardadas siguen valiendo.

## Código

- `scripts/levels/level_capital.gd` y `city_props.gd`: Japón 2 y sus piezas.
- `scripts/levels/level_serpiente.gd` y `serpent_props.gd`: México 3 y sus piezas.
- `scripts/levels/region_props.gd` (`LevelRegion`): une todos los materiales de cada zona de
  32 m en una sola malla. `deep_y` separa las mallas y luces subterráneas de las de fuera.
- `scripts/levels/region_mats.gd` (`RegionMats`): un único shader por región. Cada material es
  una fila de una tabla (máximo 64) sobre una textura de 8 capas.
- `assets/textures/japon.png` y `mexico.png`: 8 capas de 512×512, comprimidas (ETC2 en Android)
  y con mipmaps. Se generan con `python3 tools/gen_textures.py`.

## Añadir enemigos más adelante

En `_gameplay()` de cada nivel, añadir entradas a `encounters` con sus oleadas; la entrada
con `"final": true` es la que abre la puerta. La navegación ya está generada.

## Pruebas

`LEVELS=japon2,mexico3 godot --headless --fixed-fps 60 --path . res://tests/levels_test.tscn`
