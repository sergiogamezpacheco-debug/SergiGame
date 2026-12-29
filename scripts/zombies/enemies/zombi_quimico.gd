extends ZombieHuman
## Zombi con traje químico: cada disparo perfora el traje y suelta más gas. La nube va con él, y lo que deja atrás tarda
## unos segundos en irse. El gas lo lleva ToxicGas.

var leak := 0.0                   # 0 = traje entero, 1 = destrozado
var _drop_at := Vector3.INF
var _hiss := 0.0


func _init() -> void:
	super("quimico")


func _on_damaged(dmg: float) -> void:
	super(dmg)
	update_leak()


func update_leak() -> void:
	if health < max_health:
		leak = clampf((max_health - health) / (max_health * 0.85), 0.12, 1.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if not alive or leak <= 0.0:
		return
	var gas := ToxicGas.get_for(self)
	gas.follow(self, _outlet(), leak)
	if _drop_at == Vector3.INF or _drop_at.distance_to(global_position) > ZombieTypes.GAS_DROP_EVERY:
		_drop_at = global_position
		gas.leave(_outlet(), leak)
	_hiss -= delta
	if _hiss <= 0.0:
		_hiss = 0.9
		Sfx.play("cola_fizz", 0.45, _volume(-10.0))


func _outlet() -> Vector3:
	return global_position + Vector3(0, 0.45 if crawling else 1.0, 0)


func _on_death() -> void:
	super()
	if leak > 0.0:
		ToxicGas.get_for(self).leave(_outlet(), leak)


func voice_pitch() -> float:
	return 0.74            # la máscara la apaga
