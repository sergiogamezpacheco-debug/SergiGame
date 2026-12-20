# Los tres primeros niveles (v0.13.0)

Tres niveles de campaña nuevos, que se eligen en **JUGAR**: *1 · Despertar*, *2 · Fundición* y *3 · Ciudad condenada*. La Fundición Ceniza-4 (oleadas) y la sala de pruebas siguen disponibles. El menú guarda si has completado cada nivel y tu mejor tiempo.

## Cómo están hechos

No se ha descargado ningún modelo: las webs de recursos libres (OpenGameArt, Quaternius, Poly Haven) están bloqueadas en el entorno donde se programa. En lugar de bloques de prueba, los mapas se montan con un **kit de arquitectura propio** de unos 50 módulos detallados, construidos por código:

- **Estructura**: naves con pilares, cerchas y vigas en I. Pasarelas con barandillas y postes, escaleras con zancas y peldaños, rampas, compuertas industriales de dos hojas y edificios de varias plantas con interiores, huecos de escalera y azoteas.
- **Maquinaria**: calderas, turbinas, tuberías con bridas, conductos de ventilación, hornos, prensas hidráulicas que golpean, cintas transportadoras que empujan, grúas puente, cadenas con ganchos, cucharas de colada, crisol y chimeneas.
- **Ciudad**: rascacielos con fachada iluminada por ventanas, autopistas elevadas partidas, coches destrozados, farolas, carteles de neón, pantallas gigantes que parpadean, barricadas, cráteres, grietas de lava y una torre demoníaca con anillo de púas.
- **Materiales**: shaders propios en coordenadas del mundo (paneles, remaches, óxido, hollín, ladrillo refractario, asfalto con marcas, fachada con ventanas, basalto con vetas de calor). Al proyectarse en el mundo, nunca se estiran aunque una pieza mida 2 m o 80 m. La lava y el metal fundido están animados.
- **Ambiente**: niebla de color por nivel, luces de colores, humo, chispas, fuego, cascadas de metal fundido y vapor.

## Nivel 1 · Despertar

Complejo industrial infernal abandonado. Va del muelle de llegada a la gran compuerta final.

- **Zonas**: muelle inicial, galería de turbinas, nave central (combate grande con pasarelas altas y foso de lava), almacén derrumbado al sur, sala de ventilación al norte, patio de calderas y la compuerta.
- **Rutas**: suelo, pasarelas superiores, losa derrumbada que sube a la pasarela norte y escalera sureste. Hay 5 rutas alternativas comprobadas.
- **Paredes para correr**: las de la galería de turbinas, el muro blindado junto al foso, el del patio y el del pasillo norte. Todas llevan franjas ámbar.
- **Combates**: 5 encuentros, el último guarda la compuerta.

## Nivel 2 · Fundición

Fábrica infernal en marcha, más cálida, más alta y más peligrosa que el primero.

- **Sala de hornos**: tres hornos gigantes con cascadas de metal, un canal de metal fundido, un muelle elevado, una pasarela alta, un suelo de colada con moldes y una grúa puente.
- **Línea de prensas**: tres prensas hidráulicas que aplastan (hacen daño y empujan), dos cintas en sentidos opuestos y una cadena de ganchos.
- **El abismo**: un pozo de 40 m con lava al fondo. Tiene una plataforma central sobre pilares, un mirador de francotirador, plataformas colgantes para saltar, un puente roto y un panel colgado para correr por él.
- **El crisol**: la zona final. Un crisol enorme vierte metal entre pilonas, hay cuatro chimeneas, muros en ángulo para correr, una pasarela elevada y la compuerta de salida.
- 7 rutas alternativas y 4 paredes para correr comprobadas. Hay 4 encuentros; el del crisol tiene 3 oleadas.

## Nivel 3 · Ciudad condenada

Ciudad futurista destruida de noche, el mapa más grande (unos 370 × 120 m).

