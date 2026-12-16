# Nuevas armas y combate cuerpo a cuerpo (v0.10.0)

Diez armas nuevas: seis de fuego y cuatro cuerpo a cuerpo. Las cuatro anteriores (Pulsador, Dispersor, Cadena y Mortero adhesivo) se conservan sin cambios. Se llevan **4 armas equipadas**, de fuego o cuerpo a cuerpo, que se eligen en *Personaje y arsenal > Armas*. La rueda muestra esas 4.

Todos los valores son **provisionales** y están pensados para ajustarse tras probarlos en el móvil.

## Armas de fuego

| Arma | Cómo funciona | Daño | Munición |
|---|---|---|---|
| Revólver infernal | Tiro a tiro, preciso. El tambor gira al disparar y se abre al recargar. | 55 por disparo (crítico en punto débil) | 6 en el tambor, reserva infinita |
| Escopeta abismal | Dos cañones, 12 perdigones. El daño baja con la distancia. Retroceso que te empuja hacia atrás sin cortar el deslizamiento. | Hasta 144 a quemarropa | 2 disparos y recarga los dos |
| Clavadora | Automática, 15 clavos/s. Los clavos vuelan (no son instantáneos) y atraviesan a un enemigo para dar al de detrás. | 8 por clavo | Cargador de 50, reserva de 200 |
| Rifle de ruptura | Mantén para cargar. Dispara solo al llegar a la carga máxima (1 s) o al soltar si ya pasó la mínima (0,35 s). El rayo atraviesa a todos los enemigos en línea. | De 40 a 110 según la carga | 4 cargas, reserva de 16 |
| Lanzador infernal | Cohetes que estallan en área. Su explosión no te hiere: solo te empuja (sirve para ganar altura). | 110 en 4,5 m (+30 si da de lleno) | 3 cohetes, reserva de 12 |
| Cañón de plasma | Fuego continuo de orbes que salpican. Gasta energía, no balas: no hay que recargar. Si se agota se bloquea hasta recuperar un 35 %. | 13 por orbe + salpicadura | Energía para ~3 s seguidos, vuelve sola |

### Cañón voltaico (v0.11.0)

Pedido como "Electric Railcannon". El nombre y la imagen de referencia son de ULTRAKILL, así que se hizo con nombre y diseño propios (decidido por Sergio: "Cañón voltaico").

- Un toque suelta una descarga eléctrica instantánea de **200 de daño** que atraviesa a **todos** los enemigos en línea hasta chocar con una pared.
- Cada disparo vacía su batería, que se recarga sola: un disparo cada ~3,5 s. No hay que recargar a mano. Junto a la mira se ve la energía y **LISTO** cuando está cargado, con un pitido.
- Efectos: rayo azul en zigzag que chisporrotea, destello en la boca, chispas azules sobre los enemigos alcanzados durante 0,6 s y sonido propio. Son mallas reutilizadas sin luces, para que sea barato en Android.
- Modelo: cuerpo de metal oscuro, dos raíles con bobinas que brillan más cuanto más cargado está, núcleo azul y batería.
- Archivo: `scripts/weapons/canon_voltaico.gd`. 8 pruebas nuevas en `weapons_test` (75/75 en total).

## Armas cuerpo a cuerpo

Se usan con la misma zona de cámara y disparo. No gastan munición (salvo el combustible de la sierra) y nunca frenan el movimiento.

| Arma | Cómo funciona |
|---|---|
| Espada del abismo | Cada toque es un tajo; mantener también encadena. Combo de 3: 34 / 34 / 65 de daño. El tercero empuja al enemigo y te lanza un poco hacia delante. El combo se reinicia tras 0,6 s sin golpear. |
| Puño sangriento | 45 de daño, empuja y aturde 0,7 s. Interrumpe la ráfaga del Condenado, la embestida del Desgarrador, la carga de la Calavera y el apuntado del Ejecutor. El Verdugo es demasiado pesado. Recuperación entre golpes (1,4 golpes/s). |
| Sierra infernal | Mantener: muerde sin parar (12 veces/s, 84 de daño por segundo) a 2,6 m. Gasta combustible (~7 s seguidos) que se rellena solo y despacio. |
| Guantelete de contraataque | Al apoyar el dedo se abre una **parada perfecta** de 0,2 s: devuelve los proyectiles cercanos con el doble de daño, anula un golpe cuerpo a cuerpo y aturde al atacante. Si **mantienes**, bloqueas: el daño de frente baja al 30 % (por la espalda no protege). Al soltar hay 0,8 s de recuperación; una parada con éxito la anula. |

