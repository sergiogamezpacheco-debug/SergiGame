# Enemigos principales: Loupoli, Depredador óseo y Juggernaut (v0.14.0)

Tres enemigos nuevos con estilo **low-poly minimalista**: pocas piezas, siluetas claras y detalles que brillan. Siguen las referencias que mandaste. Cada uno tiene su propia inteligencia artificial, sus ataques, sus animaciones, sus sonidos y su punto débil. Se suman a los cinco que ya había; no se ha cambiado nada del jugador, los controles ni las armas.

Para probarlos: **JUGAR > ZONA DE PRUEBAS · BESTIAS**. Las oleadas van en este orden:

1. Un Loupoli.
2. Dos Depredadores.
3. Un Juggernaut.
4. Loupoli y Depredador.
5. Los tres juntos.
6. Un Ninja infernal.
7. Ninja, Loupoli y Depredador.

Después se repiten con más enemigos.

Todos los valores (vida, daño, velocidades, alcances y tiempos) están al principio de cada archivo, en la sección **valores ajustables**, con un comentario cada uno:

- `scripts/enemies/loupoli.gd`
- `scripts/enemies/depredador_oseo.gd`
- `scripts/enemies/juggernaut.gd`

Son provisionales, pensados para ajustarlos cuando los pruebes.

## Loupoli: fuerza y garras

Cuadrúpedo mecánico oscuro, con depósitos y conductos verdes en el lomo y máscara roja en V. Los brazos delanteros son enormes y acaban en tres dedos largos que brillan en verde. Corre apoyándose en ellos.

- **Vida**: 180.
- **Punto débil**: los depósitos verdes del lomo (x2).
- **Velocidad**: corre a 7,5 m/s; tú corres a 12 m/s (caminas a 8,5).

| Habilidad | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|
| Zarpazo triple | Echa un brazo atrás y las garras se encienden (0,55 s) | Retrocede o sal por un lado | 16 |
| Desgarro | Si estás pegado a él: dos zarpazos seguidos | Aléjate antes del segundo | 11 + 11 |
| Salto depredador | Se agacha con los brazos en alto; un anillo rojo marca dónde caerá | Sal del anillo | 22 |
| Emboscada | Retrocede de un brinco, chilla y la máscara destella | Apártate o salta por encima | 18 |
| Persecución | Galope a cuatro patas | — | — |

Descansa unos 2 s entre ataques. Si falla un salto o una emboscada, queda expuesto y recibe un 50 % más de daño.

## Depredador óseo: agilidad

Cuerpo negro alargado con armadura de hueso blanco, costillas rojas que brillan, cuatro patas con garras, cabeza baja con cuerno y una cola larga de espinas.

- **Vida**: 75 (menos que el Loupoli).
- **Punto débil**: la cabeza (x2,2).
- **Velocidad**: 10 m/s.

En vez de ir recto a por ti, te rodea a unos 8 m cambiando de lado para buscar ángulos, y alterna ataques de lejos y de cerca.

| Habilidad | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|
| Latigazo óseo | Levanta la cola y la punta brilla en rojo | **Salta** (barre a ras de suelo) o aléjate | 14 |
| Embestida perforante | Baja la cabeza y el cuerno se pone al rojo (0,7 s) | Apártate o salta | 20 |
| Salto lateral | Al recibir un disparo brinca 4-5 m a un lado; luego tarda 2,2 s en poder repetirlo | — | — |
| Lluvia de espinas | Las púas del lomo se levantan y las costillas brillan más | Corre de lado | 5 púas de 6 |
| Mordisco salvaje | Abre la mandíbula y se agacha | Apártate a un lado | 16 |

Si falla una embestida o un mordisco, queda aturdido un momento.

## Juggernaut del infierno: resistencia y potencia de fuego

Soldado de asalto de 3 m: armadura balística negra con grietas rojas, casco con cuernos y visera roja en T, hombreras con púas, faldón rojo y una minigun de doble cañón que sujeta con las dos manos.

