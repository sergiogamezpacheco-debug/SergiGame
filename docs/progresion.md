# Sistema de progresión: documento maestro

> Escrito por Sergio el 2026-12-23. Es la referencia principal de diseño de la progresión.
> Si una implementación contradice estas decisiones, se consulta con él antes de cambiar el diseño.
> Los sistemas del juego que se reutilizan están en [progresion-inspeccion.md](progresion-inspeccion.md).

## 1. Objetivo general

Diseñar un sistema de progresión completo para un FPS frenético de acción en Android.

La progresión debe permitir que el jugador:

- Mejore las capacidades de su robot.
- Desbloquee habilidades activas y pasivas.
- Evolucione su arsenal.
- Consiga recompensas derrotando jefes.
- Explore los escenarios para encontrar secretos.
- Continúe progresando después de completar la campaña.

La progresión debe ampliar las posibilidades de combate, no limitarse a aumentar números.

## 2. Economía: Maná

El Maná será la única moneda utilizada para comprar mejoras.

- Se consigue derrotando enemigos.
- La cantidad depende de la dificultad del enemigo.
- También aparece como recompensa en determinados objetos y contenedores destruibles.
- Se representa mediante partículas verdes, azules y rojas.
- Los tres colores tienen exactamente el mismo valor.
- Todas las partículas se suman a un único contador.
- Las partículas vuelan hacia el jugador y se recogen automáticamente.

No crear monedas adicionales para comprar mejoras.

## 3. Energía de combate

La energía es un recurso independiente del Maná. Se utiliza para determinadas habilidades activas.

- Su representación combinará barra y cargas.
- Se recupera mediante partículas especiales y regeneración automática.
- Su capacidad máxima puede aumentarse mediante mejoras.
- Si no hay energía suficiente, no se puede utilizar la habilidad.

Los detalles exactos del funcionamiento de la barra y las cargas deben diseñarse sin inventar costes ni cantidades definitivas.

## 4. Árbol general de mejoras

Debe existir un árbol de progresión general con estructura híbrida.

- Algunas mejoras estarán disponibles desde el principio.
- Otras necesitarán requisitos previos.
- Habrá diferentes rutas de progresión.
- Todas las mejoras podrán conseguirse en una misma partida.
- Algunas mejoras serán únicas y otras repetibles.
- El número de niveles dependerá de cada mejora.
- Los precios aumentarán según la potencia de cada mejora.
- Algunas ramas se desbloquearán mediante jefes y exploración.

### Estadísticas mejorables

- Vida máxima.
- Armadura y reducción de daño.
- Velocidad de movimiento.
- Velocidad de deslizamiento.
- Velocidad de carrera por paredes.
- Daño cuerpo a cuerpo.
- Capacidad máxima de energía.
- Recuperación de energía.
- Potencia de habilidades.

Cada estadística tendrá su propia progresión y sus propios límites.

## 5. Habilidades

Existirán habilidades activas y pasivas.

### Activas

- El jugador tendrá exactamente dos espacios equipables.
- Tendrán sistemas de recarga mediante enfriamiento y, cuando corresponda, consumo de energía.
- Algunas habilidades podrán necesitar bastante energía.
- Sus costes y tiempos de recarga podrán mejorarse respetando el equilibrio.

### Pasivas

- Algunas serán permanentes al desbloquearlas.
- Otras necesitarán equiparse.
- No ocuparán los espacios de habilidades activas.

Las habilidades deberán ofrecer ventajas reales en combate, movilidad o defensa.

## 6. Progresión de armas

> **Sustituido el 2026-12-28** (v0.52.0): las armas ya no se mejoran con Maná en la progresión. Se compran en la tienda
> ([tienda.md](tienda.md)) y cambian con sus accesorios ([accesorios.md](accesorios.md)). Lo de abajo queda como historial.

Cada arma tendrá su propia progresión. Se permitirán estas categorías de mejora:

- Aumento de daño.
- Mayor velocidad de disparo.
- Menores tiempos de recarga o enfriamiento.
- Nuevos efectos especiales.
- Cambios visuales que reflejen las mejoras.

