class_name Weapon
extends RefCounted
## Base de todas las armas.
##
## AÑADIR UN ARMA NUEVA:
##   1. Crea scripts/weapons/mi_arma.gd con `class_name MiArma` y `extends Weapon`.
##   2. Rellena los datos en _init() (nombre, color, silueta, cadencia...).
##   3. Programa fire(ctrl) con lo que hace el disparo. Usa los ayudantes del
##      WeaponController: ctrl.hitscan(), ctrl.damage_hit(), ctrl.aim_dir()...
##   4. Añade una línea en scripts/weapons/registry.gd.
##   5. Opcional: build_view_model() para su aspecto en primera persona (si no, un modelo genérico).
##   6. Opcional: stats() para la ficha del arsenal (daño, alcance, etc.).
##   7. Opcional: munición (mag_size, reserve_max, reload_time...) o energía (uses_energy...).
##      Con mag_size = 0 el arma tiene munición infinita y nunca recarga.
##   8. Cuerpo a cuerpo: category = "cuerpo" y en fire() usa ctrl.melee_sweep().
## La rueda de armas, el HUD y los controles táctiles se adaptan solos.

var id := ""                  # identificador para guardar el equipamiento (lo pone el registro)
var display_name := "Arma"
## "fuego" o "cuerpo" (cuerpo a cuerpo).
var category := "fuego"
var description := ""
## "principal", "secundaria" o "" (las legendarias, que la sacan de su categoría: ver slot_name).
var slot := ""
var color := Color.WHITE
## Silueta para la rueda: polígono en coordenadas -1..1.
var shape: Array = []
## Automática: dispara mientras se mantiene. Semiautomática: un disparo por pulsación.
var automatic := false
var fire_rate := 4.0          # disparos por segundo
var sound := "shot_light"
var sound_volume := 0.0       # decibelios
var kick := 0.05              # sacudida visual de cámara por disparo (no mueve la mira)
## Se sujeta con las dos manos (la mano izquierda va al cañón en primera persona).
var two_handed := false
## La mano izquierda va sujeta al modelo (fusiles): left_grip es su sitio, en coordenadas del modelo, y
## el arma puede moverlo para recargar. grip_shift y grip_turn mueven la mano derecha con el arma.
var holds_left := false
var left_grip := Transform3D()
var grip_shift := Vector3.ZERO
var grip_turn := Vector3.ZERO
## Mira (accesorio de los fusiles): 0 = arma en la cadera, 1 = en el ojo. zoom es lo que acerca la cámara
## ahora mismo; aim_eye, el centro de la lente en coordenadas del modelo, y aim_basis, el giro que la pone
## recta. Sin mira, aim es siempre 0.
var aim := 0.0
var zoom := 1.0
var aim_eye := Vector3.ZERO
var aim_basis := Basis()
var aim_distance := 0.2
## Con el botón de apuntar vale cualquier arma: las que no llevan mira se centran bajo el punto de mira, sin cambiar sus números.
var sighted := false              # apunta por una mira con su propia retícula
const AIM_TIME := 0.16            # lo que tarda en subir (el mismo de los fusiles, RifleConfig)
const AIM_ZOOM := 1.15            # PROVISIONAL: lo que acerca la vista un arma sin mira
## Tamaño y centro del modelo en el expositor del menú (los fusiles son más largos).
var show_scale := 1.0
var show_offset := Vector3.ZERO
## Un arma en cada brazo (Hojas gemelas): la mano izquierda sube igual que la derecha.
var dual := false

# ------------------------------------------------------------------ munición y energía
## Cargador: 0 = sin cargador (munición infinita, nunca recarga), como las 4 primeras armas.
var mag_size := 0
var mag := 0
var ammo_per_shot := 1
var reload_time := 1.2
var reload_left := 0.0            # > 0 mientras recarga
## Reserva fuera del cargador. < 0 = infinita (solo recarga). Las armas pesadas la tienen limitada.
var reserve_max := -1
var reserve := 0
var reserve_regen := 0.0          # balas por segundo que vuelven solas a la reserva
var reserve_per_kill := 0         # balas que vuelven al eliminar un enemigo
var _regen_acc := 0.0
## Tiros que le quedan a un arma sin cargador (las legendarias de energía, la Minigun...). < 0 = sin límite, como en la
## campaña. Solo lo limita el modo Zombis (AmmoConfig).
var stock_max := -1
var stock := 0
## Energía (0..1) en lugar de balas: se gasta al usar el arma y se recupera sola al soltarla.
var uses_energy := false
var energy := 1.0
var energy_per_shot := 0.0        # por disparo (o por segundo en armas de uso continuo)
var energy_regen := 0.35          # por segundo
var energy_regen_delay := 0.5
var energy_locked := false        # se agotó: espera a recuperar el 35 %
var _since_use := 99.0
## El modelo en primera persona (para las animaciones propias del arma).
var vm: Node3D
## Botón especial en pantalla (solo aparece con las armas que lo usan: Matadora, Hojas gemelas).
var has_special := false
## Movimiento con el arma en la mano (la Minigun pesa): velocidad, carrera por paredes y deslizamiento.
var move_mult := 1.0
var allow_wallrun := true
var slide_mult := 1.0


