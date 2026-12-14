# FPS móvil frenético: Fase 1, concepto y planificación

Dec 14, 2026 · @Sergio

> Nota posterior: Sergio eligió **Godot 4** como motor al empezar la Fase 2 (14/12/2026).

El concepto es viable en móvil si el control táctil se diseña desde cero para la velocidad, no adaptado de un shooter de consola. Recomendación de motor: Unity 6 con URP, con Godot 4.6 como alternativa gratuita. No se fija ninguna mecánica definitiva hasta resolver las preguntas abiertas.

## Análisis del concepto

La tensión central del proyecto es esta: un FPS frenético exige moverse, apuntar y disparar a la vez, y en una pantalla táctil solo hay dos pulgares. Todo el diseño debe partir de resolver ese conflicto.

**Lo que juega a favor**

- Los juegos de partidas cortas e intensas encajan bien con el uso del móvil (sesiones de 2 a 10 minutos).
- Un estilo visual estilizado o low-poly es barato de renderizar y, además, refuerza la legibilidad a alta velocidad.
- Hay poca competencia directa: casi todos los FPS móviles son tácticos o battle royale, no arcade de alta velocidad.
- El giroscopio permite apuntar con precisión sin ocupar el pulgar derecho, algo que ningún mando tiene por defecto.

**Lo que juega en contra**

- Apuntar con el dedo es más lento e impreciso que con ratón. Si el juego exige puntería fina a gran velocidad, será frustrante.
- Cada acción nueva (salto, dash, deslizamiento, cambio de arma, ataque cuerpo a cuerpo, disparo alternativo) tiende a convertirse en un botón. Eso choca con la regla de no llenar la pantalla.
- Los pulgares tapan parte de la pantalla justo donde ocurre la acción.
- El rendimiento varía muchísimo entre dispositivos, y la sensación de velocidad depende de mantener una tasa de imágenes estable.

**Consecuencia para el diseño**

El juego no debería medir la habilidad por la precisión de puntería pura, sino por la gestión del movimiento, la elección de objetivo y la combinación de acciones. La puntería puede tener asistencia generosa y opcional, y la profundidad venir de otro sitio. Esta es una propuesta, no una decisión: se confirma en las preguntas abiertas.

**Sobre la originalidad**

ULTRAKILL sirve de referencia por su ritmo, pero sus elementos más reconocibles conviene no repetirlos tal cual: el ranking de estilo con letras, curarse con la sangre del enemigo, desviar proyectiles con el puño o lanzar monedas para hacer rebotar disparos. El proyecto necesita su propio gancho central (una mecánica, un tema o un sistema de recompensa) que lo distinga. Definirlo es la pregunta abierta más importante.

## Riesgos técnicos y de diseño

Los tres riesgos que más pueden hundir el proyecto son la puntería táctil, la latencia de control y el calor del dispositivo. Los tres se deben validar con prototipos antes de producir contenido.

| Riesgo | Tipo | Por qué importa | Propuesta |
| --- | --- | --- | --- |
| Apuntar con el dedo a alta velocidad | Diseño | Si la puntería es la habilidad principal, el jugador se frustra | Giroscopio opcional, asistencia de apuntado configurable, enemigos legibles y grandes |
| Demasiadas acciones para pocos botones | Diseño | Rompe la regla de no llenar la pantalla | Gestos (deslizar para dash), botones contextuales, acciones combinadas en un mismo botón |
| Latencia entre toque y respuesta | Técnico | La regla 1 exige respuesta inmediata | Leer el input cada fotograma, nada de animaciones que retrasen la acción, objetivo de 60 fps estables |
| Calentamiento y bajada de rendimiento | Técnico | Tras 10 a 15 minutos muchos móviles reducen la frecuencia del procesador | Presupuesto gráfico estricto, opción de 30/60/120 fps, pruebas largas en dispositivos reales |
| Fragmentación de Android | Técnico | Miles de GPUs y drivers distintos, con fallos difíciles de reproducir | Probar desde el principio en un móvil de gama baja, media y alta |
| Física a gran velocidad | Técnico | A altas velocidades el jugador atraviesa paredes o se engancha en esquinas | Controlador de personaje propio (cinemático), detección continua de colisiones |
| Mareo por movimiento | Diseño | Velocidad, saltos y temblor de cámara en pantalla pequeña marean | Ajustes de campo de visión, temblor de cámara y balanceo de arma |
| Pulgares que tapan la acción | Diseño | Información crítica oculta bajo los dedos | HUD en los bordes superiores y centro, controles reubicables |
| Estamina en un juego de libertad | Diseño | Un límite de estamina puede contradecir la filosofía de no limitar al jugador | Si se usa, que se recargue muy rápido o se recupere combatiendo; se decide en la Fase 3 |
| Parecerse demasiado a ULTRAKILL | Diseño y legal | Riesgo de juego derivado y de problemas con tiendas o comunidad | Definir un gancho propio y una estética propia antes de la Fase 4 |
| Alcance del proyecto | Producción | Un FPS completo es mucho trabajo para un equipo pequeño | Construir una sola sala de pruebas jugable antes de ampliar |

## Motor recomendado

Recomiendo Unity 6 con el pipeline URP. Es el motor con más recorrido en juegos 3D para móvil, sus herramientas de perfilado en dispositivo son maduras y es gratis mientras el proyecto no supere 200.000 USD de ingresos o financiación anual. Si se prefiere código abierto y cero dependencia de una empresa, Godot 4.6 es una alternativa seria, aunque su 3D en móvil está menos probado.

