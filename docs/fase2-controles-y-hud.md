# Fase 2: controles táctiles y HUD

Motor: **Godot 4.8** (renderizador Compatibility, para la máxima compatibilidad en Android).
Todo lo de esta fase es provisional en lo visual; lo que se valida es el **funcionamiento real** de los controles.

## 1. Cómo se integran los controles

Hay un único repartidor de dedos (`scripts/ui/touch_router.gd`). Cada dedo que toca la pantalla
se asigna al primer control cuya zona lo contiene, por este orden de prioridad:

1. Rueda de armas (arriba a la derecha)
2. Botón rectangular de salto / deslizamiento (abajo en el centro)
3. Joystick de movimiento (abajo a la izquierda)
4. Zona de cámara y disparo (todo lo demás a partir del 42 % del ancho)

Ese dedo queda **ligado a ese control hasta que se levanta**, aunque se salga de su zona, y ningún
otro control puede quitárselo. Cada control atiende a un solo dedo a la vez. Con eso, pulgar
izquierdo, pulgar derecho y un tercer o cuarto dedo funcionan a la vez sin interferencias.

Los eventos se procesan **en el mismo instante en que llegan** (no se espera al siguiente fotograma):
el primer disparo sale al apoyar el dedo, el joystick escribe la dirección en el jugador en el propio
evento, y un toque que empieza y termina dentro del mismo fotograma sigue contando.

## 2. Conflictos técnicos detectados y cómo se resuelven

| Conflicto | Solución aplicada |
| --- | --- |
| Distinguir toque corto (salto) de mantener (deslizar) sin retrasar el salto | El salto sale al **levantar** el dedo si la pulsación fue más corta que el umbral (170 ms, ajustable). No hay temporizador añadido: el único tiempo es lo que dura el toque (50-120 ms normalmente). Si el dedo sigue apoyado al llegar al umbral, empieza el deslizamiento. |
| El doble salto no debe esperar | La segunda pulsación, si llega en el aire dentro de la ventana de doble toque (450 ms, ajustable), hace el doble salto **al apoyar** el dedo, sin esperar a soltarlo. |
| Un dedo que cruza de zona activaría otro control | Propiedad de dedo: el control que recibe el toque lo conserva hasta que se levanta. |
| Dos dedos sobre el mismo control | Un control ocupado no acepta otro dedo; ese dedo pasa a la siguiente zona válida. |
| Toques que se pierden si la app pierde el foco | Al perder el foco o abrir un menú se sueltan todos los controles (se para el disparo, el movimiento y el deslizamiento). |
| Botones de menú dentro de la zona de juego | Zonas reservadas: los toques sobre el botón de pausa o los paneles no llegan a los controles. |
| Diferentes resoluciones | Posiciones guardadas como fracción de pantalla y tamaños relativos al lado corto; los controles se recolocan para no salirse nunca de la pantalla. |
| Diagonal más lenta o más rápida | El joystick se limita a un círculo: la diagonal a fondo da exactamente la misma velocidad que recto. |
| Cámara con retraso | Rotación aplicada en el evento de arrastre, sin suavizado ni aceleración. |

## 3. Interpretaciones que he tomado (revisar)

Estas decisiones no estaban cerradas en el encargo. Las he implementado de la forma más fiel posible
y se pueden cambiar en ajustes o en código:

- **"Joystick" de cámara**: por defecto la cámara sigue al dedo (arrastre directo, como un touchpad),
  que es lo que permite apuntar con precisión. En ajustes hay un modo "joystick de velocidad",
  donde la distancia al punto de apoyo marca la velocidad de giro.
- **Doble salto**: se exige que las dos pulsaciones sean rápidas (ventana de 450 ms), tal como dice
  el encargo. Esto impide hacer el segundo salto en lo alto de un salto largo. Si se prefiere más
  libertad, se puede ampliar la ventana en ajustes.
- **Tocar la zona derecha siempre dispara**: es lo que pide el diseño, pero significa que no se puede
  girar la cámara sin disparar. Habrá que decidir en la Fase 4 si eso es un problema (munición,
  sigilo, enemigos que reaccionan al ruido).
- **Rueda de armas**: soltar sin arrastrar cancela y deja el arma actual.
- **Joystick de movimiento**: fijo por defecto, con un área de toque mayor que el dibujo. Opción de
  joystick flotante (aparece donde tocas) en ajustes.
- **Armas provisionales**: Pistola (semi), Escopeta (semi), Fusil (auto) y Lanzador (semi), todas
  con disparo instantáneo, solo para probar el control.

## 4. Personalización del HUD

Menú de pausa (botón "II", arriba a la izquierda):

- Sensibilidad de cámara, invertir eje vertical, modo de cámara.
- Transparencia general.
- Umbral de pulsación para deslizar y ventana del doble salto.
- Joystick flotante, mostrar FPS.
- **Editar controles**: toca un control para elegirlo, arrástralo para moverlo y ajusta su tamaño
  (60 %-180 %) y opacidad. Se guarda en el dispositivo.
- Repetir tutorial y restablecer todo.

## 5. Tutorial

Se lanza la primera vez. Cada paso solo avanza cuando el jugador hace la acción:

1. Movimiento (recorrer 8 m)
2. Cámara y disparo (derribar 3 dianas)
3. Salto
4. Doble salto
5. Deslizamiento (0,6 s deslizando; hay un túnel bajo para practicar)
6. Selección de armas

Se puede saltar y repetir desde el menú.

## 6. Pruebas

Ver el apartado de pruebas en el README y el resultado de la última ejecución de GitHub Actions.
