class_name AbilityRunner
extends Node3D
## Habilidades y energía durante la partida: usa las dos activas equipadas, cuenta su reutilización,
## recupera energía y suelta las partículas de energía de los enemigos. Las pasivas no pasan por aquí:
## las aplica Progression.stat(). Qué hace cada una está en AbilityConfig.
##
## AÑADIR UN EFECTO: una rama en _apply() y, si a veces no serviría de nada, otra en _useful().

signal used(slot: int)
## reason: "cooldown", "energy" o "useless" (no serviría de nada ahora).
signal denied(slot: int, reason: String)

var player: Player
var orbs: EnergyOrbs
## Las equipadas al empezar. No cambian durante la partida.
var slots: Array = []
var _uses: Array[int] = []       # usos guardados
var _wait: Array[float] = []     # segundos hasta recuperar el siguiente uso
var _boost_left := {}            # {habilidad: segundos que le quedan}
var _since_use := 100.0
var _regen := 0.0
# Valores con las mejoras: se leen al empezar y al cambiar una mejora, no en cada fotograma.
var _cost: Array[float] = []
var _cooldown: Array[float] = []


func setup(p: Player, arena: Arena) -> void:
	player = p
	slots = Progression.active_abilities()
	Progression.loadout_locked = true
	Progression.upgrades_changed.connect(_read_values)
	set_physics_process(any_equipped())
	if any_equipped():
		orbs = EnergyOrbs.new()
		orbs.player = p
		add_child(orbs)
		arena.enemy_killed.connect(_on_enemy_killed)
		player.died.connect(_end_boosts)
	restart()


func _exit_tree() -> void:
	_end_boosts()
	Progression.loadout_locked = false


func any_equipped() -> bool:
	return slots.any(func(id: String) -> bool: return id != "")


## Al empezar el nivel o reiniciarlo: energía y usos como al principio.
func restart() -> void:
	_end_boosts()
	_read_values()
	_uses.clear()
	_wait.clear()
	for i in slots.size():
		_uses.append(max_uses(i))
		_wait.append(0.0)
	_since_use = 100.0
	Progression.refill_energy()


func _read_values() -> void:
	_regen = AbilityConfig.ENERGY_REGEN * Progression.stat("energy_regen", 1.0)
	_cost.clear()
	_cooldown.clear()
	for id: String in slots:
		_cost.append(Progression.ability_value(id, "cost") if id != "" else 0.0)
		_cooldown.append(Progression.ability_value(id, "cooldown") if id != "" else 0.0)


func definition(slot: int) -> Dictionary:
	return ProgressionCatalog.ability(slots[slot])


func max_uses(slot: int) -> int:
	return maxi(int(definition(slot).get("charges", 1)), 1)


func uses(slot: int) -> int:
	return _uses[slot]


func cost(slot: int) -> float:
	return _cost[slot]


## Segundos hasta recuperar un uso (0 si están todos).
func wait_left(slot: int) -> float:
	return _wait[slot]


func wait_ratio(slot: int) -> float:
	return _wait[slot] / _cooldown[slot] if _cooldown[slot] > 0.0 else 0.0


func has_energy(slot: int) -> bool:
	return Progression.energy() >= _cost[slot]


## Por qué no se puede usar ahora: "" si se puede.
func blocked_by(slot: int) -> String:
	if slot < 0 or slot >= slots.size() or slots[slot] == "":
		return "empty"
	if _uses[slot] <= 0:
		return "cooldown"
	if not has_energy(slot):
		return "energy"
	return "" if _useful(slots[slot]) else "useless"


## Usa la habilidad de un espacio. Si no se puede, no gasta nada y devuelve false.
func use(slot: int) -> bool:
	var why := blocked_by(slot)
	if why != "":
		if why != "empty":
			denied.emit(slot, why)
			Sfx.play("empty")
		return false
	Progression.use_energy(_cost[slot])
	_since_use = 0.0
	if _cooldown[slot] > 0.0:
		_uses[slot] -= 1
		if _wait[slot] <= 0.0:
			_wait[slot] = _cooldown[slot]
	_apply(slots[slot])
	used.emit(slot)
	return true


func _physics_process(delta: float) -> void:
	_since_use += delta
	if _since_use >= AbilityConfig.ENERGY_REGEN_DELAY:
		Progression.add_energy(_regen * delta)
	for i in slots.size():
		if _wait[i] > 0.0:
			_wait[i] -= delta
			if _wait[i] <= 0.0:
				_uses[i] += 1
				_wait[i] = _wait[i] + _cooldown[i] if _uses[i] < max_uses(i) else 0.0
	for id: String in _boost_left.keys():
		_boost_left[id] -= delta
		if _boost_left[id] <= 0.0:
			_boost_left.erase(id)
			Progression.clear_boost(id)


func _end_boosts() -> void:
	for id: String in _boost_left:
		Progression.clear_boost(id)
	_boost_left.clear()


# ------------------------------------------------------------------ efectos

func _useful(id: String) -> bool:
	match ProgressionCatalog.ability(id).get("effect", ""):
		"heal":
			return player.health < player.health_max
	return true


func _apply(id: String) -> void:
	var def := ProgressionCatalog.ability(id)
	var power := Progression.ability_value(id, "power")
	var at := player.global_position + Vector3(0, 0.9, 0)
	match def.get("effect", ""):
		"heal":
			player.health = minf(player.health + power, player.health_max)
			Sfx.play("brazal_life")
		"area_damage":
			player.weapons.area_damage(at, Progression.ability_value(id, "radius"), power, "voltaico")
			player.add_shake(0.2)
			if Fx.instance:
				# En corro y a ras de suelo: los trozos no pasan por delante de la cámara.
				for i in 6:
					var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0)
					Fx.instance.burst(player.global_position + out * 4.0 + Vector3(0, 0.2, 0), EnergyOrbs.ENERGY_COLOR, 3, 4.0)
			Sfx.play("explosion")
		"boost":
			_boost_left[id] = Progression.ability_value(id, "duration")
			Progression.set_boost(id, def["stat"], def.get("mode", "add"), power)
			Sfx.play("volt_ready")
		_:
			push_warning("Habilidad sin efecto conocido: " + id)


# ------------------------------------------------------------------ partículas de energía

func _on_enemy_killed(e: Enemy, kind: String) -> void:
	if e.has_meta("energy_dropped"):
		return
	e.set_meta("energy_dropped", true)
	orbs.burst(e.global_position + Vector3(0, e.radius, 0), AbilityConfig.drop(kind), ManaConfig.is_boss(kind))
