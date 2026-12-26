class_name UpgradeText
## Textos de las mejoras. La lista y el árbol los toman de aquí, así que siempre dicen lo mismo.
## Todo sale de Progression y de UpgradeConfig. Con `weapon`, la mejora es de esa arma.


static func _def(id: String, weapon: String) -> Dictionary:
	return ProgressionCatalog.upgrade(id) if weapon == "" else ProgressionCatalog.weapon_upgrade(weapon, id)


static func _level(id: String, weapon: String) -> int:
	return Progression.upgrade_level(id) if weapon == "" else Progression.weapon_upgrade_level(weapon, id)


static func name_of(id: String, weapon := "") -> String:
	return _def(id, weapon).get("name", id)


static func unique(id: String, weapon := "") -> bool:
	return ProgressionCatalog.max_level(_def(id, weapon)) == 1


## "única", "nivel 2 de 5" o nada si todavía no tiene niveles.
static func level(id: String, weapon := "") -> String:
	var most := ProgressionCatalog.max_level(_def(id, weapon))
	if most == 1:
		return "única"
	return "nivel %d de %d" % [_level(id, weapon), most] if most > 1 else ""


## Lo que se lee en el botón de compra y en el nodo del árbol.
static func status(id: String, weapon := "") -> String:
	match Progression.upgrade_state(id) if weapon == "" else Progression.weapon_upgrade_state(weapon, id):
		"max": return "COMPRADA" if unique(id, weapon) else "MÁXIMO"
		"not_ready": return "PRÓXIMAMENTE"
		"locked": return "BLOQUEADA"
	return "%d MANÁ" % ProgressionCatalog.price(_def(id, weapon), _level(id, weapon))


## Qué hace y lo que sube cada nivel: "+10", "+3 %", "+1,5 m/s".
static func effect(id: String) -> String:
	var def := ProgressionCatalog.upgrade(id)
	var step := ""
	if def.has("mult"):
		step = "%+d %%" % roundi(float(def["mult"]) * 100.0)
	elif def.has("add"):
		match def["stat"]:
			"ability_saving", "ability_haste": step = "-%d %%" % roundi(float(def["add"]) * 100.0)
			"ability_overload": step = "+%d %%" % roundi(float(def["add"]) * 100.0)
			"damage_reduction": step = "-%d %%" % roundi(float(def["add"]) * 100.0)
			"slide_speed", "wallrun_speed": step = "+%s m/s" % str(def["add"]).replace(".", ",")
			"armor": step = "-%d por golpe" % roundi(def["add"])
			_: step = "+%d" % roundi(def["add"])
	return def.get("text", "") + ("  " + step if step != "" else "")


## Cómo cambia el robot al comprar el siguiente nivel: "Vida máxima: 100 → 115". Al máximo, solo cómo está.
static func change(id: String) -> String:
	var def := ProgressionCatalog.upgrade(id)
	if def.has("unlocks"):
		return "Desbloquea: %s" % AbilityText.name_of(def["unlocks"])
	if not def.has("stat"):
		return ""
	var stat: String = def["stat"]
	var levels := Progression.upgrade_levels()
	var out := []
	for i in 1 if Progression.upgrade_state(id) == "max" else 2:
		if def.has("ability"):
			out.append(AbilityText.field(stat, Progression.ability_value(def["ability"], stat, levels), def["ability"]))
		else:
			out.append(stat_value(stat, Progression.stat(stat, UpgradeConfig.STAT_INFO[stat]["base"], levels)))
		levels[id] = int(levels.get(id, 0)) + 1
	return (AbilityText.FIELDS[stat] if def.has("ability") else UpgradeConfig.STAT_INFO[stat]["name"]) + ": " + " → ".join(out)


## Nivel actual y siguiente de una mejora de arma: "nivel 2 → 3 (de 5)", "nivel 5, máximo".
static func next_level(id: String, weapon: String) -> String:
	var now := _level(id, weapon)
	var most := ProgressionCatalog.max_level(_def(id, weapon))
	return "nivel %d, máximo" % now if now >= most else "nivel %d → %d (de %d)" % [now, now + 1, most]


## Cómo cambia un arma al comprar el siguiente nivel: "Daño: 220 → 233". Al máximo, solo cómo está.
static func compare(w: Weapon, id: String) -> String:
	var stat: String = ProgressionCatalog.weapon_upgrade(w.id, id)["stat"]
	var levels := Progression.weapon_levels(w.id).duplicate()
	var out: String = WeaponUpgradeConfig.STATS[stat]["name"] + ": " + weapon_value(stat, w.value_with(stat, levels))
	if Progression.weapon_upgrade_state(w.id, id) == "max":
		return out
	levels[id] = int(levels.get(id, 0)) + 1
	return out + " → " + weapon_value(stat, w.value_with(stat, levels))


## Valor de una variable de un arma: "233,2", "2,79 s", "60 %", "45 / 45 / 61 / 101".
static func weapon_value(stat: String, value: Variant) -> String:
	if value is Array:
		return " / ".join((value as Array).map(func(v: float) -> String: return str(roundi(v))))
	var info: Dictionary = WeaponUpgradeConfig.STATS[stat]
	if info.get("percent", false):
		return "%d %%" % roundi(float(value) * 100.0)
	return str(snappedf(value, info.get("step", 0.1))).trim_suffix(".0").replace(".", ",") + info.get("unit", "")


## Una frase por cada requisito que falta. Vacío si no falta ninguno.
static func missing(id: String, weapon := "") -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in Progression.missing_requirements(id) if weapon == "" else Progression.missing_weapon_requirements(weapon, id):
		if r.has("upgrades"):
			for other: String in r["upgrades"]:
				if _level(other, weapon) < int(r["upgrades"][other]):
					out.append("Necesitas %s." % _need(other, r["upgrades"][other], weapon))
		elif r.has("any"):
			var options: Array[String] = []
			for option: Dictionary in r["any"]:
				var parts: Array[String] = []
				for other: String in option:
					parts.append(_need(other, option[other], weapon))
				options.append(" y ".join(parts))
			out.append("Necesitas %s." % " o ".join(options))
		elif r.has("weapon_level"):
			out.append("Necesitas el arma al nivel %d." % r["weapon_level"])
		elif r.has("boss"):
			out.append("Necesitas derrotar %s." % UpgradeConfig.BOSSES.get(r["boss"], "a un jefe de la campaña"))
		elif r.has("secret"):
			out.append("Necesitas descubrir %s." % RewardConfig.secret(r["secret"]).get("name", "un secreto de la campaña"))
	return out


static func _need(id: String, to: int, weapon: String) -> String:
	return "comprar %s" % name_of(id, weapon) if unique(id, weapon) else "mejorar %s al nivel %d" % [name_of(id, weapon), to]


## Valor de una estadística para el jugador: "145", "+8 %", "+1,5 m/s".
static func stat_value(stat: String, value: float) -> String:
	var info: Dictionary = UpgradeConfig.STAT_INFO[stat]
	if info.get("percent", false):
		var p := roundi((value - float(info["base"])) * 100.0)
		return "+%d %%" % p if p > 0 else "0 %"
	if info.has("unit"):
		return ("+%s" % str(snappedf(value, 0.1)).replace(".", ",") if value > 0.0 else "0") + info["unit"]
	return str(roundi(value))
