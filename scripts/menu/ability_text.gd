class_name AbilityText
## Textos de las habilidades. Todo sale de Progression y de AbilityConfig.

## Textos del botón cuando no se puede hacer nada.
const NO_ACTION := ["ESPACIOS LLENOS", "TOPE DE PASIVAS", "SIEMPRE ACTIVA", "BLOQUEADA"]


const FIELDS := {"cost": "Energía", "cooldown": "Reutilización", "power": "Potencia", "duration": "Duración", "radius": "Radio"}


## Un valor suelto con su unidad.
static func field(name: String, value: float, id: String) -> String:
	if name == "power" and ProgressionCatalog.ability(id).get("mode", "") == "mult":
		return "+%s %%" % _num(value * 100.0)
	return _num(value) + {"cooldown": " s", "duration": " s", "radius": " m"}.get(name, "")


static func name_of(id: String) -> String:
	return ProgressionCatalog.ability(id).get("name", id)


## "nivel 2 de 4", o nada si no admite mejoras.
static func level(id: String) -> String:
	var most := Progression.ability_max_level(id)
	return "nivel %d de %d" % [Progression.ability_level(id), most] if most > 1 and Progression.has_ability(id) else ""


## Los valores de ahora, con las mejoras: "Energía 50 · Reutilización 12 s · Potencia 40".
static func numbers(id: String) -> String:
	var def := ProgressionCatalog.ability(id)
	var parts: Array[String] = []
	if ProgressionCatalog.is_active(id):
		parts.append("Energía %s" % _num(Progression.ability_value(id, "cost")))
		if float(def.get("cooldown", 0.0)) > 0.0:
			parts.append("Reutilización %s s" % _num(Progression.ability_value(id, "cooldown")))
	var power := Progression.ability_value(id, "power")
	parts.append("Potencia %s" % ("+%s %%" % _num(power * 100.0) if def.get("mode", "") == "mult" else _num(power)))
	if def.has("duration"):
		parts.append("Duración %s s" % _num(Progression.ability_value(id, "duration")))
	if def.has("radius"):
		parts.append("Radio %s m" % _num(Progression.ability_value(id, "radius")))
	return "  ·  ".join(parts)


static func _num(value: float) -> String:
	var v := snappedf(value, 0.1)
	return str(int(v)) if v == floorf(v) else str(v).replace(".", ",")


## Lo que falta para poder desbloquearla. Vacío si solo hay que comprarla.
static func missing(id: String) -> Array[String]:
	var up := ProgressionCatalog.unlocker(id)
	if up == "":
		return []
	return UpgradeText.missing(up)


## Lo que se lee en su botón.
static func action(id: String) -> String:
	if not Progression.has_ability(id):
		return "VER MEJORA" if ProgressionCatalog.unlocker(id) != "" else "BLOQUEADA"
	if ProgressionCatalog.is_passive(id):
		if ProgressionCatalog.ability(id).get("permanent", false):
			return "SIEMPRE ACTIVA"
		if Progression.passive_equipped(id):
			return "QUITAR"
		return "TOPE DE PASIVAS" if Progression.passives_full() else "EQUIPAR"
	var slots := Progression.active_abilities()
	if id in slots:
		return "QUITAR"
	return "EQUIPAR" if "" in slots else "ESPACIOS LLENOS"
