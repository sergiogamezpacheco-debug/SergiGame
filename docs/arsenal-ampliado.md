# Arsenal ampliado y accesorios por arma (v0.56.0)

Diez armas nuevas sobre el sistema del AK-47 (`Rifle`, `RifleConfig`, `RifleModel`), la pistola pesada y la escopeta con los
valores nuevos de Sergio, y accesorios comprables para las catorce convencionales. No cambian controles, movimiento, ruleta,
legendarias, enemigos, mapas ni progresión. Son las mismas armas en la campaña y en el modo Zombis.

## Valores (`scripts/weapons/rifle_config.gd`)
Daño, cadencia y munición son los que pidió Sergio. Lo demás (recarga, dispersión, retroceso y alcance) es una propuesta.

| Arma | Id | Daño | Disparos/s | Munición | Recarga (vacía) | Dispersión | Sube | Daño completo hasta |
|---|---|---|---|---|---|---|---|---|
| HK USC | usc | 23 | 8 | 25 | 1,7 s (2,1) | 0,18° | 0,36° | 32 m |
| HK MP7 | mp7 | 16 | 13 | 40 | 1,4 s (1,8) | 0,35° | 0,30° | 18 m |
| KRISS Vector (v0.67.0) | vector | 13 | 16 | 33 | 1,5 s (1,95) | 0,32° | 0,20° | 15 m |
| HK416 / MR223 | hk416 | 25 | 9 | 30 | 1,6 s (2,0) | 0,18° | 0,50° | 55 m |
| SCAR-H / Mk 17 | scar | 38 | 6 | 20 | 1,9 s (2,5) | 0,14° | 1,30° | 80 m |
| Escopeta de corredera | escopeta | 8 × 12,5 | 1 | 6 | 0,5 s por cartucho | 4,2° | 4,6° | 12 m |
| Kel-Tec KSG | ksg | 8 × 11,25 | 1 | 12 | 0,5 s por cartucho | 3,9° | 4,3° | 12 m |
| Kral Arms Tactical | kral | 8 × 11,9 | 1 | 7 | 0,45 s por cartucho | 3,5° | 4,8° | 14 m |
| Benelli M4 | m4 | 8 × 10,6 | 2 | 7 | 0,5 s por cartucho | 3,6° | 3,2° | 15 m |
| Recortada | recortada | 10 × 13 | 4, dos y recargar | 2 | 1,9 s | 7,5° | 7,0° | 7 m |
| Pistola pesada | pistola | 70 | 2 | 7 | 1,6 s | 0,12° | 3,0° | 28 m |
| Springfield Echelon | echelon | 32 | 5 | 17 | 1,25 s (1,45) | 0,16° | 0,95° | 22 m |
| Staccato P | staccato | 38 | 5 | 17 | 1,45 s (1,65) | 0,07° | 0,75° | 30 m |

El HK416 y el SCAR-H tienen semiautomático y automático, con el botón de modo que ya usaba el M16.

## Accesorios por arma
| Hueco | AK-47, M16 | USC | MP7 | HK416, SCAR-H | Pistola pesada | 9 mm | Escopeta | KSG | Kral | M4 | Recortada |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Mira | 3 | 3 | 2 | 3 | microrrojo | microrrojo | | 2 | | 2 | |
| Cañón | 3 | 3 | 2 | 3 | compensador | compensador, silenciador | choke, freno | choke, freno | choke, freno | choke, freno | |
| Culata | 3 | 3 | | 3 | | | cantonera | cantonera | | 3 | |
| Cargador | 3 | 3 | 3 | 3 | 3 | 3 | tubo | | tubo | tubo | |
| Empuñadura | 3 | 2 | 2 | 3 | cachas | cachas | | 2 | | | cachas |
| Especial | | láser | láser | láser | | láser | portacartuchos | portacartuchos | | portacartuchos | portacartuchos |

La lista manda en `AccessoryConfig.LIST` (`rifles`). Precios: ver [tienda.md](tienda.md).

## Modelos y sonidos
- `tools/gen_arsenal.py <arma>`: los diez modelos, a partir de las fotos de Sergio y sin sus accesorios. La recortada no
  tenía foto. Para la Kral se usó como referencia la foto de una escopeta con culata superior plegada.
- `tools/gen_common_accessories.py`: piezas compartidas. Las que dependen del arma van en su `.glb` como `x_<accesorio>`.
- `tools/gen_arsenal_sounds.py`: Free Firearm Sound Library (CC0).
- La recortada se abre con `BreakModel`; el punto del láser es `LaserDot` (un rayo por paso, sin luz).

## Pruebas
`tests/arsenal_test.tscn` (en CI; `ONLY=buy,mount...`): compras, montaje, 6.358 combinaciones, daño, cadencia, recarga,
animaciones, enemigos, granja y guardado. Capturas: `tests/capture_arsenal.tscn` y `ARSENAL=usc,scar` en
`capture_customize` y `capture_shop`. Medidas de equilibrio: `tests/arsenal_audit.tscn`.

## KRISS Vector y mirilla Smile (v0.67.0)
- **Vector** (`vector`): sus valores son una propuesta. Modelo de `tools/gen_arsenal.py vector`, sacado de la foto de Sergio.
  `Vector` y `VectorModel` añaden la palanca al recargar en vacío y la inspección: se toca el rectángulo del arma que ya se
  lleva en la mano, y la cortan disparar, recargar, apuntar o cambiar. En Zombis usa munición de subfusil (180, máximo 340, paquete de 92).
  Admite los mismos huecos que el MP7 y los que marque `AccessoryConfig.LIST`.
- **Smile** (`smile`): réflex con una carita en vez del punto, para doce armas. Es cosmética (`cosmetic`): no lleva `add` ni
  `mult`, y su aumento es el mismo que apuntar sin mira. Modelo de `tools/gen_smile.py`; retículo en `tools/gen_reticles.py`.
- **Apuntar** es un interruptor (`scripts/ui/aim_button.gd`). Se baja solo al cambiar de arma, usar un objeto, caer o reaparecer.
- Capturas: `tests/capture_vector.tscn` (`PARTES=vector,smile,mapa`).
