# Enemigos del infierno tecnológico

> Desde la v0.24.0 los comportamientos y estadísticas de los cinco son los de
> [cinco-enemigos.md](cinco-enemigos.md). Los modelos son los mismos; lo que sigue es historial.

Son los primeros cinco enemigos oficiales. Sustituyen a los cuatro provisionales (Centinela, Acechador,
Chispa y Bastión), como decidiste. Se han añadido sobre el proyecto actual sin tocar el mapa, las armas,
los controles, el HUD ni el movimiento. Todos los valores son provisionales.

![Los cinco en la nave de la Fundición](img/e8_00_los_cinco.png)

## Sistema general (`scripts/enemies/enemy.gd`)

Todos los enemigos tienen:

- **Vida y daño.** Tienen un punto débil con daño crítico. El Verdugo, además, tiene blindaje: el resto del
  cuerpo recibe solo un 35 % del daño, con una chispa gris y un sonido metálico.
- **Detección.** Solo te detectan con línea de visión: no ven a través de paredes. Recibir un disparo también
  les hace detectarte. Si te pierden de vista, van a donde te vieron por última vez. La visión se comprueba
  cada 0,15 s, escalonada entre enemigos, en vez de en cada fotograma.
- **IA propia.** Cada enemigo funciona con una máquina de estados independiente. Rodean paredes, pasan por la
  puerta del muelle y salen de las esquinas.
- **Animaciones procedurales.** Pasos, giros, cargas de ataque y retroceso.
- **Animación de muerte.** Se desploman y se apagan en 0,7 a 1,2 s. Las balas los atraviesan desde el primer
  instante, y al reiniciar una oleada se retiran también los que estaban muriendo.
- **Reacción al impacto.** Destello, sacudida y chispas.
- **Sonidos propios.** Son provisionales y están generados por código, igual que los del resto del juego.
- **Avisos visuales** antes de cada ataque peligroso: brillo de cañones y núcleos, el láser rojo del Ejecutor y
  el anillo rojo del Verdugo en el suelo.
- **Proyectiles con colisión.** Usan una reserva fija de 48, así que no se crean nodos durante el combate.
  Hay cuatro tipos: ráfaga, bola de fuego, proyectil pesado y disparo de precisión. Todos detectan el choque
  por rayo, para no atravesar paredes aunque vayan rápido. La bola de fuego y el proyectil pesado explotan
  al chocar con el escenario, pero no a través de paredes.

## Los cinco

| Enemigo | Función | Vida | Ataques | Aviso | Cómo esquivarlo o vencerlo | Punto débil |
|---|---|---|---|---|---|---|
| Condenado mecánico | Básico, en grupos | 55 | Ráfaga de 4 proyectiles (5 de daño cada uno) y luego recarga 1,6-2,2 s | El cañón del brazo se pone al rojo 0,45 s | Correr de lado. Atacarle mientras recarga | Cabeza (x2) |
| Desgarrador | Presión constante | 45 | Embestida a ras de suelo (18), salto a la altura del pecho (18) y zarpazo (10) | Embestida: se pega al suelo con el núcleo en rojo. Salto: se levanta con el núcleo en naranja | La embestida se salta. El salto se esquiva deslizándote. Si falla, queda aturdido | Núcleo del lomo (x2) |
| Calavera voladora | Aérea | 90 | Bola de fuego lenta (14 y explosión pequeña) | Abre la mandíbula y el núcleo se enciende 0,6 s | Apartarse: la bola va hacia donde estabas | Núcleo de la boca (x2,5) |
| Verdugo blindado | Resistente | 450 | Ráfaga pesada de 5 proyectiles explosivos (8) y golpe de área (28) | Cañones al rojo 0,8 s. Anillo rojo en el suelo 1 s | La ráfaga se esquiva moviéndote. El golpe se esquiva saltando o saliendo del anillo | Núcleo del pecho (x2,5). El cuerpo solo recibe el 35 % |
| Ejecutor infernal | Francotirador | 50 | Disparo de precisión (35) | Láser rojo 1,3 s y luego 0,35 s fijo y parpadeando | El láser te sigue más despacio de lo que corres: moviéndote, falla | Cabeza y ojo (x2,5) |

