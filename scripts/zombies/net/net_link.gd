class_name NetLink
extends RefCounted
## Una forma de llevar mensajes entre los jugadores de una sala. Solo mueve paquetes: no sabe nada del juego.
## Hay dos, y NetSession usa cualquiera de las dos igual:
##   LanLink    directa, para móviles en la misma wifi. No necesita ningún servidor.
##   RelayLink  por internet, a través del servidor de salas de servidor/ (RelayConfig.URL).

signal opened(id: int)                              # ya estamos dentro, con este número
signal peer_joined(id: int)
signal peer_left(id: int)
signal received(from: int, data: PackedByteArray)
signal closed(reason: String)

const HOST := 1

var id := 0
var host_id := HOST                                 # a quién se escribe cuando se habla con el anfitrión


func poll() -> void:
	pass


## to = número de un jugador, o 0 = todos (solo el anfitrión).
func send(_to: int, _data: PackedByteArray, _reliable: bool) -> void:
	pass


func kick(_id: int) -> void:
	pass


func stop() -> void:
	pass


## Dirección a la que otros pueden conectarse si este jugador pasa a ser el anfitrión ("" = no hace falta).
func address_of(_id: int) -> String:
	return ""
