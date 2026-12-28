class_name RifleStatText
## Cómo se enseña cada valor de RifleConfig en el menú de personalización: nombre, unidades y barra.
## Aquí no hay ningún número de equilibrio: solo textos y la escala de las barras.
##
##   name, fmt   nombre y formato con unidades;  scale  por lo que se multiplica al escribirlo
##   bar         valores que dejan la barra vacía y llena. Si el primero es mayor, menos es mejor.
##               Una barra más larga siempre es mejor
##   sight       solo cuenta con una mira puesta: sin ella el arma no sube al ojo

const DEFS := {
	"damage": {"name": "Daño por bala", "fmt": "%.1f", "bar": [0.0, 40.0]},
	"fire_rate": {"name": "Cadencia", "fmt": "%.1f/s", "bar": [0.0, 20.0]},
	"spread": {"name": "Dispersión, primer disparo", "fmt": "%.2f°", "bar": [0.8, 0.0]},
	"spread_max": {"name": "Dispersión máxima", "fmt": "%.2f°", "bar": [4.0, 0.0]},
	"spread_shot": {"name": "Se abre por disparo", "fmt": "%.3f°", "bar": [0.35, 0.0]},
	"spread_recover": {"name": "Recupera la precisión", "fmt": "%.1f°/s", "bar": [0.0, 12.0]},
	"hip_spread": {"name": "Dispersión sin apuntar", "fmt": "+%.2f°", "bar": [1.5, 0.0], "sight": true},
	"recoil_up": {"name": "Retroceso, subida", "fmt": "%.2f°", "bar": [1.2, 0.0]},
	"recoil_side": {"name": "Retroceso, a los lados", "fmt": "%.2f°", "bar": [0.6, 0.0]},
	"recoil_return": {"name": "La mira vuelve a su sitio", "fmt": "%.1f°/s", "bar": [0.0, 25.0]},
	"falloff_from": {"name": "Daño completo hasta", "fmt": "%.1f m", "bar": [0.0, 80.0]},
	"falloff_to": {"name": "Daño mínimo desde", "fmt": "%.1f m", "bar": [0.0, 160.0]},
	"range": {"name": "Alcance máximo", "fmt": "%.0f m", "bar": [0.0, 220.0]},
	"pellets": {"name": "Perdigones", "fmt": "%.0f", "bar": [0.0, 12.0]},
	"shell_time": {"name": "Recarga por cartucho", "fmt": "%.2f s", "bar": [1.0, 0.0]},
	"mag_size": {"name": "Balas por cargador", "fmt": "%.0f", "bar": [0.0, 60.0]},
	"reload": {"name": "Recarga", "fmt": "%.2f s", "bar": [3.5, 0.0]},
	"reload_empty": {"name": "Recarga en vacío", "fmt": "%.2f s", "bar": [3.5, 0.0]},
	"move": {"name": "Velocidad al andar", "fmt": "%.0f %%", "scale": 100.0, "bar": [0.7, 1.15]},
	"aim_move": {"name": "Velocidad apuntando", "fmt": "%.0f %%", "scale": 100.0, "bar": [0.5, 1.15], "sight": true},
	"aim_time": {"name": "Tarda en subir al ojo", "fmt": "%.2f s", "bar": [0.45, 0.0], "sight": true},
	"zoom": {"name": "Aumento", "fmt": "%.2f×", "bar": [0.0, 3.0], "sight": true},
	"flash": {"name": "Fogonazo", "fmt": "%.2f m", "bar": [0.7, 0.0]},
	"volume": {"name": "Ruido del disparo", "fmt": "%+.1f dB", "bar": [6.0, -10.0]},
	"kick": {"name": "Sacudida de la cámara", "fmt": "%.3f", "bar": [0.06, 0.0]},
	"push": {"name": "Golpe hacia atrás", "fmt": "%.3f m", "bar": [0.04, 0.0]},
}

## Resumen del arma: lo que siempre está a la vista. Lo de la mira se añade al montar una.
const SUMMARY := ["damage", "pellets", "fire_rate", "spread", "spread_max", "recoil_up", "recoil_side", "falloff_from", "mag_size", "reload", "shell_time", "move"]
## Escopetas y pistolas: otra escala de barra en lo que no se parece a un fusil.
const SHOTGUN_BARS := {"spread": [9.0, 0.0], "spread_max": [9.0, 0.0], "spread_shot": [1.0, 0.0], "recoil_up": [8.0, 0.0], "recoil_side": [2.0, 0.0], "damage": [0.0, 16.0],
	"kick": [0.3, 0.0], "push": [0.13, 0.0], "falloff_from": [0.0, 20.0], "falloff_to": [0.0, 60.0], "range": [0.0, 60.0], "mag_size": [0.0, 14.0], "flash": [1.2, 0.0]}
const PISTOL_BARS := {"damage": [0.0, 80.0], "recoil_up": [4.0, 0.0], "recoil_side": [1.0, 0.0], "mag_size": [0.0, 30.0], "kick": [0.15, 0.0], "push": [0.06, 0.0]}
const SIGHT_SUMMARY := ["zoom", "aim_time"]


## Nombre del valor en esa arma: las escopetas hablan de perdigones y cartuchos.
static func title(key: String, rifle := "") -> String:
	if rifle != "" and RifleConfig.uses(rifle, "pellets"):
		if key == "damage":
			return "Daño por perdigón"
		if key == "mag_size":
			return "Cartuchos"
	return DEFS[key]["name"]


## Valores que cambia un accesorio, en el orden de DEFS. Con un arma, solo los que esa arma tiene.
static func changed_by(accessory: String, rifle := "") -> Array:
	var a: Dictionary = AccessoryConfig.LIST[accessory]
	return DEFS.keys().filter(func(k: String) -> bool:
		return (a.get("add", {}).has(k) or a.get("mult", {}).has(k)) and (rifle == "" or RifleConfig.uses(rifle, k)))


## Extremos de la barra de un valor en un arma.
static func bar_range(key: String, rifle := "") -> Array:
	if rifle != "":
		if RifleConfig.RIFLES[rifle].has("pellets"):
			return SHOTGUN_BARS.get(key, DEFS[key]["bar"])
		if RifleConfig.RIFLES[rifle]["slot"] == "secundaria":
			return PISTOL_BARS.get(key, DEFS[key]["bar"])
	return DEFS[key]["bar"]


static func text(key: String, v: float) -> String:
	var def: Dictionary = DEFS[key]
	return ((def["fmt"] as String) % (v * float(def.get("scale", 1.0)))).replace(".", ",")


static func bar(key: String, v: float, rifle := "") -> float:
	var b := bar_range(key, rifle)
	return clampf(inverse_lerp(b[0], b[1], v), 0.02, 1.0)


## 1 si mejora, -1 si empeora y 0 si queda igual.
static func verdict(key: String, before: float, after: float) -> int:
	if is_equal_approx(before, after):
		return 0
	var b: Array = DEFS[key]["bar"]
	return 1 if (after > before) == (b[1] > b[0]) else -1


## "0,80° > 0,60°", o un solo número si no cambia.
static func change(key: String, before: float, after: float) -> String:
	return text(key, after) if verdict(key, before, after) == 0 else text(key, before) + "  ›  " + text(key, after)
