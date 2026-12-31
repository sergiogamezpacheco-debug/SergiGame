class_name RemoteWeapons
extends WeaponController
## Las armas de otro jugador, vistas desde este móvil. Son las mismas de siempre y disparan de verdad (misiles, llamas,
## trazadoras...), pero sin hacer daño: el que cuenta es el que le manda su dueño al anfitrión (CoopMatch).
## Con `quiet`, ni siquiera se ven: así los usa quien solo necesita llevar la cuenta.

var remote: RemotePlayer
var held := false


func setup_remote(cam: Camera3D, p: RemotePlayer, profile: Dictionary) -> void:
	camera = cam
	player = p
	remote = p
	var parts: Dictionary = profile.get("parts", {})
	var skins: Dictionary = profile.get("wskins", {})
	for id: String in profile.get("weapons", []):
		var w: Weapon = (WeaponRegistry.ALL[id] as GDScript).new()
		w.id = id
		if w is Rifle:
			(w as Rifle).set_attachments(parts.get(id, {}))
			(w as Rifle).set_skin(str(skins.get(id, "")))
		weapons.append(w)
	refill_all()
	var box := BoxMesh.new()
	box.size = Vector3(0.015, 0.015, 1.0)
	for i in TRACERS:
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		_tracers.append(mi)
		_tracer_life.append(0.0)
	for w in weapons:
		w.prepare(self)
	_home = weapons.duplicate()


## La munición la cuenta su dueño (shoot() la rellena aquí para poder dibujar cada tiro): se usa la última que ha dicho.
var ammo := {}


func pack_of(index: int) -> Dictionary:
	var out := super(index)
	var a: Variant = ammo.get(out["id"])
	if a is Array:
		out["mag"] = a[0]
		out["stock" if weapons[index].stock_max >= 0 else "reserve"] = a[1]
	return out


func swap(index: int, w: Weapon) -> Weapon:
	var old := weapons[index]
	if index == current:
		old.on_unequip(self)
	weapons[index] = w
	w.prepare(self)
	ammo[w.id] = [w.mag, FieldKit.spare(w)]      # la que traía del suelo
	if index == current:
		weapon_changed.emit(current)
	return old


func select(index: int) -> void:
	take_out(index)


## Todo lo que se repite aquí es para verlo: nadie recibe daño y suena según lo lejos que esté.
func _quietly(what: Callable) -> void:
	Zombie.muted = true
	var was := Sfx.offset_db
	Sfx.offset_db = -6.0 - remote.far() * 0.55
	what.call()
	Sfx.offset_db = was
	Zombie.muted = false


func take_out(index: int) -> void:
	index = clampi(index, 0, weapons.size() - 1)
	if index == current:
		return
	weapon().on_unequip(self)
	current = index
	cooldown = 0.0
	weapon_changed.emit(current)


func hold(on: bool) -> void:
	if on == held:
		return
	held = on
	_quietly(func() -> void:
		if on:
			weapon().trigger_pressed(self)
		else:
			weapon().trigger_released(self))


func set_mode_index(m: int) -> void:
	var w := weapon()
	if not w is Rifle and "mode" in w and w.get("mode") is int and int(w.get("mode")) != m:
		w.set("mode", m)


func shoot() -> void:
	_quietly(func() -> void:
		var w := weapon()
		w.refill()
		if w is Rifle:
			(w as Rifle).burst_left = 0
		w.fire(self)
		if w is Rifle:
			(w as Rifle).burst_left = 0
		if w.sound != "":
			Sfx.play(w.sound, 1.0, w.sound_volume))


func tick(delta: float) -> void:
	_quietly(func() -> void:
		for i in weapons.size():
			weapons[i].tick(self, delta, held and i == current, i == current))
	for i in TRACERS:
		if _tracer_life[i] > 0.0:
			_tracer_life[i] -= delta
			if _tracer_life[i] <= 0.0:
				_tracers[i].visible = false


## Las ráfagas llegan disparo a disparo: aquí no sale ninguno por su cuenta.
func _fire() -> void:
	pass


## Los cristales los rompe quien dispara de verdad.
func damage_hit(hit: Dictionary, amount: float, fx := "") -> void:
	var col: Object = hit.get("collider")
	if col and not col is Enemy and col.has_method("on_hit"):
		return
	super(hit, amount, fx)
