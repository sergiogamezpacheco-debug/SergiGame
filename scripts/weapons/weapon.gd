class_name Weapon
extends RefCounted
## Base de todas las armas.
##
## AÑADIR UN ARMA NUEVA:
##   1. Crea scripts/weapons/mi_arma.gd con `class_name MiArma` y `extends Weapon`.
##   2. Rellena los datos en _init() (nombre, color, silueta, cadencia...).
##   3. Programa fire(ctrl) con lo que hace el disparo. Usa los ayudantes del
##      WeaponController: ctrl.hitscan(), ctrl.damage_hit(), ctrl.aim_dir()...
##   4. Añade una línea en scripts/weapons/registry.gd.
##   6. Opcional: stats() para la ficha del arsenal (daño, alcance, etc.).
##   5. Opcional: build_view_model() para su aspecto en primera persona (si no, un modelo genérico).
## La rueda de armas, el HUD y los controles táctiles se adaptan solos.

var id := ""                  # identificador para guardar el equipamiento (lo pone el registro)
var display_name := "Arma"
## "fuego" o "cuerpo a cuerpo" (por ahora todas son de fuego).
var category := "fuego"
var description := ""
var color := Color.WHITE
## Silueta para la rueda: polígono en coordenadas -1..1.
var shape: Array = []
## Automática: dispara mientras se mantiene. Semiautomática: un disparo por pulsación.
var automatic := false
var fire_rate := 4.0          # disparos por segundo
var sound := "shot_light"
var kick := 0.05              # sacudida visual de cámara por disparo (no mueve la mira)
## Se sujeta con las dos manos (la mano izquierda va al cañón en primera persona).
var two_handed := false


## Construye el modelo en primera persona dentro de `root`. El origen es la empuñadura,
## el cañón apunta a -z y 1 unidad = 1 m. Usa Art.box() con materiales de Art.
func build_view_model(root: Node3D) -> void:
	var body := Art.plate(Color(0.16, 0.17, 0.2), 0.5, 0.45)
	Art.box(root, Vector3(0.07, 0.09, 0.36), Vector3(0, 0.06, -0.16), body)
	Art.box(root, Vector3(0.05, 0.12, 0.06), Vector3(0, -0.03, 0), body)
	Art.box(root, Vector3(0.02, 0.012, 0.28), Vector3(0, 0.111, -0.16), Art.glow(color, 1.0))


## Ejecuta UN disparo. ctrl da acceso a cámara, jugador, física y efectos.
func fire(_ctrl: WeaponController) -> void:
	pass


## Se llama cada fotograma de física para todas las armas (calor, proyectiles en vuelo...).
func tick(_ctrl: WeaponController, _delta: float, _trigger_held: bool, _is_current: bool) -> void:
	pass


## Animación propia del modelo en primera persona (opcional).
func view_model_tick(_delta: float, _firing: bool) -> void:
	pass


## false bloquea el disparo (por ejemplo, sobrecalentada).
func can_fire() -> bool:
	return true


## Medidor opcional para el HUD (0..1), -1 si el arma no tiene.
func hud_meter() -> float:
	return -1.0


func hud_meter_color() -> Color:
	return color


## Ficha para el arsenal: pares [nombre, valor 0..1, texto]. Por defecto solo la cadencia.
func stats() -> Array:
	return [["Cadencia", clampf(fire_rate / 15.0, 0.05, 1.0), "%s disparos/s" % str(snappedf(fire_rate, 0.1))]]
