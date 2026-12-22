# Personaje robot (v0.23.0)

El robot de Sergio (`assets/models/robot/robot.fbx`, esqueleto de Mixamo) sustituye a Esquirla en
los niveles de entrenamiento y de pruebas. La campaña y el menú siguen con Esquirla.

- **Modelo completo:** `scripts/art/robot_model.gd`. Está en el pedestal de Ceniza-4. El FBX no trae
  animaciones, así que las seis poses se hacen por código girando los huesos.
- **Brazos en primera persona:** `robot_brazo_der.res` y `robot_brazo_izq.res`, recortados del FBX con
  los dedos cerrados por `tools/gen_robot_arms.gd`. Son mallas fijas de 8.199 triángulos cada una.
- **Dónde se decide:** `player.robot_arms` en `scripts/main.gd`.

## Colores

La textura original no existe (Sergio, 2026-12-22), así que los colores definitivos son los del
proyecto: blindaje blanco, estructura grafito, detalles naranjas y ojos cian, un color plano por zona.
`Robot_Base_color.png` conserva ese nombre porque es el que busca el FBX al importarse. La malla
`Stickers` (pegatinas) queda oculta porque no tiene dibujo.
