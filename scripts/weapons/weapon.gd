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
## La rueda de armas, el HUD y los controles táctiles se adaptan solos.

var display_name := "Arma"
var description := ""
var color := Color.WHITE
## Silueta para la rueda: polígono en coordenadas -1..1.
var shape: Array = []
## Automática: dispara mientras se mantiene. Semiautomática: un disparo por pulsación.
var automatic := false
var fire_rate := 4.0          # disparos por segundo
var sound := "shot_light"
var kick := 0.05              # sacudida visual de cámara por disparo (no mueve la mira)


## Ejecuta UN disparo. ctrl da acceso a cámara, jugador, física y efectos.
func fire(_ctrl: WeaponController) -> void:
	pass


## Se llama cada fotograma de física para todas las armas (calor, proyectiles en vuelo...).
func tick(_ctrl: WeaponController, _delta: float, _trigger_held: bool, _is_current: bool) -> void:
	pass


## false bloquea el disparo (por ejemplo, sobrecalentada).
func can_fire() -> bool:
	return true


## Medidor opcional para el HUD (0..1), -1 si el arma no tiene.
func hud_meter() -> float:
	return -1.0


func hud_meter_color() -> Color:
	return color
