# Fase 3: carrera por paredes, estamina, impulsos de velocidad y gestos de cámara/disparo

Motor: Godot 4.8. **Todos los valores numéricos son provisionales** y se ajustan en el juego
(menú "II" > Ajustes de prueba) para probarlos en el móvil antes de fijarlos.

## 1. Conflictos técnicos y cómo se resuelven

| Conflicto | Solución |
| --- | --- |
| El mismo dedo debe poder ser "disparar" o "solo cámara" | Al tocar, el gesto queda **pendiente**. Si el dedo se mueve más del 2,5 % del alto de pantalla antes de 0,3 s, pasa a **modo B (solo cámara)**. Si se queda quieto 0,3 s, pasa a **modo A (disparar)**. Una vez decidido, el modo queda bloqueado hasta levantar el dedo. |
| Que distinguir los gestos no retrase la cámara | La cámara gira desde el primer píxel, también mientras el gesto está pendiente. El único retraso es el inicio del disparo en modo A (0,3 s), que es justo lo que diferencia mantener de arrastrar. |
| Disparos accidentales | Un toque rápido no dispara. El modo B nunca dispara aunque luego el dedo se quede quieto. |
| Cambio respecto a la Fase 2 | En la Fase 2 el disparo salía al apoyar el dedo. Ahora, por esta especificación, hay que mantener 0,3 s. |
| Pulsación mantenida que acaba entre dos fotogramas | Al levantar el dedo se comprueba si ya se cumplió el tiempo; si es así, el disparo se ejecuta igualmente. |
| Un segundo dedo sobre el botón de salto mientras otro desliza | Se ignora (antes caía en la zona de cámara y empezaba un gesto). |
| Engancharse a paredes por accidente | Solo las paredes marcadas como válidas (cian en la sala de pruebas) activan la carrera. |
| Seguir enganchado sin estamina | Al agotarse: 0,3 s de impulso residual, se separa de la pared y cae. No se vuelve a enganchar hasta tocar el suelo. |
| Perder la velocidad extra al terminar | Se conserva completa 2,5 s y baja de forma gradual en 2 s más. En el aire sin tocar el joystick se mantiene la inercia. |
| Velocidad infinita al encadenar | Los impulsos se suman a la velocidad que se trae, con un tope de 40 m/s. El gasto rápido de estamina limita la repetición. |
| Micro-deslizamientos con la estamina casi a cero | Mínimo de 10 puntos para empezar a deslizar o a correr por la pared. |

## 2. Velocidad e impulsos

- Correr: 10 m/s.
- Deslizar: suma +12 m/s a la velocidad que se traiga (andando, unos 22 m/s) y pierde 4 m/s cada segundo, sin bajar de 14.
- Wall-run (es el "deslizarse por las paredes", confirmado por Sergio): suma +8 m/s a la velocidad de entrada, con un mínimo de 14 (llegando andando, unos 22 m/s; llegando de un deslizamiento, unos 27).
- Al terminar cualquiera de los dos, la velocidad extra se mantiene 2,5 s y se pierde en 2 s más.
- Encadenar suma: deslizar, saltar y engancharse a una pared da más velocidad que llegar andando, y saltar de pared a pared vuelve a sumar.
- En el HUD se muestra la velocidad en m/s (pasa de blanco a naranja cuanto más rápido vas).

## 3. Estamina

| Valor (provisional) | Actual | Efecto |
| --- | --- | --- |
| Gasto deslizando | 55 /s | Unos 1,8 s de deslizamiento con la barra llena |
| Gasto en pared | 60 /s | Unos 1,7 s de wall-run con la barra llena |
| Recuperación total | 4,5 s | Sin espera previa |
| Mínimo para empezar | 10 | Evita micro-deslizamientos |

La barra está encima del botón de salto: azul, naranja por debajo del 25 % y parpadea en rojo al agotarse.

## 4. Optimización para móvil

- Renderizador Compatibility (OpenGL ES 3), sin sombras dinámicas ni antialiasing.
- Efectos de impacto reutilizados de una reserva fija (sin crear ni destruir nodos al disparar).
- Toda la entrada táctil se procesa por eventos, sin sondeo por fotograma salvo el temporizador del gesto.

## 5. Pendiente

- **Saltar durante el wall-run**: ahora separa de la pared con un salto (provisional, necesario para encadenar paredes). No estaba en la especificación.
- **Toque rápido**: no dispara. Hay un ajuste para que dispare un tiro (útil para semiautomáticas).
- **Pantallas de 120 Hz**: la física va a 60 Hz. Activar la interpolación suavizaría el movimiento, pero añadiría latencia a la cámara; pendiente de medir en un móvil real.
- Ajustar todos los valores probando en el móvil.
