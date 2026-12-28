# Pistola pesada y escopeta de corredera (v0.51.0)

Dos armas convencionales más, sobre el mismo sistema que el AK-47 y el M16 (`Rifle`, `RifleConfig`, `RifleModel`). No
cambian controles, movimiento, ruleta, legendarias ni fusiles. Se compran en la tienda y se equipan en Armamento.

## Valores
En `scripts/weapons/rifle_config.gd`. Son provisionales.

| | Pistola pesada | Escopeta de corredera |
|---|---|---|
| Tipo | Secundaria | Principal |
| Daño | 65 por bala | 100 (8 perdigones de 12,5) |
| Disparos por segundo | 2 | 1 |
| Munición | 7 | 6 |
| Recarga | 1,6 s | 0,55 s por cartucho |
| Dispersión | 0,12° (1,2° si se insiste) | cono de 4,2° |
| Subida de la mira | 2,6° | 4,6° |
| Alcance | 90 m; daño completo hasta 24 m, 50 % desde 55 m | 40 m |

«Principal» y «secundaria» (`slot`) es solo una etiqueta: todavía no limita lo que se lleva equipado.

## La escopeta
- Los ocho rayos salen en el mismo disparo, repartidos por un cono fijo. Cada perdigón hace siempre 12,5: lo que baja
  con la distancia es cuántos dan (media medida: 8 a 3 m, 6 a 8 m, 3 a 14 m, algo más de 1 a 22 m).
- La corredera es un estado de verdad (`pumped`): empieza 0,2 s tras el disparo, dura 0,42 s, expulsa el cartucho al
  abrirse y hasta que acaba no se puede disparar. Si se cambia de arma a medias, se termina al volver a sacarla.
- Los cartuchos cuentan de uno en uno. Disparar corta la recarga si hay alguno dentro. Si estaba vacía, antes se monta y
  el disparo sale solo. Cambiar de arma conserva los que ya habían entrado.

## Modelos y sonidos
- `tools/gen_pistol_shotgun.py` genera los `.glb` y sus texturas a partir de las fotos de referencia: pistola 5.314
  triángulos, escopeta 6.352, un material y dos texturas de 1024 px cada una. Animaciones: `pistol_model.gd` y `shotgun_model.gd`.
- `tools/gen_pistol_shotgun_sounds.py`: grabaciones de dominio público (CC0), con las fuentes en el propio archivo.

## Accesorios
Los modelos traen los mismos puntos de anclaje, pero ningún accesorio les vale (`rifles` en `AccessoryConfig.LIST`). Para
hacer uno compatible: añadir el arma a esa lista y sus piezas a `accesorios_<arma>.glb`. En cuanto haya uno, el arma
entra sola en la personalización (`Rifle.customizable`).

## Pruebas
`godot --headless --fixed-fps 60 --path . res://tests/guns_test.tscn`. Capturas: `tests/capture_guns.tscn`.