## Segundos entre un disparo y el siguiente, en pasos enteros de física (la Burst Cola, 8 por segundo,
## tarda 8 pasos y no 7,5).
func fire_interval() -> float:
	return _steps(1.0 / fire_rate)


## La espera en pasos de física enteros, contada como la descuenta WeaponController.
static func _steps(wait: float) -> float:
	var delta := 1.0 / Engine.physics_ticks_per_second
	var n := 0
	while wait > 0.0:
		wait -= delta
		n += 1
	return n * delta


## Disparos por segundo que salen de verdad con esa espera: es lo que enseñan las fichas.
static func real_rate(rate: float) -> float:
	return 1.0 / _steps(1.0 / rate)


## La ranura en la que va: solo se lleva una de cada.
func slot_name() -> String:
	return slot if slot != "" else ("secundaria" if is_melee() else "principal")


func is_melee() -> bool:
	return category == "cuerpo"


## Llena cargador, reserva y energía (al empezar y al reaparecer).
func refill() -> void:
	mag = mag_size
	reserve = maxi(reserve_max, 0)
	stock = maxi(stock_max, 0)
	energy = 1.0
	energy_locked = false
	reload_left = 0.0


func has_ammo() -> bool:
	if uses_energy:
		return not energy_locked and energy > 0.0
	if mag_size > 0:
		return mag >= ammo_per_shot
	return true


## Gasta la munición de un disparo. Al vaciar el cargador empieza a recargar solo.
func consume() -> void:
	if stock_max >= 0 and uses_stock():
		stock = maxi(stock - 1, 0)
	if uses_energy:
		energy = maxf(energy - energy_per_shot, 0.0)
		_since_use = 0.0
		if energy <= 0.0:
			energy_locked = true
	elif mag_size > 0:
		mag -= ammo_per_shot
		if mag < ammo_per_shot:
			start_reload()


## ¿Este disparo gasta de `stock`? (la motosierra de la Matadora no).
func uses_stock() -> bool:
	return true


## Sin tiros aunque el arma esté lista. En la campaña nunca pasa.
func is_dry() -> bool:
	return stock_max >= 0 and stock <= 0 and uses_stock()


## Con munición limitada (modo Zombis, o un arma con reserva propia).
func is_limited() -> bool:
	return stock_max >= 0 or (mag_size > 0 and reserve_max >= 0)


## Todo lo que le queda, dentro y fuera del cargador.
func rounds_left() -> int:
	return stock if stock_max >= 0 else mag + reserve


func can_reload() -> bool:
	return mag_size > 0 and mag < mag_size and reload_left <= 0.0 and (reserve_max < 0 or reserve > 0)


func start_reload() -> bool:
	if not can_reload():
		return false
	reload_left = reload_time
	Sfx.play("reload", 1.0, -6.0)
	return true


## 0..1 del progreso de recarga (o -1 si no recarga).
func reload_progress() -> float:
	return 1.0 - reload_left / reload_time if reload_left > 0.0 else -1.0


func needs_reload() -> bool:
	return mag_size > 0 and mag < ammo_per_shot


func out_of_ammo() -> bool:
	if is_dry():
		return true
	return mag_size > 0 and mag < ammo_per_shot and reserve_max >= 0 and reserve <= 0


## Munición, recarga y energía. Lo llama el WeaponController cada fotograma de física.
func ammo_tick(delta: float, is_current: bool) -> void:
	if reload_left > 0.0:
		if not is_current:
			reload_left = 0.0  # cambiar de arma cancela la recarga
		else:
			reload_left -= delta
			if reload_left <= 0.0:
				reload_left = 0.0
				var want := mag_size - mag
				var got := want if reserve_max < 0 else mini(want, reserve)
				mag += got
				if reserve_max >= 0:
					reserve -= got
	if reserve_max >= 0 and reserve < reserve_max and reserve_regen > 0.0:
		_regen_acc += reserve_regen * delta
		if _regen_acc >= 1.0:
			reserve = mini(reserve + int(_regen_acc), reserve_max)
			_regen_acc -= floorf(_regen_acc)
	if uses_energy:
		_since_use += delta
		if _since_use >= energy_regen_delay:
			energy = minf(energy + energy_regen * delta, 1.0)
		if energy_locked and energy >= 0.35:
			energy_locked = false


func on_kill() -> void:
	if reserve_max >= 0 and reserve_per_kill > 0:
		reserve = mini(reserve + reserve_per_kill, reserve_max)


