class_name CoopProfile
## Lo que un jugador enseña a los demás: su nombre, sus armas con sus piezas y su skin. Nada personal: ni cuenta, ni
## partida, ni progreso.


static func mine() -> Dictionary:
	var out := {"name": ZombieSave.player_name(), "weapons": [], "parts": {}, "wskins": {}, "skin": Progression.cosmetic_on("personaje"), "health_max": Progression.stat("health_max", Player.HEALTH_MAX)}
	for w in WeaponRegistry.create_equipped():
		out["weapons"].append(w.id)
		if w is Rifle:
			out["parts"][w.id] = Settings.loadout(w.id)
			out["wskins"][w.id] = Progression.cosmetic_on(w.id)
	return out
