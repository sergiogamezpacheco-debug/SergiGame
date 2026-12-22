# Personaje robot (v0.23.0)

El robot de Sergio (`assets/models/robot/robot.fbx`, esqueleto de Mixamo) sustituye a Esquirla en
los niveles de entrenamiento y de pruebas. La campaña y el menú siguen con Esquirla.

- **Modelo completo:** `scripts/art/robot_model.gd`. Está en el pedestal de Ceniza-4. El FBX no trae
  animaciones, así que las seis poses se hacen por código girando los huesos.
- **Brazos en primera persona:** `robot_brazo_der.res` y `robot_brazo_izq.res`, recortados del FBX con
  los dedos cerrados por `tools/gen_robot_arms.gd`. Son mallas fijas de 8.199 triángulos cada una.
- **Dónde se decide:** `player.robot_arms` en `scripts/main.gd`.

## Colores provisionales

El FBX pide `Robot_Base_color.png`, que no venía dentro. El archivo con ese nombre que hay en el
proyecto es provisional: un color plano por zona. Para poner la textura original basta con
sustituirlo y volver a mostrar la malla `Stickers` (pegatinas), oculta en `robot_model.gd`.
