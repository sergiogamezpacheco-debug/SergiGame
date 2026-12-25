# Verdadero jefe final de Japón: Ronin carmesí (v0.37.0)

Aparece en el nivel 5 (El Templo del Samurái) cuando el Samurái infernal cae. Sigue la imagen de referencia: sombrero cónico ancho, cara de calavera metálica medio oculta con un ojo rojo, túnica blanca de mangas anchas con llamas negras y sangre en el bajo, espada roja larga y dos espadas envainadas. No se han copiado la firma ni las letras de la imagen. **El nombre es provisional.**

| Archivo | Qué hace |
|---|---|
| `scripts/enemies/ronin_carmesi.gd` | Comportamiento, fases, combinaciones y **todos los valores ajustables** (al principio) |
| `scripts/enemies/ronin_model.gd` | Modelo (17 mallas, 3.908 triángulos), 17 poses y espectros |
| `scripts/enemies/ronin_hazards.gd` | Lo que deja en la arena: líneas, lunas, cuchillas, ondas, juicio y río. Todo reservado de antemano |
| `scripts/enemies/ronin_intro.gd` | Cinemática |
| `tools/gen_ronin.py` | Genera `assets/textures/ronin.png` |

## Cinemática

El Samurái cae de rodillas (1,1 s, todavía mandas tú), un destello lo cruza, el Ronin ya está delante, el Samurái se parte en dos (con `LimbCutter`, el sistema de cortes que ya existía), su sangre forma un río y la cámara presenta al Ronin. La cámara se va unos 4,9 s. El destello apaga la luz roja del Samurái.

- **Primera vez:** entera. **Repetir el nivel:** lo mismo en el sitio, sin quitarte la cámara (2 s).
- **Morir contra el Ronin:** el reintento empieza directamente contra él, en 1 s, sin repetir al Samurái (opción `retry_wave` de los encuentros en `campaign.gd`).
- Se guarda en `boss_fights["ronin"]` (`intro`, `attempts`, `defeated`), solo en la campaña.

## Fases y ataques

Vida 6.000 (Samurái 4.500, Guardián 5.600, Grandullón 6.500). Un golpe enorme no se salta una fase. Al empezar cada una, enseña primero lo que acaba de desbloquear.

| Fase | Ataque | Aviso | Cómo se esquiva | Daño |
|---|---|---|---|---|
| 1 · El verdugo (100-65 %) | Corte instantáneo | Postura y línea roja 0,78 s; el corte explota 0,4 s después | Salir de la línea | 22-24 |
| | Luna sangrienta | La postura dice qué luna viene; sombra roja en el suelo | Horizontal: saltar o deslizarse. Diagonal, vertical o cruzada: apartarse | 14-16 |
| | Danza de espectros | Copias grises que flotan, sin ojo y con la espada apagada | Solo daña el de la espada roja; 200 de daño al verdadero la deshacen y lo dejan vendido | 22-26 |
| 2 · La pesadilla (65-30 %) | Sepultura roja | Franjas en abanico 0,95 s | Entre franjas, o pegado a él | 24-26 |
| | Círculo de ejecución | Zona marcada 1 s y después una onda baja | Salir o saltar la onda | 26-28 |
| | Mil cortes | Líneas que explotan 0,85 s después; el centro te sigue a 9 m/s (tú corres a 20) | No pararse; al acabar queda vendido | 13 por línea |
| 3 · El infierno (30-0 %) | Río de sangre | 1,5 s con crestas claras | Saltarlo o rodearlo; ocupa como mucho un 14 % de la arena | 9 cada 0,4 s dentro |
| | Juicio carmesí | Franja de 7 m, 1,7 s; se fija 0,45 s antes de caer | Salir de lado; después queda vendido | 46 |

**Combinaciones** (`FOLLOW`): el segundo ataque no empieza hasta que lo marcado por el primero está terminando, así que no coinciden dos peligros sin salida. Con el río en marcha solo usa Corte instantáneo y Luna. Nunca recibes dos golpes en menos de 0,35 s. Elige según la distancia, si te mueves y qué lleva más tiempo sin usar.

Si estás muy cerca, se aparta antes de lanzar lunas; si te le echas encima, no las lanza y contesta con un corte.

## Equilibrio medido

Con un jugador automático que tarda 0,27 s en reaccionar y solo mira lo que ya está marcado. No sustituye a probarlo en el móvil.

- Daño recibido por minuto (la vida del jugador es 100): esquivando, entre 0 y 26 en la fase 1, entre 0 y 48 en la 2 y entre 10 y 85 en la 3. Sin moverse: 252, 423 y 615.
- Tiempo en vencerlo con una sola arma sin mejorar: Katana 56 s, Brazales 61, Matadora 67, Hojas 68, Minigun 85, Cañón voltaico 110, Lanzamisiles 153, Burst Cola 222. El Infierno líquido no basta solo (es un arma para grupos): en 330 s le quita un 44 %.

## Qué cambia en lo que ya existía

- `samurai_infernal.gd`: solo si el nivel activa `awaits_rival`, al morir espera de rodillas en vez de estallar. No da recompensa: la Katana y 250 de Maná los da el Ronin (v0.39.0).
- `level_fortaleza.gd`: una oleada más en el combate final y la zona de pruebas "ronin". La zona "samurai" sigue igual.
- `campaign.gd`: opción `retry_wave`. `combat_overlay.gd`: barra del jefe. `main_menu.gd`: fila en JUGAR.
- Al vencerlo en la campaña da la Katana infernal y 250 de Maná (v0.39.0).

## Pruebas

`godot --headless --fixed-fps 60 --path . res://tests/ronin_test.tscn` (`ONLY=modelo,ataques,espectros,rio,fases,ia,muerte,cinematica,campana,arena,armas`, `REACT=` segundos de reacción, `WEAPON=` armas). Capturas: `tests/capture_ronin.tscn` (modelo) y `tests/capture_ronin_fight.tscn` (combate).

**Pendiente de Sergio:** nombre definitivo, dificultad y FPS en su móvil.