- **Autopista**: empiezas en una autopista elevada partida. Saltas al aparcamiento o sigues por abajo.
- **La avenida**: rascacielos con podios para correr por ellos, una mediana con carteleras de neón, coches, cráteres y barricadas.
- **Oficinas**: tres edificios con interiores que se pueden recorrer por escaleras hasta la azotea. Hay un puente entre azoteas y saltos de tejado a tejado.
- **La plaza del juicio**: el combate multitudinario (3 oleadas). Tiene pantallas gigantes, un monumento con rampas, otra autopista partida a la que se sube y una cartelera para correr.
- **La arena del heraldo**: zona final pensada para el futuro jefe. Torre demoníaca de 46 m con anillo de púas, grietas de lava, muros de basalto para correr y la compuerta de salida.
- 5 rutas alternativas y 4 paredes para correr comprobadas. Hay 5 encuentros.

## Cosas comunes

- **Puntos de control**: si mueres reapareces en el último, con los encuentros ya superados.
- **Encuentros**: al entrar en una zona se cierran sus combates por oleadas. El último abre la compuerta y llegar a la salida completa el nivel.
- **Lava**: hace daño al tocarla y te lanza hacia arriba para que puedas salir. Los enemigos no se tiran a la lava ni al vacío por su cuenta (un empujón tuyo sí puede tirarlos), pero sí bajan desniveles normales.
- **Enemigos**: cada nivel tiene una sola malla de navegación, así que te siguen por pasarelas, escaleras y rampas entre zonas.

## Optimización para Android

- **Mallas fusionadas**: los miles de piezas se agrupan por trozos de 32 m y por material. Queda una cifra manejable de mallas (unas 550-730 por nivel, 140-170 mil triángulos).
- **Distancia de detalle (equivale a LOD)**: los detalles pequeños (tornillos, barandillas, cables) se dejan de dibujar a 45 m y los medianos a 85 m. La estructura grande se ve siempre.
- **Occlusion culling activado**: cada nivel coloca oclusores en sus muros y edificios grandes (14-33 por nivel) para no dibujar lo que queda detrás.
- **Iluminación**: las luces de colores son "falsas": el material de cada trozo de 32 m se ilumina con las 4 más cercanas, sin coste de luz real. Solo hay una luz direccional, y sus sombras se activan únicamente con calidad Alta en Configuración.
- **Partículas en CPU** con pocas partículas por emisor.
- **Carga**: cada nivel se construye en 0,25-0,35 s en el ordenador de pruebas, más la navegación (0,05-0,13 s).

## Pruebas realizadas (resultados reales)

Batería nueva `tests/levels_test.tscn`, también en GitHub Actions: **111 de 111 bien**. Por cada nivel comprueba:

- Que se carga, se construye rápido y empiezas sobre suelo firme.
- Que un piloto automático recorre el nivel de principio a fin, sin caídas ni bloqueos, abre la compuerta y llega a la salida.
- Que cada ruta alternativa se puede recorrer de verdad, con saltos incluidos.
- Que se puede correr por cada pared marcada.
- Que la lava hace daño y te lanza hacia arriba (niveles 1 y 2).
- Que en cada encuentro los enemigos aparecen sobre suelo, tienen camino hasta el jugador, no se caen del mapa y no se quedan clavados.
- Que reiniciar el nivel lo deja como al principio.

El resto de baterías siguen bien con estos cambios: controles 134/134, Fundición 19/19, enemigos 59/59, menú 80/80 y armas 75/75.

El aspecto visual se ha revisado con capturas desde varios puntos de cada nivel.

## Pendiente

- **No se ha probado en un móvil real.** Las capturas marcan entre 70 y 515 llamadas de dibujo según el punto del mapa. La parte alta de ese rango es exigente para un móvil de gama media: hay que comprobar los FPS en tu A53 y, si bajan, recortar detalle en las vistas más abiertas (plaza del nivel 3 y abismo del nivel 2).
- **Recursos propios, no de tienda**: el kit es detallado, pero no llega a la calidad de modelos hechos a mano en un programa 3D. Si me habilitas las webs de recursos libres, puedo sustituir piezas por modelos descargados.
- La arena del heraldo está preparada para un jefe que todavía no existe.
- No hay música ni sonidos de ambiente propios de cada nivel.
