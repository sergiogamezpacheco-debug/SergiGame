# Dos armas, inventario médico y reanimación (v0.65.0)

## Qué hay
- **Dos ranuras** (`WeaponRegistry.SLOTS`): principal y secundaria. Las de cuerpo a cuerpo y las pistolas son secundarias. Los guardados con cuatro armas se quedan con una de cada, primero las favoritas (`WeaponRegistry.arrange`).
- **HUD de armas** (`scripts/ui/weapon_slots.gd`): dos rectángulos con la silueta sacada del modelo (`tools/weapon_icons.gd` y `.py`).
- **Botones** (`scripts/ui/`): apuntar (alternar desde la v0.67.0: un toque apunta y otro baja), agacharse (alternar), disparar (opcional, Configuración) y empujar (solo sale en Zombis con alguien pegado).
- **`Gear`** (`scripts/zombies/supplies/gear.gd`): lo que se hace con las manos aparte de disparar. Lo usan `main.gd` y `zombie_explore.gd`.
- **`MedkitHands`**: sacar, guardar y usar botiquín, pastillas y adrenalina. **`GestureHand`**: recoger, soltar, empujar y dar la mano.
- **`WeaponPickup`**: un arma en el suelo. Al cogerla se intercambia con la que se lleva; es siempre el mismo objeto, así que nada se duplica.

## Valores
| Qué | Valor | De quién |
|---|---|---|
| Máximos | 1 botiquín, 3 pastillas, 3 adrenalinas | Sergio |
| Reanimar | 4 s, con el 40 % de vida; un golpe o alejarse lo corta | Sergio (4 s) |
| Pastillas | 50 de vida temporal, que baja 0,27 por segundo | Sergio, «como en Left 4 Dead» |
| Adrenalina | estamina llena y sin gasto 8 s | Sergio |
| Se empieza con | 1 de cada | provisional |
| Agachado | mitad de velocidad | provisional |
| Empujón | sin daño, cada 0,9 s | provisional |
| Vendar a otro | 2,4 s | provisional |
| En la granja | 2 pastillas, 1 adrenalina y 2 armas de las que ya se tienen | provisional |

## En grupo
Decide el anfitrión: soltar, coger, cambiar de arma, curar y reanimar se piden y se comprueban (distancia, tiempo y que se lleve de verdad). `NetSession.PROTOCOL` es 3 desde la v0.67.0 (arma y mira nuevas): todos los móviles necesitan esta versión.

## Pruebas
`gear_test`, `coop_test` (`ONLY=carga,lanzar,equipo,abatido`) y capturas con `capture_gear`. Las pruebas de armas llevan más de dos con `WeaponRegistry.free_slots`. Las de esquivar jefes corren con el botón de sprint: andando (8,5 m/s) algunos ataques alcanzan.
