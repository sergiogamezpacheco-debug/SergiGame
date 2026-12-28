# Tienda de armas y cosméticos (v0.50.0)

Botón TIENDA del menú principal. Tres secciones: ARMAS NORMALES, ARMAS LEGENDARIAS y COSMÉTICOS. Una sola moneda, el
Maná, siempre a la vista. No cambia ninguna estadística, ni lo que dan los enemigos, ni otros precios.

## Qué se vende

Todo está en `scripts/progression/shop_config.gd`. **Los precios son provisionales** (`PROVISIONAL`), y la tienda lo dice.

| Artículo | Maná | Cómo se consigue |
|---|---|---|
| AK-47 | 500 | Comprándolo |
| M16 | 600 | Comprándolo |
| Minigun doble | 1200 | Venciendo a Grandullón o comprándola |
| Katana infernal | 1500 | Venciendo al Ronin carmesí o comprándola |
| Brazales Serpiente | 1500 | Venciendo al Guardián Serpentino o comprándolos |
| Las otras seis legendarias | - | De serie, como siempre |
| Dos cosméticos «(PRUEBA)» | 150 | Solo en compilaciones de depuración |

Comprar un arma de jefe no lo da por vencido: su recompensa de Maná sigue pendiente.

## Compras y guardado

- `Progression.buy_item(clase, id)` comprueba el estado, descuenta y escribe el archivo en el momento. Lo que ya se
  tiene no se puede volver a comprar.
- En `Settings.values["progression"]`: `weapons` y `cosmetics` ({id: Maná pagado}) y `cosmetics_on` ({arma: cosmético}).
  `ProgressionData.clean` descarta lo que no valga. Un archivo cortado se recupera de su copia (`.bak`).
- Partidas anteriores a la tienda: conservan el AK-47 y el M16 sin pagar («YA ERA TUYA»).
- NUEVA PARTIDA borra el Maná, pero no las compras.

## Cosméticos

Solo cambian el material: color, textura, brillo y metal. Uno por arma. Para añadir uno basta una línea en `COSMETICS`.
Hoy solo se pintan los fusiles; las legendarias conservan su diseño.

## Pantallas

`scripts/menu/shop_screen.gd`. El arma se ve en 3D y se gira y acerca con los dedos (`weapon_gestures.gd`, compartido con
la personalización). En Armamento, un arma sin comprar no se puede equipar y tiene un botón que lleva a la tienda.

## Pruebas

`godot --headless --fixed-fps 60 --path . res://tests/shop_test.tscn`. Capturas: `tests/capture_shop.tscn`.
