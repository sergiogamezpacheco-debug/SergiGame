# Desmembramientos (v0.26.0)

- `scripts/game/dismember.gd`: decide qué se suelta, lanza las piezas y mantiene las heridas. Lo crea `Fx`
  y lo llama el `WeaponController` con cada impacto que hace daño, después de `Gore`.
- `scripts/enemies/limb_cutter.gd`: corta las mallas existentes por un plano y tapa los dos lados con la
  forma exacta del corte. No hay modelos nuevos: muñón y pieza salen de los mismos triángulos y materiales.
- Cada enemigo declara sus partes en `_declare_cuts()` (`Enemy.add_cut`) y qué pierde en `_on_limb_lost()`.

Copia de los cinco enemigos antes del cambio: `docs/respaldo/enemigos-v0.25.1/`. En el Cazador y el Dron solo se
han agrupado las piezas que ya tenían (cabeza, placas, cuernos, propulsores); el aspecto es idéntico.

## Cuándo se suelta una parte

Cada parte acumula `daño x capacidad del arma / vida máxima`. Al pasar su resistencia se separa. La resistencia
baja al 75 % con menos de un 35 % de vida, al 85 % si está aturdido y a la mitad con el golpe que lo mata.
Los disparos cuentan en la parte del modelo que toca antes la bala; los tajos, en la más cercana a la mira;
las explosiones, en varias, de más cerca a más lejos.

| Arma | Capacidad | Arma | Capacidad |
|---|---|---|---|
| Matadora, motosierra | 2,0 | Hojas gemelas | 0,75 |
| Lanzamisiles | 1,2 | Brazales Serpiente | 0,5 |
| Cañón voltaico, reventón de Burst Cola | 1,0 | Minigun | 0,35 |
| Matadora, escopeta | 0,9 | Burst Cola | 0,2 |
| Katana infernal | 0,8 | Infierno líquido | 0,15 |

Quemadura y veneno nunca arrancan. No cambia el daño ni la vida: **la cabeza solo se separa con el golpe que mata**.

## Qué pasa al perder cada parte

| Enemigo | Pierde | Efecto |
|---|---|---|
| Soldado | Brazo derecho | Se va con el fusil: no dispara y se mantiene lejos |
| | Una pierna / las dos | A la pata coja al 35 % / sentado, dispara desde el suelo |
| Cazador | Una delantera | 60 % de velocidad, aún salta |
| | Una trasera o dos patas | 35 %, sin salto: arremetida de 4 m a ras de suelo |
| | Tres o más | No persigue ni ataca |
| Blindado | Placas (hombros, cadera) | Solo visual: el blindaje no cambia |
| | Un cañón / la minigun | Mitad de cadencia / no dispara |
| | Brazo derecho | Dispara mucho más abierto |
| | Una pierna / las dos | 35 % / sentado, sigue disparando |
| Francotirador | Brazo derecho | Se va con el rifle: no dispara y se aleja |
| | Brazo izquierdo | Apunta un 60 % más lento y le tiembla el láser |
| | Una pierna / las dos | 35 % / sentado, sigue disparando |
| Dron | Un propulsor / dos | Escorado y al 60 % / cae al suelo |
| | Mandíbula | No dispara (el núcleo queda a la vista) |
| | Los dos cuernos | Deja de potenciar |

Brazos y piernas se cortan por arriba o por el codo y la rodilla, con el mismo efecto. Al quedar sentado bajan
también las zonas de impacto, para que el punto débil siga donde se ve.

La arremetida usa el mismo aviso y daño que el salto. Es el único ataque adaptado; ningún otro es nuevo.

## Carne y metal

Sigue `Enemy.biological`: el Cazador sangra; Soldado, Blindado, Francotirador y Dron sueltan chispas, aceite y
cables. Para que uno sangre basta cambiar esa línea en su `_build()`: el corte pasa a carne y hueso solo.

## Rendimiento

- Reserva fija de 6, 10 o 14 piezas según "Efectos visuales"; llena, se recicla la más vieja.
- Una caja por pieza, que solo choca con el escenario. Se congela al pararse; a más de 30 m no simula.
- Duran 7 s y se encogen en 1,2 s. Un rayo por paso impide que crucen paredes o suelo.
- Las mallas cortadas se preparan una por fotograma la primera vez que aparece cada tipo y se reutilizan.

Pruebas: `tests/dismember_test.tscn` (en la CI). Capturas: `tests/capture_dismember.tscn` (`ONLY=verdugo`).
Sin medir en un móvil.