Más detalles:
- **Condenado:** se coloca a 8-16 m y se mueve de lado.
- **Desgarrador:** corre a 15 m/s, tú a 20.
- **Calavera:** vuela en círculos a 10-15 m, cambia de altura cada 2-3 s y, si una pared le tapa la vista, sube y se acerca.
- **Verdugo:** anda a 2,8 m/s.
- **Ejecutor:** busca un sitio a 16-28 m desde el que te vea y cambia de sitio después de cada disparo.

![Aviso del Ejecutor: láser rojo](img/e8_06_avisos_laser_y_anillo.png)

## Oleadas

1. 3 Condenados y 2 Desgarradores.
2. 3 Condenados, 2 Calaveras y 2 Desgarradores.
3. 1 Verdugo, 2 Condenados, 1 Ejecutor y 2 Desgarradores.
4. 1 Verdugo, 2 Calaveras, 2 Ejecutores, 3 Condenados y 2 Desgarradores.

Después se repiten con más enemigos. Nunca hay más de 10 a la vez.

## Archivos

- Nuevos: `scripts/enemies/condenado.gd`, `desgarrador.gd`, `calavera.gd`, `verdugo.gd` y `ejecutor.gd`;
  `tests/enemies_test.gd` (52 pruebas) y `tests/capture_enemies.gd` (capturas).
- Modificados:
  - `scripts/enemies/enemy.gd`: sistema general.
  - `scripts/enemies/enemy_projectiles.gd`: tipos de proyectil.
  - `scripts/game/arena.gd`: oleadas nuevas.
  - `scripts/game/sfx.gd`: sonidos nuevos.
  - `scripts/game/player.gd`: grupo "player".
  - `scripts/game/foundry_level.gd`: puerta del muelle.
  - `tests/test_runner.gd`, `tests/foundry_test.gd` y las capturas: ahora usan los enemigos nuevos.
  - `.github/workflows/android.yml`: ejecuta también las pruebas de enemigos.
- Eliminados: `acechador.gd`, `centinela.gd`, `chispa.gd` y `bastion.gd`. Siguen en el historial de GitHub.

## Pruebas realizadas (automáticas)

`tests/enemies_test.gd` prueba cada enemigo por separado, en la sala de pruebas:

- No te detecta con una pared en medio. Al quitarla, te detecta en menos de 0,15 s y ataca.
- Su ataque te hace daño si te quedas quieto.
- Su ataque se esquiva con el movimiento que corresponde: correr de lado, saltar, deslizarse o salir del anillo.
- Recibe daño y su punto débil hace más daño. En el Verdugo, el blindaje deja el daño en 3,5 de cada 10.
- Muere, deja de colisionar, hace su animación y desaparece.
- Comportamientos propios:
  - el Condenado se queda a media distancia;
  - el Desgarrador alcanza a un jugador que anda desde 64 m;
  - la Calavera da vueltas, mantiene la distancia y cambia de altura;
  - el Verdugo es lento;
  - el Ejecutor busca posición, apunta con láser, fija el tiro y cambia de sitio.

Resultado: 52 de 52.

Además siguen pasando las pruebas generales con los enemigos nuevos: 134 de 134 en la sala de pruebas y
19 de 19 en la Fundición. Entre ellas están las de oleadas, el combate simulado con controles táctiles,
que no se atasquen en el mapa y el rendimiento con 10 enemigos a la vez.

**Rendimiento.** Con 10 enemigos de un mismo tipo, la diferencia entre tipos no se puede distinguir del ruido
de medida de esta máquina. La lógica completa con 10 enemigos ocupa entre 3 y 7 ms por paso en una CPU de
servidor sin GPU. **No está medido en un móvil.**

## Pendiente

- Probarlos en tu móvil: rendimiento real, si se distinguen bien en la Fundición oscura y si el equilibrio
  (vida, daño y avisos) es el adecuado.
- Los modelos están hechos con bloques (sin texturas ni animaciones con esqueleto) y los sonidos son provisionales.
- Los enemigos no suben a plataformas ni pasarelas: si te subes, los de suelo esperan abajo y los que disparan te atacan desde allí.
- Los invocados por una oleada saben dónde empezaste (como si te oyeran), pero solo atacan cuando te ven.
