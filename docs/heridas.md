# Heridas visibles y deterioro (v0.28.0)

- `scripts/game/wounds.gd`: coloca las marcas, lleva los estados y las une a los desmembramientos. Lo crea `Fx` y
  lo llama el `WeaponController` con cada impacto que hace daño, entre `Gore` y `Dismember`.
- `assets/textures/heridas.png` (`tools/gen_wounds.py`): 32 marcas, 16 de carne y 16 de metal.

Solo dibuja: no cambia modelos, materiales, vida ni daño. Actúa en los cinco enemigos principales (los que
declaran partes con `Enemy.add_cut`); bestias, Ninja y jefes siguen igual.

| Carne | Metal |
|---|---|
| Soldado, Cazador, Francotirador | Blindado, Dron |

En los de carne, las placas y el arma se abollan en vez de sangrar.

## Colocación

Un rayo busca el punto exacto del modelo visible, no de la cápsula de colisión. La marca se recorta de los
triángulos del propio modelo, así que sigue su forma, y va unida a la parte tocada. Si el disparo roza la cápsula
sin tocar el modelo, cuenta en la parte más cercana. Ojos, núcleos y llamas no se tapan.

## Estados

| Estado | Vida | Carne | Metal |
|---|---|---|---|
| 1 | más del 66 % | Solo las marcas de los impactos | Igual |
| 2 | 66-33 % | Sangre y chorretones | Metal expuesto, grietas, aceite |
| 3 | menos del 33 % | Más heridas, mucha sangre, gotea | Placas abiertas con cables, chispas, calambres, fugas |

El daño añadido sale siempre alrededor de impactos ya recibidos. Varios golpes en el mismo punto agrandan la herida.

## Armas

| Arma | Marca |
|---|---|
| Cañón voltaico | Quemadura ramificada con destello azul (2,6 s) |
| Minigun / Matadora (escopeta) | Agujeros pequeños que se acumulan |
| Lanzamisiles | Cráter chamuscado y metralla alrededor |
| Matadora (sierra) | Tres desgarros paralelos en la dirección del corte |
| Katana infernal | Corte largo al rojo que se enfría en 3 s |
| Hojas gemelas | Cortes finos |
| Infierno líquido | Costra negra con brasas; la quemadura la extiende |
| Brazales Serpiente | Colmillos con veneno verde; el veneno la extiende |
| Burst Cola | Hundimiento con espuma; el reventón, mucho mayor |

## Desmembramientos

`Dismember.sever` avisa a `Wounds.sever`: las marcas de la parte se van con la pieza y desaparecen con ella; las que
cruzan el corte se parten por el mismo plano que el modelo; lo que queda junto al corte se mancha.

## Rendimiento

- Un material y una textura para todo; una malla por parte herida. Reserva fija de mallas.
- Topes según "Efectos visuales": 60, 120 o 190 marcas en total y 16, 30 o 42 por enemigo. Llenos, se quita antes
  la sangre antigua que las heridas.
- De 2 a 5 marcas por fotograma y 1,2 ms como tope; el resto espera. A más de 26 m solo la marca principal; a más
  de 48 m no se dibujan.
- En PC, con 8 enemigos y 480 impactos por segundo: 1,2 ms de media. Sin medir en un móvil.

Pruebas: `tests/wounds_test.tscn` (en la CI). Capturas: `tests/capture_wounds.tscn` (`ONLY=estados KIND=verdugo`).