- **Vida**: 650.
- **Blindaje**: el cuerpo solo recibe el 45 % del daño.
- **Punto débil**: la visera del casco (x2,5).
- **Velocidad**: anda a 2,6 m/s y gira a solo 57° por segundo. Si te pones a su espalda, tarda en encararte.

| Habilidad | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|
| Fuego devastador | La minigun zumba y los cañones se ponen al rojo (0,9 s), luego dispara 3 s | Muévete en zigzag o rodéalo: su puntería va con retraso y no dispara fuera de su frente | 2,5 por bala |
| Lluvia de balas | Marca tu zona con un anillo rojo (1 s) | Sal del anillo | 4 por bala |
| Embestida blindada | Baja el hombro y ruge (1 s); en la carga casi no gira | Apártate. Si choca con una pared queda aturdido 1,5 s | 30 |
| Pisotón infernal | Levanta la pierna con un anillo rojo en el suelo | **Salta** la onda o sal del anillo | 24 |
| Último asalto | Con un 35 % de vida ruge y brilla más | Dispara x1,5, descansa un 40 % menos y anda un 30 % más rápido | — |

## Pruebas realizadas (resultados reales)

Nueva batería `tests/beasts_test.tscn`, también en GitHub Actions: **61 de 61 bien**. Se probó cada enemigo por separado antes de pasar al siguiente:

- **Loupoli**: 16 de 16.
- **Depredador óseo**: 19 de 19.
- **Juggernaut**: 23 de 23.
- **Zona de pruebas**: 3 de 3.

Para cada enemigo se comprueba:

- Que el modelo aparece sobre el suelo, con 32-43 piezas y 450-670 triángulos.
- Que no te ve a través de una pared y que, sin ella, te detecta y ataca.
- Que te persigue rodeando una pared sin atascarse y sin pasarse de velocidad.
- Cada ataque por separado: hace daño si te quedas quieto y se esquiva con el movimiento indicado en las tablas.
- Que descansa entre ataques.
- El daño en el cuerpo, en el blindaje y en el punto débil.
- La muerte: animación, deja de chocar y desaparece.
- En la zona de pruebas, que los tres atacan juntos sin caerse del mapa.

El resto de baterías siguen bien:

- Controles: 134 de 134.
- Niveles: 111 de 111.
- Menú: 80 de 80.
- Enemigos anteriores: 59 de 59.
- Armas: 75 de 75.
- Fundición: 19 de 19.

**Rendimiento**: con los tres juntos más el jugador, la física y la IA tardan 1,5 ms por fotograma en el ordenador de pruebas. Los modelos son pocas piezas con materiales sencillos, sin texturas, y los proyectiles usan la misma reserva fija que el resto de enemigos (ampliada de 48 a 96 por la minigun).

## Pendiente

- **No se ha probado en un móvil real**: falta que lo juegues en tu A53 para ajustar la dificultad y ver los FPS con los tres a la vez.
- **Sonidos sintetizados provisionales**: son nuevos para cada enemigo (chillido, huesos, púas, minigun, rugido y pisotón), pero no son definitivos.
- **No están en los niveles de campaña todavía**: de momento solo salen en la zona de pruebas. Queda pendiente tu respuesta a si sustituyen a los cinco enemigos anteriores o se suman a ellos.
- **Pasos estrechos**: el Juggernaut es muy ancho y gira despacio. En pasos de menos de 2 m entre obstáculos puede tardar en encontrar el camino. En los niveles las puertas son anchas, pero conviene vigilarlo cuando entre en ellos.

## v0.14.1 — Modelos facetados

Los tres modelos se rehicieron con geometría propia de vértices (`scripts/enemies/lowpoly.gd`):
cuerpos facetados con biseles (`LowPoly.loft`), placas en cuña (`LowPoly.block`) y púas y garras
curvas (`LowPoly.spike`), con sombreado plano para que se vean las caras como en las referencias.
Se mantienen los mismos pivotes, animaciones, colisiones y puntos débiles.

- Loupoli: 30 piezas, ~960 triángulos.
- Depredador óseo: 57 piezas, ~1.150 triángulos.
- Juggernaut: 58 piezas, ~1.370 triángulos.
