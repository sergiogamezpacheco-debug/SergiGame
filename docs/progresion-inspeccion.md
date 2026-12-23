# Progresión: qué se reutiliza del juego actual

Revisión del código en la v0.28.0, antes de empezar la fase 1. No se ha implementado nada.
El diseño está en [progresion.md](progresion.md).

| Fase | Ya existe | Falta |
| --- | --- | --- |
| 1. Datos y guardado | `settings.gd` guarda ajustes, equipamiento y campaña en `user://settings.cfg`, y salva solo al pausar o salir | Datos propios de la progresión. Al subir `SETTINGS_VERSION` solo se conservan las claves de `PLAYER_PREFS` |
| 2. Maná | `Enemy.killed` avisa de cada baja y `Arena` ya lo escucha. `gore.gd` (MultiMesh) y `ProjectilePool` son modelos de reserva fija para partículas | Partículas, contador, valor por enemigo y contenedores destruibles (los barriles y cajas de los mapas son decorado) |
| 3. Árbol y estadísticas | Correr, deslizar y pared leen sus valores de `Settings`; el daño entra por `Player.take_damage` y el cuerpo a cuerpo por `melee_sweep` | Capa de modificadores. `Player.HEALTH_MAX` es una constante que usan el jugador, el HUD y las pruebas |
| 4. Habilidades | Botón especial táctil (`special_button.gd`), `TouchRouter` y editor de disposición del HUD | Los dos espacios activos, las pasivas y la energía de combate. La `energy` de `weapon.gd` es munición de cada arma y debe quedar separada |
| 5. Armas | Cada arma es un archivo con daño, cadencia y recarga en variables, creado por `WeaponRegistry.create` | Niveles y modificaciones. Los nombres de las variables de daño cambian de un arma a otra |
| 6. Jefes y secretos | `WeaponRegistry.LOCKED_BY`: Samurái (Katana) y Guardián (Brazales) | Coleccionables, secretos y recompensas adicionales |
| 7. Interfaz | `main_menu.gd` (pantallas, paneles, pestañas, arsenal) y `ui_theme.gd` | Pantallas de progresión y contador de Maná |
| 8. Pruebas | Pruebas automáticas en `tests/` y compilación del APK en GitHub Actions | Pruebas de progresión |

## Puntos que tiene que decidir Sergio

1. **Personaje.** El documento habla de "su robot", pero el menú usa el modelo Esquirla y el robot FBX
   está solo en la Fundición. Hay que saber en cuál se verán las mejoras (fases 6 y 7).
2. **Ajustes de prueba.** Las velocidades y la regeneración se pueden cambiar en Configuración. Las mejoras
   se aplicarían encima de esos valores, sin sobrescribirlos.
3. **Valores sin definir.** Porcentaje de devolución, precios y costes: irán como provisionales y en un solo sitio.
