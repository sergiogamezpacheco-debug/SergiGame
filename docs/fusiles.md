# Fusiles convencionales: AK-47 y M16 (v0.47.0)

Fase 1 del arsenal convencional. Los dos fusiles usan el sistema de armas de siempre (`WeaponController`,
`Weapon`, botón de recarga y botón redondo de acción especial). No tienen precio, mejoras ni bloqueo:
se equipan en Armamento. La reserva de balas es infinita, como en el resto del juego.

## Valores
Todos están en `scripts/weapons/rifle_config.gd` (`RIFLES`), explicados uno a uno. Son provisionales.

| | AK-47 | M16 semi | M16 ráfaga | M16 auto |
|---|---|---|---|---|
| Daño por bala | 20 | 14 | 14 | 14 |
| Disparos por segundo | 9 | hasta 8 | 15 (3 balas y 0,2 s de pausa) | 12 |
| Dispersión inicial | 0,45° | 0,05° | 0,10° | 0,16° |
| Dispersión máxima | 2,4° | 1,1° | 1,1° | 1,1° |
| Subida de la mira por disparo | 0,80° | 0,30° | 0,28° | 0,34° |
| Daño completo hasta | 28 m | 60 m | 60 m | 60 m |
| Daño mínimo | 55 % a 70 m | 75 % a 120 m | igual | igual |
| Alcance | 110 m | 170 m | 170 m | 170 m |
| Cargador | 30 | 30 | 30 | 30 |
| Recarga (con balas / vacío) | 1,7 / 2,2 s | 1,5 / 1,9 s | igual | igual |

## Archivos
- `rifle.gd`: lo común (disparo, modos, ráfaga, dispersión, retroceso, recarga). `ak47.gd` y `m16.gd` solo ponen su ficha.
- `rifle_model.gd`: piezas, animaciones, manos y fogonazo. `shell_casings.gd`: casquillos, siempre los mismos reutilizados.
- `assets/models/rifles/`: hechos con `tools/gen_rifles.py` a partir de las fotos de referencia de Sergio.
- `assets/sounds/`: recortados con `tools/gen_rifle_sounds.py` de grabaciones reales CC0 de OpenGameArt
  ([disparos](https://opengameart.org/content/the-free-firearm-sound-library), [recarga](https://opengameart.org/content/gun-reload-sounds)).

## Preparado para accesorios (todavía no hay ninguno)
- `RifleConfig.SLOTS`: mira, cañón, culata, cargador, empuñadura y otros. Cada hueco tiene su pieza suelta
  en el modelo (menos "otros") y un punto de anclaje `ancla_<hueco>`.
- `RifleConfig.ATTACHMENTS` está vacío. Un accesorio será una entrada con su hueco, sus fusiles compatibles y
  lo que suma o multiplica; `Rifle.stat()` ya lo aplica a cualquier valor.
- Falta para la fase que lo pida: los modelos de los accesorios, cambiarlos en el arma, guardarlos y su menú.

## Pruebas
`tests/rifles_test.tscn` (108 comprobaciones, en CI; `ONLY=ak,burst,...` para algunas).
Capturas: `tests/capture_rifles.tscn` (`ONLY=ak47|m16|menu`, `LEVEL=foundry|nivel1...`).
