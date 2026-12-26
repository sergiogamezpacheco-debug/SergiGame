# Personaje robot (v0.23.1)

> Ya no se usa: el pedestal muestra al [protagonista](protagonista.md) nuevo. El FBX sigue en
> `assets/models/robot/`; el código que lo animaba (`robot_model.gd`) está en el historial de git.

El robot de Sergio (`assets/models/robot/robot.fbx`, esqueleto de Mixamo) sustituye a Esquirla en
el pedestal del mapa de entrenamiento Ceniza-4. La campaña y el menú siguen con Esquirla.

- **Modelo completo:** `scripts/art/robot_model.gd`. Está en el pedestal de Ceniza-4. El FBX no trae
  animaciones, así que las seis poses se hacen por código girando los huesos.
- **Brazos en primera persona:** los low poly de siempre. Los del robot (v0.23.0) se quitaron porque
  Sergio vio que no pegaban con el estilo del juego.

## Colores

La textura original no existe (Sergio, 2026-12-22), así que los colores definitivos son los del
proyecto: blindaje blanco, estructura grafito, detalles naranjas y ojos cian, un color plano por zona.
`Robot_Base_color.png` conserva ese nombre porque es el que busca el FBX al importarse. La malla
`Stickers` (pegatinas) queda oculta porque no tiene dibujo.
