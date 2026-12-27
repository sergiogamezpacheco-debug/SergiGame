# Personalización del AK-47 y el M16 (v0.49.0)

Se entra desde ARMAMENTO, con el botón PERSONALIZAR de cada fusil. Las piezas no se compran: son gratis. Los fusiles sí, desde la v0.50.0 (ver [tienda.md](tienda.md)).

## Pantalla (`scripts/menu/customize_screen.gd`)
- **Centro:** el arma en 3D, con lo que lleva puesto. Un dedo la gira y la inclina; dos dedos, la rueda o los botones
  − y + la acercan. La escena es la de `MenuBackground`, modo `customize`: luz neutra, fondo oscuro y distancia
  calculada para que el arma quepa entre los paneles en cualquier pantalla.
- **Izquierda:** valores de fábrica y de ahora, con barras. Una barra más larga siempre es mejor.
- **Abajo:** las cinco categorías y la pieza puesta en cada una.
- **Derecha:** las piezas compatibles y la ficha de la elegida. Tocar una pieza la enseña; EQUIPAR la monta.
- Los textos y la escala de las barras están en `scripts/menu/rifle_stat_text.gd`. Los números de equilibrio siguen
  solo en `AccessoryConfig` y `RifleConfig`.

## Guardado
- `Settings`, valor `rifle_loadouts`: `{"ak47": {"mira": "punto_rojo"}, "m16": {...}}`, en `user://settings.cfg`.
- Se guarda qué piezas lleva cada fusil. Sus efectos se calculan al cargar, así que un cambio de equilibrio llega
  también a lo ya guardado.
- GUARDAR lo escribe. También se guarda solo al cambiar de arma, salir de la pantalla o dejar la aplicación.
  DESHACER vuelve a lo último guardado.
- Al cargar se descarta lo que no exista o no le valga al arma (`AccessoryConfig.clean`).
- Se conserva con una partida nueva y al restablecer los ajustes, como las armas equipadas.
- `WeaponRegistry.create()` monta lo guardado: vale para el menú y para la partida.

## Añadir
Una pieza nueva de `AccessoryConfig.LIST` sale sola en el menú. Su imagen se dibuja con
`tools/render_accessory_icons.tscn`. Si cambia un valor nuevo, hay que darle nombre en `RifleStatText.DEFS`.

## Pruebas
`tests/customize_test.tscn` (en CI; `ONLY=equip,save...` para algunas). La persistencia abre otro proceso del
juego. Capturas: `tests/capture_customize.tscn`.
