# Jefe final: Samurái infernal (v0.17.0)

Señor de la fortaleza del nivel 5 y jefe de la primera capa. Basado en tu imagen de referencia: armadura samurái lacada negra y roja con bordes dorados, kabuto con grandes cuernos dorados, máscara de calavera con ojos rojos, capa desgarrada, grietas rojas que brillan en la armadura, katana gigantesca al rojo y el cuervo, que vuela siempre sobre él. Low-poly facetado como el resto de enemigos, de unos 4,4 m de alto (más del doble que el Ninja).

Código: `scripts/enemies/samurai_infernal.gd`. Todos los valores ajustables están al principio del archivo.

## Valores principales

- Vida **4500** (Juggernaut 650, Ninja 150). La máscara es su punto débil (x1,6).
- Mientras se recupera de un ataque recibe un 30 % más de daño; arrodillado tras *Mil hojas* o al bajar la guardia, un 60 % más.
- Andando va a 5 m/s (6,5 en la fase 2) y gira con peso (2,2 rad/s), así que no da giros imposibles.

## Habilidades (todas avisan y se pueden esquivar)

| # | Habilidad | Aviso | Cómo se esquiva | Daño (fase 1/2) |
|---|---|---|---|---|
| 1 | Corte dimensional: desaparece en humo y reaparece delante de ti con un tajo horizontal y una estela roja | Se agacha 0,7 s; anillo rojo al reaparecer y katana atrás 0,5 s | Saltar o salir del anillo | 26 / 30 |
| 2 | Danza de las cuatro muertes: 4 cortes, cada uno desde un lado distinto; el último golpea el suelo y lanza una onda que avanza | Katana atrás antes de cada corte; katana alzada antes del golpe | Moverse entre cortes y saltar la onda | 14 / 17 por corte, onda 20 / 24 |
| 3 | Espada ardiente: clava la katana, la saca en llamas y lanza una ola de fuego de 9 m de ancho | Franja roja en el suelo durante 1,1 s | Apartarse o saltarla (no alcanza por encima de 1,5 m) | 30 / 34 |
| 4 | Persecución infernal: 3-4 embestidas (cada una corrige como mucho 50°) y un corte vertical en línea | Postura de carrera; franja roja antes del corte | Moverse de lado; el corte es en línea recta | 12 por choque, corte 36 / 40 |
| 5 | Mil hojas: lluvia de cortes en un círculo de 5,5 m; al terminar queda arrodillado | Anillo rojo 0,9 s | Salir del anillo; luego castigarle | 5 / 6 cada 0,12 s |
| 6 | Réplicas demoníacas: 3 copias de energía roja te atacan desde lados distintos | Alza la katana 0,9 s | Las copias no reciben daño; el verdadero tiene los cuernos dorados y el cuervo encima | 14 copia / 22 él |
| 7 | Contraataque perfecto: guardia que desvía disparos frontales; si te acercas, contraataca | Katana horizontal delante | No desvía explosiones, misiles, rayos, llamas, cuerpo a cuerpo, golpes de más de 60 ni disparos por la espalda; dura 2,2 s (1,6 en la fase 2) y luego queda vendido | 30 / 34 |

No repite habilidad dos veces seguidas; las más fuertes tienen tiempo de espera (réplicas 16 s, mil hojas 9 s, guardia 7 s, espada ardiente 6 s).

## Fase 2: Rey de las llamas (al 40 %)

- Al llegar al 40 % se detiene y se transforma durante 3,2 s, sin recibir daño: las grietas se encienden, la katana crece un 45 % y queda envuelta en fuego, la capa se agita, la sala se tiñe de rojo (luz, niebla) y al final suelta una onda de choque.
- Después es otro combate: avisos un 22 % más cortos, descansos de 0,7-1,1 s en lugar de 1,3-1,9 s, más rápido y encadena habilidades (corte dimensional → persecución, danza → espada ardiente, persecución → mil hojas).
- La espada ardiente lanza tres olas en abanico y sus cortes dejan el suelo ardiendo (12 por segundo durante 2,5 s).
- Un golpe enorme no puede saltarse la fase 2: la vida se queda en el 40 % y empieza la transformación.

## Presentación, muerte y recompensa

- Presentación (4,4 s): está arrodillado en el estrado, se levanta, alza la katana y ruge. Aparece la barra de vida del jefe arriba, con la marca del 40 %.
- Muerte (3,8 s): cae de rodillas, clava la katana y estalla en llamas.
- **Recompensa:** al vencerlo en la campaña se desbloquea para siempre la Katana infernal con su habilidad especial, el **Tajo infernal**. Se guarda en la partida. No da ninguna otra arma.
- **Tajo infernal** (botón especial con la Katana): lanza hacia delante una media luna de fuego que atraviesa a los enemigos (90 de daño, 28 m de alcance, 8 s de recarga). Es daño de área, así que el Ninja no puede desviarlo.

## Dónde está

- **Nivel 5**, sala del trono: el combate empieza al entrar. Al caer aparece el verdadero jefe final (`docs/ronin-carmesi.md`, v0.37.0).
- **Zona de pruebas · Samurái** (menú JUGAR): la misma sala del trono, directa contra el jefe. La Katana está disponible, pero vencerlo aquí no la desbloquea en la campaña.

## Pruebas

`tests/samurai_test.tscn` (52 comprobaciones; `ONLY=modelo,habilidades,fase2,muerte,katana,arena`): modelo y presentación, cada habilidad acierta si te quedas quieto y se esquiva moviéndote o saltando, réplicas sin daño, guardia (desvía, no desvía explosiones), transformación al 40 %, encadenados de la fase 2, muerte, desbloqueo solo en campaña, Katana bloqueada y libre en pruebas, y el combate en la arena.

**Pendiente:** medir FPS en el móvil durante la fase 2 (fuego, partículas y niebla) y ajustar la dificultad cuando lo pruebes. Los sonidos son provisionales.
