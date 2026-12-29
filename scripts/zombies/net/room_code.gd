class_name RoomCode
## Códigos de sala. Sin letras que se confundan (I, O, 0 y 1 no existen).
##   Misma wifi: 7 letras que llevan dentro la dirección del anfitrión y una comprobación. No pasan por ningún servidor.
##   Internet:   5 letras al azar; el servidor de salas sabe quién hay detrás.

const ABC := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const LAN := 7
const NET := 5


static func is_private(ip: String) -> bool:
	return _pack(ip) >= 0


## 26 bits: qué clase de red privada es y lo que cambia dentro de ella. -1 si no es privada.
static func _pack(ip: String) -> int:
	var p := ip.split(".")
	if p.size() != 4 or not ip.is_valid_ip_address():
		return -1
	var a := int(p[0])
	var b := int(p[1])
	var low := int(p[2]) << 8 | int(p[3])
	if a == 192 and b == 168:
		return low
	if a == 172 and b >= 16 and b < 32:
		return 1 << 24 | (b - 16) << 16 | low
	if a == 10:
		return 2 << 24 | b << 16 | low
	if ip == "127.0.0.1":
		return 3 << 24
	return -1


static func _unpack(v: int) -> String:
	var low := "%d.%d" % [v >> 8 & 255, v & 255]
	match v >> 24:
		0: return "192.168." + low
		1: return "172.%d.%s" % [16 + (v >> 16 & 15), low]
		2: return "10.%d.%s" % [v >> 16 & 255, low]
	return "127.0.0.1"


static func _check(v: int) -> int:
	var h := v
	for i in 3:
		h = (h ^ h >> 15) * 0x2c1b3c6d & 0xffffffff
	return h >> 13 & 63


static func for_address(ip: String, port: int) -> String:
	var where := _pack(ip)
	if where < 0:
		return ""
	var v := where << 3 | (port - LanLink.PORT)
	v = v << 6 | _check(v)
	var out := ""
	for i in LAN:
		out = ABC[v & 31] + out
		v >>= 5
	return out


## [dirección, puerto], o [] si el código está mal escrito.
static func address(code: String) -> Array:
	code = clean(code)
	if code.length() != LAN:
		return []
	var v := 0
	for c in code:
		v = v << 5 | ABC.find(c)
	var body := v >> 6
	if _check(body) != v & 63 or body >> 29 != 0:
		return []
	return [_unpack(body >> 3), LanLink.PORT + (body & 7)]


static func random() -> String:
	var out := ""
	for b in Crypto.new().generate_random_bytes(NET):
		out += ABC[b & 31]
	return out


## Lo que ha escrito alguien, sin espacios ni guiones, y con lo que se confunde corregido.
static func clean(text: String) -> String:
	var out := ""
	for c in text.to_upper():
		if c in ABC:
			out += c
	return out


static func pretty(code: String) -> String:
	return code.insert(3, "-") if code.length() == LAN else code


static func kind(code: String) -> String:
	match clean(code).length():
		LAN: return "lan" if not address(code).is_empty() else ""
		NET: return "net"
	return ""
