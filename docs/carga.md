# Pantalla de carga y preparación de sombreadores (v0.46.0)

Dos fallos que vio Sergio en su A53, con la misma raíz: el motor compila cada material la primera vez que lo dibuja, y otra
vez distinta la primera vez que lo alcanza una luz.

- **Bajón con el primer misil:** en la campaña no hay luces normales (las de los niveles son falsas), así que la de la
  explosión obligaba a compilar de golpe todo lo que se veía. Pasaba igual con Infierno líquido.
- **Pantalla negra al entrar:** el nivel se construía y compilaba detrás de un fundido en negro.

## Qué se hace ahora

- `LoadingScreen` se abre en `MainMenu.change_scene` y sigue puesta durante el cambio de escena.
- `ShaderWarmup` dibuja, detrás de ella, un cuadradito con cada material, sin luz y con luz.
- `Weapon.prepare()`: cada arma crea ahí sus mallas y luces, no en el primer disparo. Un arma nueva con luz o proyectiles
  propios debe usarla.
- `Gore` detiene el tiempo mientras prepara lo suyo: si no, caducaba antes de dibujarse.

La primera carga de cada versión tarda más, porque se prepara todo. El motor guarda el resultado para las siguientes.

Medido en ordenador sin tarjeta gráfica, nivel 1: el fotograma de la primera explosión pasa de 1.848 ms a unos 55 ms, lo
normal ahí. La primera carga tarda unos 11 s y las siguientes, 1,7 s. **En un móvil no se ha medido.**
