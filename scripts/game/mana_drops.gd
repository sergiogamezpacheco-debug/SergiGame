class_name ManaDrops
extends Node3D
## Une el Maná con la partida: escucha las muertes, los contenedores rotos y los encuentros
## superados, mira cuánto dan en ManaConfig y suelta las partículas. No cambia nada de ellos.

## Las pruebas automáticas lo activan para probar las partículas y los contenedores en Ceniza-4.
static var training_gives := ManaConfig.TRAINING_GIVES_MANA

var orbs: ManaOrbs
var level_id := ""
var campaign: Campaign


func setup(player: Player, arena: Arena, level: String, c: Campaign) -> void:
	level_id = level
	campaign = c
	orbs = ManaOrbs.new()
	orbs.player = player
	add_child(orbs)
	if not level_id in Campaign.LEVEL_ORDER and not training_gives:   # las zonas de los jefes también llevan Campaign
		return
	arena.enemy_killed.connect(_on_enemy_killed)
	if c:
		c.encounter_cleared.connect(_on_encounter_cleared)
	for def: Array in ManaConfig.CONTAINERS.get(level_id, []):
		var box := ManaContainer.new()
		box.kind = def[0]
		box.position = def[1]
		box.rotation_degrees.y = def[2]
		box.broken.connect(_on_container_broken)
		add_child(box)


## Suelta el Maná de `source` una sola vez, aunque avise de su muerte o rotura más veces.
func drop(source: Node3D, at: Vector3, amount: int, big := false) -> void:
	if source.has_meta("mana_dropped"):
		return
	source.set_meta("mana_dropped", true)
	orbs.burst(at, amount, big)


func _on_enemy_killed(e: Enemy, kind: String) -> void:
	drop(e, e.global_position + Vector3(0, e.radius, 0), ManaConfig.enemy(kind), ManaConfig.is_boss(kind))


func _on_container_broken(box: ManaContainer) -> void:
	drop(box, box.global_position + Vector3(0, 0.6, 0), ManaConfig.object(box.kind))


func _on_encounter_cleared(index: int) -> void:
	if not Campaign.enemies_enabled:
		return   # recorrido de pruebas sin combate
	var amount := ManaConfig.encounter(level_id, index, campaign.level.encounters.size())
	if amount > 0:
		Progression.claim_reward("encuentro/%s/%d" % [level_id, index], {"mana": amount})
