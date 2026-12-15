# Fase 4: armas, combate y enemigos

Propuestas completas (8 armas, 7 enemigos): https://claude.ai/artifact/A1mJR3xnrXnQAp35o7KmFE

Decisiones de Sergio: munición infinita, la vida se recupera con el tiempo (por ahora), al morir
reapareces. Sergio delegó la elección de armas y enemigos ("elige variados") e irá añadiendo armas.
**Todos los números son provisionales** y están al principio de cada archivo.

## Armas

| Arma | Tipo | Idea | Valores iniciales |
| --- | --- | --- | --- |
| Pulsador | Semiautomática, impacto instantáneo | Tiro preciso que premia moverse por el aire | 25 de daño, 4 tiros/s, ×1,5 en el aire o en pared |
| Dispersor | Semiautomática, perdigones | Cuanto más rápido vas, más pega | 9 perdigones × 9, +60 % a máxima velocidad, pierde daño con la distancia |
| Cadena | Automática | Se calienta; deslizar o correr por pared la enfría el doble | 7 de daño, 14 tiros/s, bloqueo de 1,5 s si se sobrecalienta |
| Mortero adhesivo | Semiautomática, proyectil con arco | La carga se pega a paredes y enemigos y explota; su onda te impulsa sin dañarte | 70 de daño en 4,5 m, mecha 0,8 s, impulso 13 |

Cambiar de arma es instantáneo, el retroceso es solo una sacudida de cámara pequeña (desactivable en
ajustes) y nada bloquea el movimiento.

### Cómo añadir un arma

1. Crea `scripts/weapons/mi_arma.gd` con `class_name MiArma extends Weapon`.
2. En `_init()` rellena `display_name`, `color`, `shape` (silueta para la rueda), `automatic`, `fire_rate`.
3. Implementa `fire(ctrl)`. El controlador ofrece `aim_dir()`, `hitscan()`, `damage_hit()`, `area_damage()` y `tracer()`.
4. Opcional: `tick()` para estado propio (calor, proyectiles), `can_fire()`, `hud_meter()`.
5. Añádela a la lista en `scripts/weapons/registry.gd`. La rueda se adapta sola al número de armas.

## Enemigos

| Enemigo | Rol | Cómo ataca | Cómo se le vence |
| --- | --- | --- | --- |
| Centinela | A distancia, volador | Se mueve de lado a unos 14 m, carga 0,5 s (se ilumina) y lanza 3 proyectiles | Recibe ×2 mientras carga; el ojo es punto débil |
| Acechador | Perseguidor | Te persigue y embiste a 22 m/s tras un aviso de 0,4 s | Esquivar la embestida lo deja aturdido 1 s (recibe ×1,5); la cabeza es punto débil |
| Chispa | Rápido | Zigzaguea hacia ti y explota al llegar (pita antes) | 15 de vida: un tiro la mata |
| Bastión | Resistente | Escudo delante; golpea el suelo y lanza una onda | La onda solo daña en el suelo: salta. Núcleo trasero ×2,5. Las explosiones atraviesan el escudo |

Oleadas: 4 oleadas que luego se repiten con más enemigos, máximo 10 a la vez, 3 s de descanso.
Al morir reapareces con la vida llena y la oleada actual vuelve a empezar. La vida se recupera
a 25/s tras 2 s sin recibir daño (ajustable).

## Sensaciones

- Chispas y fragmentos de impacto con reserva de objetos (sin crear nodos al disparar).
- Destello y sacudida del enemigo al recibir daño, crítico con sonido y chispa distintos, anillo al eliminar.
- Trazadoras finas que empiezan lejos de la cámara para no tapar el punto de mira.
- Al recibir daño: borde rojo suave y un arco que señala de dónde viene.
- Sonidos generados por código (sin archivos de audio), 12 voces simultáneas.

## Pruebas realizadas (automáticas, en este servidor y en GitHub Actions)

102 pruebas en total; las 80 de fases anteriores siguen pasando. Las nuevas:

1. Las 4 armas disparan y hacen daño a un enemigo.
2. La rueda cambia a las 4 armas; cambiar mientras se dispara no corta el gesto.
3. Cada enemigo detecta al jugador y le hace daño; saltar esquiva la onda del Bastión.
4. Punto débil ×2, muerte y desaparición, escudo del Bastión (0 de frente, crítico por detrás), la explosión atraviesa el escudo.
5. Disparar y acertar deslizándose, saltando (bonus del Pulsador) y corriendo por la pared.
6. Todas las pruebas táctiles anteriores siguen pasando.
7. Rendimiento: con 10 enemigos y disparo continuo, la lógica cuesta unos 3-4 ms por paso de física
   **en la CPU de este servidor**. No es un móvil ni mide el dibujado: el rendimiento real en Android
   está sin comprobar.

Además: oleadas (al limpiar la 1 empieza la 2), reaparición al morir y recuperación de vida.

## Pendiente

- Probar en un móvil real: sensación, legibilidad y FPS.
- Ajustar valores de armas y enemigos tras probar.
- Animaciones de enemigos: ahora son formas simples con avisos (se elevan, se iluminan), no modelos animados.
