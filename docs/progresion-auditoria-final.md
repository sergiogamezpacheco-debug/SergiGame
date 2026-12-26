# Auditoría final de la progresión (fase 8)

Cierra las fases 1 a 7. No cambia precios, armas ni mejoras. Sergio aprobó que los
entrenamientos dejen de dar Maná (`TRAINING_GIVES_MANA`).

## Pruebas

- `tests/integration_test.tscn`: el juego entero encadenado, con sus menús y cambios de escena de verdad: partida
  nueva, progresión, jefes y reinicio. `ONLY=guardados,nueva,progresion,jefes,reinicio` lanza solo algunas partes.
- `tests/saves/`: partidas escritas por nueve versiones publicadas (v0.28 a v0.39). Al cambiar el formato del
  guardado tienen que seguir abriéndose; no se editan a mano. No entran en el APK.

## Referencias medidas (v0.41.0)

| | Maná |
|---|---|
| Campaña, primera pasada con todos los secretos | 4.123 |
| Campaña repetida (sin secretos ni recompensas de encuentro) | 3.658 |
| Árbol general | 16.110 (21.370 desde la v0.43.0, con la rama Energía completa) |
| Las nueve armas | 22.600 |

## Pendiente de decidir

Ver el informe de la fase 8: habilidades definitivas, devolución
del reinicio (`REFUND_SHARE`), modificaciones visuales, objetos especiales y tope de pasivas (`PASSIVE_LIMIT`).
