# Esquiva lateral (v0.45.0)

Dos botones, uno a cada lado del salto. Un toque es una esquiva de **4,5 m en 0,2 s** hacia ese lado, según hacia dónde
se mira. Gasta el **25 % de la estamina máxima** (decidido por Sergio). Distancia y duración son **provisionales** y se
ajustan en Configuración, Avanzado (`dodge_distance`, `dodge_duration`).

## Funcionamiento

- **Sin tiempo de reutilización ni invulnerabilidad.** Mantener el botón no repite. Si se pulsa durante otra esquiva, los
  recorridos se suman.
- **Estamina:** la barra de siempre, con su recuperación de siempre. Con menos del 25 % no se ejecuta ni gasta nada.
- **Es un desplazamiento aparte** (`Player._update_dodge`): no toca `velocity`. Por eso el salto, el doble salto, el
  deslizamiento, la carrera por paredes y la inercia no cambian.
- **Colisiones:** barre todo el recorrido. Se para en paredes, resbala por las que están en ángulo y sube bordillos bajos.
- **Enemigos:** andando, el jugador sigue pudiendo cruzarlos, como antes. La esquiva se para contra ellos, salvo si ya
  están tocando al jugador (para no dejarlo atascado) o si en ese momento embisten y se dejan atravesar.
- **Carrera por paredes:** esquivar hacia fuera suelta de la pared; contra la pared no mueve, pero gasta estamina.

## Animación (v0.46.0, pedida por Sergio)

`Player.dodge_lean` (-1 izquierda, 1 derecha) la mueve toda: la cámara se ladea 5° sin mover la mira, los brazos se quedan
atrás, la mano libre se abre, las piernas dan una zancada lateral (pose `dodge`) y pasan líneas de velocidad en horizontal.
El ladeo de la cámara y las líneas se quitan con "Efectos de velocidad" en Configuración. Suena un golpe de aire.

## Botones (`scripts/ui/dodge_button.gd`)

- Doble flecha cian. Sin estamina suficiente se ven grises y se van llenando; pulsarlos da un destello rojo.
- Van pegados al salto y lo siguen si se mueve. En el editor de disposición se les puede dar posición y tamaño propios.
- En pantallas 4:3 se estrechan para no pisar el joystick.
- En ordenador, para depurar: Q y E.

Pruebas: `tests/dodge_test.tscn`.
