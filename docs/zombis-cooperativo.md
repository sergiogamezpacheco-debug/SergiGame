# Zombis: cooperativo, helipuerto y rescate (Fase 7, v0.63.0)

Hasta cuatro jugadores. **Probado con varios juegos conectados en un ordenador; todavía no con teléfonos.**

## Red (`scripts/zombies/net/`)

| Archivo | Qué hace |
|---|---|
| `net_session.gd` | La sala: código, miembros, anfitrión, latido, reconexión y relevo del anfitrión. |
| `lan_link.gd` | Conexión directa en la misma wifi (ENet). |
| `relay_config.gd` | Dirección del servidor de salas (`servidor/`). Vacía = solo wifi, y el menú no ofrece internet. |
| `coop_match.gd` | Mantiene la partida igual en todos. |
| `remote_player.gd`, `remote_weapons.gd` | El compañero, con cuerpo y arma. |
| `team_hud.gd` | Lista de compañeros, marcas, flechas y avisos de conexión. |

- **Manda el anfitrión** en zombis, civiles, casa, cajas, oleadas, abatidos y rescate. Cada móvil lleva su movimiento, sus disparos
  y su vida, y el anfitrión comprueba lo que recibe (daño, distancia, curas, tablones y recogidas).
- Posiciones 15 veces por segundo; lo demás, seguro y en orden. `full_state()` contiene la partida entera: con eso se vuelve de un
  corte y se hereda el puesto de anfitrión (unos 6 s).
- Si se cierra la aplicación del todo no se puede volver a la misma partida. Quien tiene la partida modificada puede mentir sobre su
  posición y su vida: solo se frenan las trampas sencillas.

## Helipuerto y viaje (`transport/`)

`zombie_lobby.gd` es la escena de espera; `level_helipuerto.gd`, el escenario; `transport_heli.gd`, el helicóptero (ocho asientos). El
anfitrión da la salida: quien no haya subido en 10 s va solo a su asiento.

## Rescate (`rescue/`)

`rescue.gd` empieza al superar la última oleada: aviso, llegada, embarque, cierre y despegue. Los números están en
`rescue_config.gd` (PROVISIONALES). Las diez oleadas no cambian. Se gana con todos los civiles y todos los jugadores en pie dentro.
Un abatido retiene el despegue hasta que lo levantan o muere; un muerto no cuenta como superviviente.

## Resultados

`match_stats.gd` cuenta por jugador; `match_rewards.gd` tiene las recompensas, APAGADAS hasta que Sergio decida si Zombis da Maná.

## Pruebas

`heliport_test`, `rescue_test`, `net_test` y `coop_test` (abre varios juegos de verdad: `JUGADORES=4`, `ONLY=diez`, `ONLY=coste`,
`ONLY=relevo`).
