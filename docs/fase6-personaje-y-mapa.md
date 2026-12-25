# Fase 6: protagonista y mapa de prueba

Propuesta aprobada por Sergio: https://claude.ai/artifact/5YmPfZSBSb9tZreHspht9b

Todo está hecho por código, sin modelos ni texturas importados. Así ocupa poco y va ligero en
móviles, y se puede cambiar sin herramientas externas. Es una primera versión de calidad para
probar, no el arte final.

## Esquirla (protagonista) — `scripts/art/esquirla_model.gd`

> Sustituida por el soldado robot: ver [protagonista.md](protagonista.md).

Corredora en un exoarmazón de fundición reciclado: sin cara (visor de una ranura cian), hombros
anchos, cintura estrecha, aletas de refrigeración en la espalda, placas de deslizamiento y
espolones magnéticos en los talones. Piezas rígidas articuladas (caderas, torso, cabeza, brazos,
antebrazos, piernas), con poses de reposo, carrera, salto, caída, deslizamiento y wall-run.
Las piezas ámbar se calientan con los impulsos. Se exhibe en un pedestal en la estación 1 del
muelle, recorriendo todas sus poses.

## Brazos en primera persona — `scripts/art/first_person_arms.gd`

Guanteletes de metal con dedos segmentados, antebrazo con placa que se pone ámbar y luces de
estamina en la muñeca izquierda. **Reaccionan a todo lo que haces**, sin bloquear nunca una acción:

| Acción | Reacción de los brazos |
| --- | --- |
| Correr | Balanceo proporcional a la velocidad (más rápido en la pared) |
| Girar la cámara | Se quedan un poco atrás (inercia) |
| Moverse de lado | Se ladean |
| Saltar | Suben un instante |
| Caer | Suben según la velocidad de caída |
| Aterrizar | Golpe hacia abajo según la caída |
| Deslizar | La mano izquierda baja hacia el suelo y saca chispas; el arma se inclina |
| Wall-run | Con la pared a la izquierda, la mano se apoya en ella; a la derecha, el brazo del arma se abre |
| Disparar | Retroceso según el arma |
| Cambiar de arma | Bajada y subida de 0,14 s con el modelo nuevo; no retrasa el disparo |
| Impulsos | Las placas del antebrazo se ponen ámbar |
| Estamina | 3 luces cian en la muñeca (las mismas que la barra) |

Cada arma tiene su modelo en su propio archivo (`build_view_model()` en `scripts/weapons/`).
El Dispersor y la Cadena se sujetan con las dos manos. Los cañones de la Cadena giran al disparar.

## Mapa Fundición Ceniza-4 — `scripts/game/foundry_level.gd`

Unos 112 × 64 m.

- **Muelle de carga (aprendizaje)**, 6 estaciones con cartel:
  1. Correr.
  2. Salto y doble salto: zanja de 1,5 m y repisa de 2,6 m. La repisa solo se sube con doble salto.
  3. Deslizar: tres persianas a 1,2 m. Solo se pasan deslizándose.
  4. Wall-run: foso de 3 m junto a la pared ámbar. Si caes, una rampa te devuelve al principio.
  5. Encadenar: dos paredes desplazadas.
  6. Disparar: dianas. Desde aquí, la puerta lleva a la nave.
- **Nave de colada (zona libre)**:
  - Pasarela perimetral a 4 m, a la que se sube por una rampa desde la puerta.
  - Torres de refrigeración de 3, 5 y 7 m.
  - Paredes paralelas y pared larga para wall-run.
  - Torre grúa de 6 m, con una viga-rampa hasta la pasarela.
  - Plataformas a 1,5, 2,5 y 5,5 m.
  - Foso de escoria a −3 m con rampas.
  - Cinta de 40 m para deslizar, con barreras bajas.
- **Tres rutas**: alta (torres, pasarela, grúa), baja (foso) y rápida (cinta, pared larga).
- **Regla de lectura**: solo las paredes con franjas ámbar admiten wall-run.
- **Los enemigos esperan** a que entres en la nave: el muelle es para aprender. Las persianas y las barreras de la cinta solo frenan a la jugadora; los enemigos y las balas las atraviesan.
- **Iluminación**:
  - 8 luces de colores sin sombras y franjas emisivas.
  - Ambiente azulado con niebla y tonemapping fílmico.
  - Materiales de chapa con juntas, rejilla en el suelo, suciedad cerca del suelo y bandas de aviso.

## Efectos de velocidad

- Por encima de unos 18 m/s aparecen líneas en los bordes de la pantalla y el campo de visión se abre hasta 8°.
- Se puede desactivar en ajustes ("Efectos de velocidad").

## Pruebas (automáticas, también en GitHub)

`tests/foundry_test.tscn`, 19 pruebas:

- Aparición en el suelo.
- El suelo no tiene agujeros (rejilla de 2 m).
- Las 8 paredes ámbar admiten wall-run.
- Las persianas solo se cruzan deslizándose.
- La repisa pide doble salto.
- Se puede salir de la zanja.
- 8 reacciones de los brazos.
- Ningún enemigo se atasca, con la jugadora en 4 sitios del mapa.
- Rendimiento de la lógica: unos 3 ms por paso con 10 enemigos, en la CPU del servidor.

Las 115 pruebas anteriores se siguen ejecutando en la sala de pruebas y pasan. Las capturas están
revisadas en Xvfb (renderizado por software).

## Pendiente

- Probar en el móvil: brillo y contraste reales, legibilidad de los carteles y FPS.
- El modelo de Esquirla y los brazos son de bloques: sirven de referencia de proporciones y
  animación. Un modelo detallado necesitaría hacerse en Blender.
- Sonidos propios del mapa (ambiente industrial) y de los brazos (pasos, chispas).
