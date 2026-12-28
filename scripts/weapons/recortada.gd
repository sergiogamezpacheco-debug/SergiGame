class_name Recortada
extends Rifle
## Escopeta recortada de doble cañón, estilo Mad Max: dos disparos casi seguidos, muy fuertes y muy abiertos. Después
## se abre la báscula, saltan los cartuchos gastados y entran dos nuevos de una vez. Números en RifleConfig.

var _to_eject := 0


func _init() -> void:
	super("recortada")
	display_name = "Recortada de doble cañón"
	description = "Dos cañones serrados y diez perdigones en cada uno. Nada pega más de cerca, pero el retroceso es brutal y hay que recargar cada dos disparos."
	color = Color(0.8, 0.5, 0.28)
	show_scale = 1.05
	shape = [Vector2(1, 0.22), Vector2(0.86, 0.35), Vector2(0.56, 0), Vector2(0.51, 0.07), Vector2(0.34, 0.09), Vector2(0.28, 0.04), Vector2(0.27, -0.04), Vector2(0.09, -0.06), Vector2(-0.1, -0.02),
		Vector2(-0.31, -0.02), Vector2(-0.52, -0.06), Vector2(-0.57, -0.12), Vector2(-0.94, -0.12), Vector2(-1, -0.13), Vector2(-1, -0.23), Vector2(-0.89, -0.26), Vector2(-0.87, -0.23), Vector2(-0.68, -0.24),
		Vector2(-0.59, -0.2), Vector2(-0.57, -0.23), Vector2(-0.44, -0.23), Vector2(-0.34, -0.2), Vector2(-0.3, -0.23), Vector2(0.48, -0.26), Vector2(0.46, -0.34), Vector2(0.52, -0.31), Vector2(0.54, -0.35),
		Vector2(0.5, -0.26), Vector2(0.62, -0.27), Vector2(0.58, -0.21), Vector2(0.67, -0.2), Vector2(0.78, -0.12), Vector2(0.92, 0.06)]


func mode_text() -> String:
	return "%d perdigones" % int(stat("pellets"))


func _shots(ctrl: WeaponController) -> void:
	_pellets(ctrl)


## Los cartuchos gastados se quedan dentro hasta que se abre.
func _after_shot(_ctrl: WeaponController) -> void:
	pass


func start_reload() -> bool:
	_to_eject = mag_size - mag
	return super()


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	super(ctrl, delta, held, cur)
	if cur and _to_eject > 0 and reload_progress() >= BreakModel.OPEN + 0.06:
		for i in _to_eject:
			_eject(ctrl)
		_to_eject = 0


func _reload_sounds() -> void:
	if reload_left <= 0.0:
		return
	var steps := [[BreakModel.OPEN - 0.04, "recortada_open"], [BreakModel.IN - 0.06, "recortada_shells"], [BreakModel.CLOSE + 0.04, "recortada_close"]]
	if _step < steps.size() and reload_progress() >= steps[_step][0]:
		Sfx.play(steps[_step][1], 1.0, -2.0)
		_step += 1


func prepare(ctrl: WeaponController) -> void:
	super(ctrl)
	casings = ShellCasings.of(ctrl, true)


func _make_model(root: Node3D) -> RifleModel:
	return BreakModel.new(rifle, root)


func stats() -> Array:
	var d := stat("damage")
	var n := int(stat("pellets"))
	return [["Daño", d * n / 130.0, "%s por disparo (%d perdigones de %s)" % [num(d * n), n, num(d)]],
		["Cadencia", fire_rate / 20.0, "%s disparos/s, dos y a recargar" % num(fire_rate)],
		["Precisión", clampf(1.0 - stat("spread") / 8.0, 0.05, 1.0), "abre los perdigones %s°" % num(stat("spread"))],
		["Control", clampf(1.0 - stat("recoil_up") / 7.4, 0.05, 1.0), "sube %.1f° por disparo" % stat("recoil_up")],
		["Alcance", stat("falloff_from") / 80.0, "muy corto: pierde fuerza a partir de %d m" % int(stat("falloff_from"))],
		["Cartuchos", mag_size / 60.0, "%d, %.2f s de recarga" % [mag_size, stat("reload")]],
		["Modos de tiro", 1.0 / 3.0, "doble cañón"]]