## Texto de munición para el HUD ("" = no mostrar nada).
func ammo_text() -> String:
	if uses_energy:
		return "%d %%" % roundi(energy * 100.0)
	if mag_size <= 0:
		return ""
	if reserve_max < 0:
		return "%d / ∞" % mag
	return "%d / %d" % [mag, reserve]


## Contador del HUD: cargador / reserva. Las que no tienen cargador enseñan los tiros que les quedan (∞ = sin límite) y
## las de cuerpo a cuerpo, nada que gastar.
func ammo_count() -> String:
	if mag_size > 0:
		return "%d / %s" % [mag, "∞" if reserve_max < 0 else str(reserve)]
	if stock_max >= 0:
		return str(stock)
	return "—" if is_melee() else "∞"


## Lo que enseña la mira: el texto del arma y, si los tiene contados, los tiros que quedan.
func ammo_label() -> String:
	if stock_max < 0:
		return ammo_text()
	var own := ammo_text()
	return "%d" % stock if own in ["", "∞"] else "%s · %d" % [own, stock]


## Construye el modelo en primera persona dentro de `root`. El origen es la empuñadura,
## el cañón apunta a -z y 1 unidad = 1 m. Usa Art.box() con materiales de Art.
func build_view_model(root: Node3D) -> void:
	var body := Art.plate(Color(0.16, 0.17, 0.2), 0.5, 0.45)
	Art.box(root, Vector3(0.07, 0.09, 0.36), Vector3(0, 0.06, -0.16), body)
	Art.box(root, Vector3(0.05, 0.12, 0.06), Vector3(0, -0.03, 0), body)
	Art.box(root, Vector3(0.02, 0.012, 0.28), Vector3(0, 0.111, -0.16), Art.glow(color, 1.0))


## Se llama una vez al entrar en la partida: crea aquí mallas y luces para que el primer disparo no
## dé un tirón.
func prepare(_ctrl: WeaponController) -> void:
	pass


## Ejecuta UN disparo. ctrl da acceso a cámara, jugador, física y efectos.
func fire(_ctrl: WeaponController) -> void:
	pass


## Al apoyar / levantar el dedo de disparo con esta arma en la mano (bloqueos, cargas...).
func trigger_pressed(_ctrl: WeaponController) -> void:
	pass


func trigger_released(_ctrl: WeaponController) -> void:
	pass


## Sube o baja el arma según el botón de apuntar. Los fusiles con mira lo hacen a su manera (Rifle).
func aim_tick(delta: float, wants: bool, cur: bool) -> void:
	aim = move_toward(aim, 1.0 if wants and reload_left <= 0.0 else 0.0, delta / AIM_TIME) if cur else 0.0
	zoom = 1.0 if is_melee() else lerpf(1.0, AIM_ZOOM, smoothstep(0.0, 1.0, aim))


## Se llama cada fotograma de física para todas las armas (calor, proyectiles en vuelo...).
func tick(_ctrl: WeaponController, _delta: float, _trigger_held: bool, _is_current: bool) -> void:
	pass


## Botón especial pulsado (solo si has_special).
func special_pressed(_ctrl: WeaponController) -> void:
	pass


## Texto del botón especial y si se puede usar ahora (si no, se ve apagado).
func special_label() -> String:
	return ""


func special_ready() -> bool:
	return true


## Tipo de disparo que enseña el HUD junto al nombre.
func mode_text() -> String:
	return "cuerpo a cuerpo" if is_melee() else ("auto" if automatic else "semi")


## Al guardar el arma (cambio de arma): apaga motores, sueltas el gatillo, etc.
func on_unequip(_ctrl: WeaponController) -> void:
	pass


## Animación de inspección (opcional): un toque en el rectángulo del arma que ya se lleva en la mano. Falso si no tiene.
func inspect() -> bool:
	return false


## Animación propia del modelo en primera persona (opcional).
func view_model_tick(_delta: float, _firing: bool) -> void:
	pass


## false bloquea el disparo (por ejemplo, sobrecalentada, recargando o sin munición).
## Si un arma la sobrescribe, conviene que llame a super.can_fire().
func can_fire() -> bool:
	return has_ammo() and reload_left <= 0.0


## Medidor opcional para el HUD (0..1), -1 si el arma no tiene.
func hud_meter() -> float:
	return -1.0


func hud_meter_color() -> Color:
	return color


## Número para la ficha, sin decimales de más: 3, 2.8.
static func num(v: float) -> String:
	return str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


## Ficha para el arsenal: pares [nombre, valor 0..1, texto]. Por defecto solo la cadencia.
func stats() -> Array:
	return [["Cadencia", clampf(fire_rate / 15.0, 0.05, 1.0), "%s disparos/s" % str(snappedf(fire_rate, 0.1))]]
