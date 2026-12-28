# Arsenal oficial (v0.15.0)

Las 8 armas oficiales sustituyen a las 15 anteriores (decidido por Sergio el 2026-12-20).
Las antiguas siguen en el historial de GitHub. Se llevan 4 equipadas, elegidas en el menú
(las favoritas primero, en el orden en que se marcan). De serie: Cañón voltaico, Katana,
Minigun y Matadora.

Todos los valores son **iniciales de prueba** y están al principio de cada archivo
(`scripts/weapons/*.gd`), como `var`, para ajustarlos fácilmente.

Desde la v0.47.0 hay además dos fusiles convencionales, AK-47 y M16: ver [fusiles.md](fusiles.md).

| Arma | Archivo | Cómo funciona | Límite |
|---|---|---|---|
| Cañón voltaico | `canon_voltaico.gd` | Rayo instantáneo de 220 que atraviesa al primero y salta al enemigo más cercano (hasta 14 m, con línea de visión): 100 / 50 / 25 / 12,5 %... mientras haya enemigos | Batería: 1 disparo cada 3 s |
| Katana infernal | `katana_infernal.gd` | Combo fijo de 4 tajos (42 / 42 / 58 / 95) al mantener el dedo; soltar lo para tras el golpe en curso. Cada tajo te impulsa hacia delante y deja fuego | 11 de estamina por golpe; sin munición |
| Lanzamisiles | `lanzamisiles.gd` | Misil de 190 en área de 6 m que derriba. Vuela recto; solo corrige hasta 0,9 rad/s hacia enemigos dentro de un cono de 22° delante del misil | 1 misil cada 4 s |
| Minigun doble | `minigun_doble.gd` | Arranca girando (0,6 s) y sube hasta 20 balas/s (24 nominales: la espera se redondea a pasos de física), munición ilimitada | Se sobrecalienta a los 5 s; 3 s para enfriar. -15 % velocidad, sin paredes, deslizamiento al 30 % |
| Burst Cola | `burst_cola.gd` | Bolas de refresco que meten presión (el enemigo se hincha), 8 de daño cada una. Al límite revienta: 120 a él, 55 en 4,5 m, empuje y presión a los cercanos (cadena) | Depósito de 30 bolas; vacío, 3 s para rellenar |
| Matadora | `matadora.gd` | Escopeta: 8 proyectiles de 14 en dos filas paralelas, sin dispersión; daño completo hasta 8 m y 40 % desde 28 m. Botón especial: tirón de cuerda (0,45 s) y motosierra; al atacar acelera y corta (156/s). Especial otra vez: vuelve a escopeta | Sin recarga |
| Infierno líquido | `infierno_liquido.gd` | Llamarada de 70° y 11 m: 75 al instante a todos, los inmoviliza 1,5 s sin empujar y arden 3 s (20/s). Ilumina la zona | 1 llamarada cada 5 s; 80 % contra blindados |
| Hojas gemelas | `hojas_gemelas.gd` | Tajos de 21 alternando brazos (7/s). Especial: lanza 4 púas (32 cada una al atravesar); especial otra vez: vuelven y hieren al volver | 6 s de recarga tras volver |

## Controles
- Disparo y ataque: la misma zona de cámara y disparo de siempre (mantener 0,3 s).
- **Botón especial** (nuevo, redondo, a la derecha): solo aparece con la Matadora y las Hojas.
  Funciona con varios dedos a la vez y se puede mover, escalar y hacer transparente en el
  editor de controles.
- El HUD muestra junto a la mira la batería, el calor, el depósito o la recarga de cada arma.

## Pruebas
`tests/weapons_test.tscn` (77 comprobaciones, en CI; `ONLY=katana,cola...` para algunas):
cada arma por separado, cambios de arma, botones especiales, recargas, sobrecalentamiento,
impactos cuerpo a cuerpo, salto y deslizamiento atacando con las 8, y coste de física.
Capturas: `tests/capture_weapons.tscn`.

## Pendiente
- Probar el equilibrio y los FPS en el móvil (A53). Medidas y ajustes de la v0.53.0: [equilibrio-arsenal.md](equilibrio-arsenal.md).
- Sonidos provisionales generados por código.