La parada del guantelete se parece a una mecánica de ULTRAKILL. Se ha hecho porque la pediste expresamente.

## Munición en el HUD

- Junto a la mira: balas que quedan (en rojo cuando quedan pocas), **RECARGANDO** con un anillo de progreso, o **SIN MUNICIÓN**.
- Arriba a la izquierda, junto al nombre del arma: el contador. Tócalo para recargar a mano. Al vaciar el cargador se recarga solo.
- El plasma, la sierra, la carga del rifle y la recuperación del guantelete usan el medidor curvo junto a la mira.
- Cambiar de arma es instantáneo y cancela la recarga en curso.

## Recuperación de munición

Pendiente de tu decisión (te lo pregunté con una tarjeta). Mientras tanto está la opción recomendada: las armas con reserva limitada la rellenan solas y despacio con el tiempo, y más rápido al eliminar enemigos. Al reaparecer o reiniciar todo vuelve a estar lleno. Las 4 armas anteriores siguen con munición infinita.

## Enemigos

- Nuevo: el puño y la parada del guantelete pueden **empujar y aturdir** a los enemigos e interrumpir sus ataques.
- Los proyectiles enemigos devueltos dañan a los enemigos.

## Archivos

- Nuevos:
  - `scripts/weapons/`: `revolver_infernal.gd`, `escopeta_abismal.gd`, `clavadora.gd`, `rifle_ruptura.gd`, `lanzador_infernal.gd`, `canon_plasma.gd`, `espada_abismo.gd`, `puno_sangriento.gd`, `sierra_infernal.gd`, `guantelete_contraataque.gd`
  - `scripts/weapons/projectile_pool.gd`: proyectiles del jugador con mallas reutilizadas, que no atraviesan paredes.
  - `tests/weapons_test.tscn` (67 pruebas, también en CI) y `tests/capture_weapons.tscn`.
- Modificados:
  - `weapon.gd`: munición, recarga, energía y combustible.
  - `weapon_controller.gd`: recarga, clic sin munición, barrido cuerpo a cuerpo.
  - `registry.gd`: 14 armas, máximo 4 equipadas.
  - `player.gd`: filtro de daño del guantelete; rellenar al reaparecer.
  - `enemy.gd` y los cinco enemigos: empuje, aturdimiento e interrupción.
  - `enemy_projectiles.gd`: devolver proyectiles.
  - `sfx.gd`: 14 sonidos nuevos.
  - `hud.gd` y `combat_overlay.gd`: munición y recarga.
  - `main_menu.gd`: límite de 4 en el arsenal.
  - `settings.gd`, `first_person_arms.gd`.

## Pruebas realizadas (PC, sin pantalla)

- `weapons_test`: 67 de 67. Cada arma dispara de verdad contra enemigos reales y se comprueba su daño, munición y recarga, más lo propio de cada una:
  - Perforación de la clavadora y del rifle.
  - Explosión del lanzador sin dañarte.
  - Bloqueo del plasma al agotarse.
  - Combo de la espada.
  - Empuje e interrupción del puño (y que no puede con el Verdugo).
  - Combustible de la sierra.
  - Parada, bloqueo y recuperación del guantelete.
  - Cambio de arma sin frenar.
  - Recuperación de munición.
  - Rendimiento: clavadora contra 6 enemigos, unos 2,5–3 ms de física por fotograma en PC.
- `menu_test` 80/80 (incluye el límite de 4 equipadas), `enemies_test` 52/52, `foundry_test` 19/19 y el conjunto general de controles.

## No probado / pendiente

- **No se ha probado en un Android real**: ni lo cómodo que es cada arma con los dedos, ni el rendimiento con varios cohetes y explosiones a la vez en tu A53.
- Los números son una primera propuesta: hace falta que los pruebes para equilibrarlos.
- Modelos de bloques y sonidos generados (provisionales), como el resto del juego.
- El rifle necesita mantener el dedo: con el umbral de 0,3 s de la zona de disparo, la carga mínima real es de unos 0,65 s desde que tocas.
- La sierra es automática: como todas las automáticas, empieza al mantener 0,3 s.
- Con el guantelete, un toque rápido abre la parada al instante; el bloqueo mantenido empieza a los 0,3 s, como el disparo.
