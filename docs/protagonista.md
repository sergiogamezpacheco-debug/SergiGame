# Protagonista: soldado robot

Sustituye a la Esquirla de cajas (v0.6) y al robot FBX del pedestal (v0.23). Conserva el nombre Esquirla.
Hecho por código a partir de la referencia de Sergio, sin letras ni firmas: solo galones, triángulos y rayas.

| Archivo | Qué es |
| --- | --- |
| `scripts/art/facet_builder.gd` | Junta piezas facetadas en una malla con color por vértice y cantos más claros |
| `scripts/art/protagonist_mesh.gd` | Las mallas: 16 partes del cuerpo, brazos de primera persona y manchas de aceite |
| `scripts/art/protagonist_model.gd` | Cuerpo entero articulado y sus 9 animaciones |
| `scripts/art/first_person_body.gd` | Tus piernas y tronco en partida, movidos por lo que haces |
| `scripts/art/first_person_arms.gd` | Brazos en primera persona |

## Animaciones

Reposo, carrera, salto, doble salto (voltereta), caída, aterrizaje, deslizar, carrera por pared e impacto.
Cada pose da los ángulos de las articulaciones y el cuerpo va hacia ellos con suavidad. Con los pies
en el suelo, la altura de la cadera se calcula para que las suelas lo toquen.

En primera persona no hay voltereta (marearía): el doble salto encoge las piernas. El cuerpo va 26 cm
por detrás de la cámara, así que mirando al frente no tapa nada; al deslizar asoma la pierna estirada.
Nada de esto bloquea ni retrasa una acción.

## Aceite

Igual que los enemigos mecánicos (`Gore.player_hit`, `player_drip`, `player_wrecked`):

- **Golpe:** chorro de aceite y chispas hacia el lado del que viene, manchas en el suelo y alguna
  salpicadura en los bordes de la visera (2, 4 o 6 como mucho, según "Efectos visuales").
- **Malherido** (por debajo del 70, 45 y 22 % de vida): gotea cada vez más y se manchan los antebrazos.
  Al recuperar la vida se detiene.
- **Al caer:** reventón y charco donde estabas.

Capturas: `tests/capture_protagonist.tscn` y `tests/capture_body.tscn` (HUD=1 deja la interfaz).
Pruebas: en `foundry_test` (poses, cuerpo y brazos) y `gore_test` (aceite).

## Skin Angry Shark (v0.51.0)

`scripts/art/angry_shark_mesh.gd` construye las mismas partes que `ProtagonistMesh` con otras formas, así que valen todas las
animaciones. Las marcas (dientes, fauces, letras, tiburón, PMC) y el desgaste salen de la imagen de referencia con
`tools/gen_angry_shark.py`. 13.224 triángulos, frente a 16.648 del aspecto de serie. `ProtagonistMesh.worn_skin()` dice cuál se lleva.
Otra skin: su archivo de piezas, su caso en `ProtagonistMesh.part` y su línea en `ShopConfig.COSMETICS`.

## Skin Unicornio (v0.59.0)

De la imagen de Sergio (el nombre y el precio son propuestas). Malla en `scripts/art/unicorn_mesh.gd` y pegatinas en
`tools/gen_unicornio.py`. Mismas articulaciones y animaciones. La cola va en la articulación de la antena, que esta skin no
lleva: cuelga a plomo, ondea y se levanta al deslizar. La espalda no sale en la imagen, así que es una propuesta.
Pruebas y capturas: las de Angry Shark con `SKIN=unicornio` (`guns_test`, `capture_guns`).

## Skin Reactor Nuclear (v0.62.0)

De la imagen de Sergio (el nombre es el suyo; el precio, 1.000, una propuesta). Malla en `scripts/art/reactor_mesh.gd`, y símbolos,
PMC, franjas, líquido y tela en `tools/gen_reactor.py`. 15.429 triángulos. Reactor y mangueras van con el tronco. La tela va en la
articulación de la antena: cuelga a plomo y el muslo izquierdo la empuja, para no atravesarla. Pruebas y capturas: `SKIN=reactor`.

## Skins Payaso PMC, Peaky PMC y Alien PMC (v0.66.0)

De las tres imágenes de Sergio. Mallas en `scripts/art/clown_mesh.gd`, `peaky_mesh.gd` y `alien_mesh.gd`, con las piezas comunes
en `skin_kit.gd` y las marcas en `tools/gen_skins_pmc.py`. 15.487, 9.700 y 11.030 triángulos. Precio propuesto: 1.000 cada una.
La segunda se llama Peaky PMC, y no como en la imagen, porque «Peaky Blinders» es una marca de una serie.
El faldón del payaso y los del abrigo van en la articulación de la antena: cuelgan a plomo, se apartan de las piernas y no se
hunden en el suelo (`ProtagonistModel.HANGING`). Pruebas y capturas: `SKIN=payaso`, `SKIN=peaky` o `SKIN=alien`.