La estructura combinará niveles y modificaciones especiales.

No se desean transformaciones radicales que cambien completamente el funcionamiento original de las armas.

Las mejoras deben respetar la identidad y mecánicas originales de cada arma.

## 7. Recompensas de jefes

Cada jefe tendrá un arma exclusiva como recompensa principal. Además, podrá entregar:

- Maná.
- Coleccionables.
- Objetos especiales.
- Recompensas relacionadas con la historia.

Las recompensas adicionales podrán variar entre jefes.

No sustituir las armas exclusivas por recompensas genéricas.

## 8. Exploración y secretos

Los escenarios contendrán:

- Maná.
- Coleccionables.
- Modificaciones visuales del robot.
- Zonas secretas y caminos ocultos.

Los secretos podrán proporcionar recompensas exclusivas o recompensas que también se puedan conseguir por otros medios.

No incluir mejoras permanentes ni habilidades nuevas como recompensas directas de exploración en esta configuración inicial.

## 9. Personalización visual

Las mejoras deberán reflejarse visualmente en el robot. Podrán modificarse:

- Brazos y armadura.
- Piernas y sistema de movimiento.
- Pecho y núcleo de energía.
- Cabeza y sensores.
- Efectos visuales de energía y partículas.

Los cambios deben ser visibles y coherentes con las mejoras adquiridas.

## 10. Progresión de campaña

Las regiones desbloquearán nuevas ramas y ampliarán las existentes. La progresión debe combinar:

- Mejoras de poder.
- Nuevas posibilidades de combate.
- Desafíos progresivamente exigentes.
- Recompensas de campaña.

Al completar la historia, el jugador podrá seguir explorando, mejorando su robot y desbloqueando desafíos y mejoras de final de juego.

## 11. Economía y reinicio

El Maná conseguido por los enemigos dependerá de su dificultad.

El jugador podrá reiniciar sus mejoras, recuperando solamente una parte del Maná gastado.

El porcentaje de devolución todavía no está definido.

## 12. Interfaz

La progresión tendrá una organización visual híbrida:

- Un árbol general de mejoras.
- Categorías diferenciadas.
- Apartados individuales para las armas.
- Apartados para habilidades y estadísticas.
- Contador de Maná siempre visible en las pantallas pertinentes.

La interfaz debe estar diseñada para pantallas táctiles Android y ser fácil de navegar.

## 13. Ritmo de progresión

La progresión será lenta y significativa: cada mejora debe sentirse importante.

No queremos que el jugador desbloquee mejoras constantemente sin valorar su utilidad.

El coste, potencia y frecuencia de las mejoras deben equilibrarse mediante pruebas.

## 14. Plan de implementación

El sistema se desarrollará en ocho fases:

1. Arquitectura general, estructura de datos y guardado.
2. Economía del Maná y recogida de recursos.
3. Árbol general de mejoras.
4. Sistema de habilidades activas y pasivas.
5. Mejoras individuales de armas.
6. Recompensas de jefes y exploración.
7. Interfaz y menú de progresión.
8. Equilibrio, integración y pruebas finales.

## 15. Reglas obligatorias de desarrollo

Antes de implementar cualquier fase:

- Inspeccionar el proyecto existente.
- Identificar los sistemas que ya funcionan.
- Reutilizar código y recursos existentes siempre que sea posible.
- No sustituir sistemas funcionales sin necesidad.
- No modificar controles, movimiento, armas, enemigos o mapas si la fase no lo requiere.
- No inventar mecánicas, precios, estadísticas ni recompensas definitivas que no estén especificadas.
- Mantener compatibilidad con Android.
- Optimizar partículas, efectos, interfaces y guardado.
- Probar cada fase antes de continuar.
- Informar de los archivos modificados, errores encontrados y pruebas realizadas.

Este documento es la referencia principal de diseño. Si existe alguna contradicción entre una implementación y estas decisiones, se debe consultar antes de modificar el diseño.
