class_name EnergyBar
extends Control
## Barra de energía, encima de la de vida y dividida en cargas (AbilityConfig.ENERGY_CHARGE): las llenas
## se ven vivas y la que se está llenando, apagada. Solo existe si se lleva alguna habilidad activa.
## Solo se redibuja cuando la energía cambia.

const FLASH_TIME := 0.35

var abilities: AbilityRunner
var anchor_control: JumpSlideButton
var _flash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Progression.energy_changed.connect(func(_c: float, _m: float) -> void: queue_redraw())
	Settings.changed.connect(queue_redraw)
	abilities.denied.connect(_on_denied)
	set_process(false)


func _on_denied(_slot: int, reason: String) -> void:
	if reason == "energy":
		_flash = FLASH_TIME
		set_process(true)
		queue_redraw()


func _process(delta: float) -> void:
	_flash -= delta
	if _flash <= 0.0:
		set_process(false)
		queue_redraw()


## Cargas completas ahora mismo.
static func charges() -> int:
	return int(Progression.energy() / AbilityConfig.ENERGY_CHARGE + 0.0001)


func _draw() -> void:
	var u := anchor_control.unit
	var h := anchor_control.half_extent()
	var bh := maxf(6.0, u * 0.018)
	var gap := u * 0.012
	# Las otras dos barras: estamina y vida (StaminaBar y CombatOverlay).
	var at := anchor_control.center + Vector2(-h.x, -h.y - bh * 3.0 - u * 0.02 - gap * 2.0)
	var most := Progression.energy_max()
	var now := Progression.energy()
	var n := ceili(most / AbilityConfig.ENERGY_CHARGE)
	var space := u * 0.005
	var w := h.x * 2.0
	for i in n:
		var from := i * AbilityConfig.ENERGY_CHARGE
		var size := minf(AbilityConfig.ENERGY_CHARGE, most - from)
		var rect := Rect2(at + Vector2(w * from / most, 0), Vector2(w * size / most - space, bh))
		draw_rect(rect, Color(0, 0, 0, 0.45))
		var k := clampf((now - from) / size, 0.0, 1.0)
		if k > 0.0:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x * k, bh)), EnergyOrbs.ENERGY_COLOR if k >= 1.0 else Color(0.75, 0.55, 0.15, 0.85))
		draw_rect(rect, Color(1, 0.25, 0.2) if _flash > 0.0 else Color(1, 1, 1, 0.5), false, 1.5)
