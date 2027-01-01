class_name AmmoConfig
## Munición del modo Zombis: tipo, lo que lleva cada arma al empezar, lo máximo y lo que repone un paquete. Para equilibrar
## solo hay que tocar este archivo. Los números son PROVISIONALES (propuestos por Claude, por confirmar).
##
## Cada arma tiene su propia munición. El tipo solo dice qué paquetes le valen. La campaña no usa nada de esto: allí las
## armas siguen como siempre.
##
## Un paquete hace más o menos el mismo daño en todas (unos 1.200 puntos), así ninguna sale más barata que las demás.
## Las de cuerpo a cuerpo y la motosierra de la Matadora no gastan: siempre queda algo con lo que defenderse.

const TYPES := {
	"pistola": {"name": "de pistola", "color": Color(0.85, 0.72, 0.38)},
	"subfusil": {"name": "de subfusil", "color": Color(0.45, 0.72, 0.90)},
	"fusil": {"name": "de fusil", "color": Color(0.55, 0.80, 0.42)},
	"cartuchos": {"name": "de escopeta", "color": Color(0.88, 0.30, 0.22)},
	"pesada": {"name": "pesada", "color": Color(0.95, 0.55, 0.20)},
	"energia": {"name": "de energía", "color": Color(0.45, 0.62, 1.0)},
}

## pack   balas (o tiros) de un paquete
## start  las que lleva al empezar la partida, además del cargador lleno
## max    las que caben, además del cargador
const WEAPONS := {
	"pistola": {"type": "pistola", "pack": 16, "start": 28, "max": 56},
	"echelon": {"type": "pistola", "pack": 34, "start": 68, "max": 136},
	"staccato": {"type": "pistola", "pack": 30, "start": 60, "max": 119},
	"usc": {"type": "subfusil", "pack": 50, "start": 100, "max": 200},
	"mp7": {"type": "subfusil", "pack": 75, "start": 150, "max": 280},
	"vector": {"type": "subfusil", "pack": 92, "start": 180, "max": 340},
	"ak47": {"type": "fusil", "pack": 60, "start": 120, "max": 210},
	"m16": {"type": "fusil", "pack": 80, "start": 150, "max": 270},
	"hk416": {"type": "fusil", "pack": 50, "start": 90, "max": 180},
	"scar": {"type": "fusil", "pack": 32, "start": 60, "max": 120},
	"escopeta": {"type": "cartuchos", "pack": 12, "start": 24, "max": 48},
	"ksg": {"type": "cartuchos", "pack": 13, "start": 24, "max": 48},
	"kral": {"type": "cartuchos", "pack": 13, "start": 21, "max": 49},
	"m4": {"type": "cartuchos", "pack": 14, "start": 28, "max": 56},
	"recortada": {"type": "cartuchos", "pack": 10, "start": 18, "max": 36},
	"matadora": {"type": "cartuchos", "pack": 11, "start": 24, "max": 44},
	"minigun": {"type": "pesada", "pack": 135, "start": 300, "max": 540},
	"misiles": {"type": "pesada", "pack": 5, "start": 10, "max": 18},
	"voltaico": {"type": "energia", "pack": 5, "start": 11, "max": 20},
	"infierno": {"type": "energia", "pack": 8, "start": 15, "max": 28},
	"cola": {"type": "energia", "pack": 60, "start": 120, "max": 210},
}

const LOW := 0.3                    # avisa al bajar de esta parte de lo que llevaba al empezar


static func of(id: String) -> Dictionary:
	return WEAPONS.get(id, {})


## Pone a un arma los topes de munición del modo Zombis.
static func limit(w: Weapon) -> void:
	var c := of(w.id)
	if c.is_empty():
		return
	if w.mag_size > 0:
		w.reserve_max = int(c["max"])
	else:
		w.stock_max = int(c["max"])


static func type_of(id: String) -> String:
	return of(id).get("type", "")
