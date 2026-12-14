# Fase 3: carrera por paredes, estamina y gestos de cámara/disparo

Motor: Godot 4.8. Los valores numéricos de estamina son **provisionales** y se pueden ajustar
en el juego (menú "II" > Ajustes de prueba) para probarlos antes de fijarlos.

## 1. Conflictos técnicos y cómo se resuelven

| Conflicto | Solución |
| --- | --- |
| El mismo dedo debe poder ser "disparar" o "solo cámara" | Al tocar, el gesto queda **pendiente**. Si el dedo se mueve más del 2 % del alto de pantalla antes de 120 ms, pasa a **modo B (solo cámara)**. Si se queda quieto 120 ms, pasa a **modo A (disparar)**. Una vez decidido, no cambia hasta levantar el dedo. |
| Que distinguir los gestos no retrase la cámara | La cámara gira desde el primer píxel también mientras el gesto está pendiente. El único retraso es el inicio del disparo en el modo A (120 ms). Es inevitable: es justo lo que diferencia "mantener" de "arrastrar". |
| Disparos accidentales | Un toque rápido no dispara. El modo B nunca dispara aunque luego el dedo se quede quieto. |
| Cambio a la Fase 2 | En la Fase 2 el disparo salía al apoyar el dedo. Ahora, por esta especificación, hay que mantener 120 ms. |
| Pulsación mantenida que acaba entre dos fotogramas | Al levantar el dedo se comprueba si ya se había cumplido el tiempo; si es así, el disparo se ejecuta igualmente. |
| Engancharse a paredes por accidente | Solo las paredes marcadas como válidas (color cian en la sala de pruebas) activan la carrera. Columnas y plataformas no. |
| Seguir enganchado sin estamina | Al agotarse: 0,3 s de impulso residual, luego se separa de la pared y cae. No se vuelve a enganchar hasta tocar el suelo. |
| Velocidad extra que se pierde al aterrizar o al soltar el joystick | Tras la carrera se conserva +4 m/s durante 2 s y desaparece en 1,5 s más. En el aire sin tocar el joystick se mantiene la inercia. |
| Micro-deslizamientos con la estamina casi a cero | Hace falta un mínimo de 10 puntos para empezar a deslizar o a correr por la pared (provisional). |

## 2. Carrera por paredes

- Automática: en el aire, al tocar una pared válida y moviéndose a lo largo de ella.
- Dirección: la que traía el jugador, proyectada sobre la pared (si llega de frente, hacia donde mira la cámara).
- Velocidad: 14 m/s (correr = 10 m/s). La gravedad se anula durante la carrera.
- Se puede mirar y disparar con normalidad. No hay animaciones que bloqueen nada; solo una ligera inclinación de cámara.
- Termina al agotarse la estamina, al acabarse la pared, al tocar el suelo o al empujar el joystick hacia fuera de la pared.

## 3. Estamina

- Solo la gastan el deslizamiento y la carrera por paredes.
- Recuperación sin espera previa, de 0 a 100 en 4,5 s.
- Barra encima del botón de salto; se vuelve naranja por debajo del 25 % y parpadea en rojo al agotarse.

| Valor (provisional) | Actual | Efecto |
| --- | --- | --- |
| Gasto deslizando | 25 /s | 4 s de deslizamiento con la barra llena |
| Gasto en pared | 35 /s | Unos 2,9 s de carrera con la barra llena |
| Recuperación total | 4,5 s | Dentro del rango pedido (4-5 s) |
| Mínimo para empezar | 10 | Evita micro-deslizamientos |

## 4. Decisiones pendientes

- **Saltar durante la carrera por paredes**: ahora mismo separa de la pared con un salto (provisional, para que el botón no quede muerto). No estaba en la especificación.
- **Toque rápido en la zona derecha**: no dispara. Hay un ajuste para que dispare un tiro (útil para semiautomáticas).
- **Valores de estamina** y **tiempo de mantener para disparar (120 ms)**: hay que ajustarlos probando en el móvil.