| Motor | Coste y licencia | Soporte móvil | Encaje con este proyecto |
| --- | --- | --- | --- |
| [Unity 6](https://unity.com/products/pricing-updates) (URP) | Personal gratis por debajo de 200.000 USD; Pro desde 2.310 USD al año. La tasa por instalación (Runtime Fee) se [canceló](https://unity.com/en/blog/unity-is-canceling-the-runtime-fee) | Muy maduro en Android e iOS, perfilador en dispositivo, sistema de input táctil completo | El mejor equilibrio entre rendimiento, herramientas y documentación. C# como lenguaje |
| [Godot 4.6](https://godotengine.org/article/godot-mobile-update-apr-2026/) | Gratis y de código abierto (MIT), sin regalías | Mejorando rápido: en 2026 redujeron la tasa de cierres en Android de cerca del 4% a menos del 1%, pero la variedad de drivers sigue siendo un problema reconocido | Bueno si se valora la libertad de licencia; más trabajo propio en optimización 3D móvil |
| [Unreal Engine 5](https://www.unrealengine.com/blog/we-are-updating-unreal-engine-twinmotion-and-realitycapture-pricing-in-late-april) | Gratis hasta 1 millón USD de ingresos brutos por juego; después, 5% de regalías | Posible, pero pesado: builds grandes y alto consumo en gama media y baja | Desaconsejado: su potencia gráfica no compensa el coste en rendimiento móvil |

La elección final depende de la experiencia de Sergio y del equipo. Si alguien ya domina uno de estos motores, eso pesa más que las diferencias de la tabla. Sea cual sea el motor, el controlador de movimiento del jugador debería ser propio y no basado en físicas genéricas, para tener control total sobre la sensación de velocidad.

## Estructura de desarrollo

Mantengo las cinco fases propuestas, con un ajuste: la Fase 2 necesita un personaje de prueba mínimo, porque unos controles no se pueden evaluar sin algo que mover. Todo se construye sobre una única sala de pruebas en geometría básica (greybox) que crece fase a fase.

1. **Fase 1: Concepto y planificación** (este documento)
   - Entregable: análisis, riesgos, motor y plan.
   - Criterio de salida: Sergio responde las preguntas abiertas y confirma el motor.
2. **Fase 2: Controles táctiles y HUD**
   - Entregable: proyecto base en el motor elegido, sala de pruebas, joystick virtual, cámara táctil (y giroscopio si se decide), botones reubicables, HUD mínimo, menú de ajustes de sensibilidad.
   - Movimiento provisional muy simple, solo para probar los controles.
   - Criterio de salida: probado en al menos dos móviles reales, latencia percibida nula, nadie se queda sin pulgares para las acciones básicas.
3. **Fase 3: Movimiento, físicas y estamina**
   - Entregable: controlador de personaje propio con las acciones de movimiento acordadas, sistema de estamina (si se confirma), sensación de velocidad (campo de visión, sonido, efectos).
   - Criterio de salida: recorrer la sala de pruebas resulta divertido sin enemigos.
4. **Fase 4: Combate, armas y enemigos**
   - Entregable: primeras armas, dos o tres tipos de enemigo, sistema de recompensa por habilidad, el gancho propio del juego.
   - Criterio de salida: un combate de 2 minutos en la sala de pruebas es divertido y se puede jugar sin mirar los botones.
5. **Fase 5: Integración, pruebas y optimización**
   - Entregable: un nivel completo (vertical slice), perfilado en gama baja, ajustes gráficos, pruebas con jugadores externos.
   - Criterio de salida: 60 fps estables en el móvil de referencia durante 20 minutos sin calentarse en exceso.

En todas las fases se mide el rendimiento en un móvil real desde el primer día, no al final.

## Preguntas abiertas

Estas respuestas condicionan la Fase 2. Las primeras cinco son las más urgentes.

- [ ] ¿Qué experiencia tenéis con motores y lenguajes? ¿Alguien domina ya Unity, Godot o Unreal?
- [ ] ¿Cuántas personas forman el equipo y cuánto tiempo a la semana dedicáis?
- [ ] ¿Android, iOS o ambos? ¿Qué móviles tenéis para probar?
- [ ] ¿Cómo queréis apuntar: solo táctil, giroscopio opcional, o asistencia de apuntado fuerte?
- [ ] ¿Disparo manual con botón, o disparo automático al tener un enemigo en la mira?
- [ ] ¿Qué acciones de movimiento imagináis (salto, doble salto, dash, deslizamiento, correr por paredes, gancho)? Solo la lista de deseos, sin decidir todavía.
- [ ] ¿Qué papel debería tener la estamina: limitar el movimiento, recompensar el combate, o algo distinto?
- [ ] ¿Tenéis ya una idea para el gancho propio del juego (temática, mecánica estrella, sistema de puntuación)?
- [ ] ¿Estructura de niveles (campaña lineal, arenas por oleadas, modo infinito)?
- [ ] ¿Estilo visual deseado (low-poly, pixelado en 3D, cel shading)?
- [ ] ¿Modelo de negocio (pago único, gratis con anuncios, gratis sin monetizar)? Afecta al diseño desde el principio.
- [ ] ¿Se contempla soporte para mando físico como opción secundaria?

Fuentes consultadas el 14 de diciembre de 2026: [precios de Unity](https://unity.com/products/pricing-updates), [cancelación de la Runtime Fee](https://unity.com/en/blog/unity-is-canceling-the-runtime-fee), [Godot en móvil, abril 2026](https://godotengine.org/article/godot-mobile-update-apr-2026/), [precios de Unreal Engine](https://www.unrealengine.com/blog/we-are-updating-unreal-engine-twinmotion-and-realitycapture-pricing-in-late-april).
