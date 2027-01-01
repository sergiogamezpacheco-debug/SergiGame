# Accesorios de las armas convencionales (v0.48.0, ampliados en la v0.56.0)

Veintiséis accesorios en seis categorías. El AK-47 y el M16 conservan sus quince; los demás y la tabla por arma están en
[arsenal-ampliado.md](arsenal-ampliado.md). Se eligen desde la v0.49.0 en el menú de
personalización: ver [personalizacion.md](personalizacion.md). Desde la v0.56.0 se compran ahí mismo con Maná (`ShopConfig.ACCESSORIES`). Sin accesorios, los fusiles son los de la v0.47.0.

## Ficha
Todo está en `scripts/weapons/accessory_config.gd` (`AccessoryConfig.LIST`): nombre, categoría, armas, punto de
anclaje, piezas que sustituye, valores que cambia, efectos, ventajas y desventajas. Los valores son provisionales.
Las proporciones de varios accesorios se suman antes de aplicarse.

## Uso desde el código
- `Rifle.attach("silenciador")` lo pone en su hueco y quita el que hubiera; falso si no le vale al arma.
- `Rifle.detach("canon")` y `Rifle.detach_all()` devuelven la pieza de fábrica.
- `AccessoryConfig.options("m16", "mira")` da los que admite un arma en un hueco.
- Antes de jugar, `RifleModel.prepare_accessories(arma)` carga modelos y texturas.

## Miras
Hay botón de apuntar desde la v0.65.0 (un toque apunta y otro baja desde la v0.67.0). Sin usarlo, con una mira puesta, el arma sube al ojo mientras se mantiene el disparo y baja sola 0,7 s
después del último. La cámara se acerca y el gesto de girar se reduce en la misma proporción. Al recargar, baja.

## Añadir
- **Un accesorio:** su línea en `LIST` y su modelo, con el mismo nombre, en
  `tools/gen_common_accessories.py` (en `tools/gen_accessories.py` los del AK-47 y el M16). Su imagen
  del menú sale de `tools/render_accessory_icons.tscn`.
- **Un arma:** su ficha en `RifleConfig.RIFLES` y su nombre en `rifles`. Una forma propia de un accesorio va en el
  modelo del arma como `x_<accesorio>`.

Modelos y texturas: `tools/gen_accessories.py`. Retículas: `tools/gen_reticles.py`. Disparos con silenciador:
`tools/gen_rifle_sounds.py`, a partir de las mismas grabaciones CC0.

## Pruebas
`tests/accessories_test.tscn` (153 comprobaciones, en CI; `ONLY=fit,sights...` para algunas). Capturas: `tests/capture_accessories.tscn`.
