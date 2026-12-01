class_name Coleccionable
extends Area3D
## CRISTAL que se recoge (Juego). Gira y flota con dt; al tocarlo el jugador suma puntos.
## Es un Area3D: no estorba físicamente, solo AVISA cuando un cuerpo entra a su esfera.

signal recogido(cristal: Coleccionable)

@export var puntos := 10
@export var altura_sobre_piso := 1.0  ## metros sobre el terreno (2.3 = hay que saltar)
@export var giro := 1.8               ## rad/s
@export var flotar := 0.15            ## metros que sube y baja

var _tiempo := 0.0
var _base_y := 0.0
var _recogido := false

@onready var _malla: Node3D = $Malla


func _ready() -> void:
	add_to_group("cristal")
	# Se coloca sobre el piso de la isla, a su altura
	global_position.y = Terreno.altura(global_position.x, global_position.z) + altura_sobre_piso
	_base_y = global_position.y
	_tiempo = global_position.x  # cada cristal flota en otra fase
	body_entered.connect(_al_tocar)


func _process(dt: float) -> void:
	if _recogido:
		return
	_tiempo += dt
	_malla.rotation.y += giro * dt                                  # rad/s × s = rad
	global_position.y = _base_y + flotar * sin(_tiempo * 2.5)       # sube y baja


func _al_tocar(cuerpo: Node3D) -> void:
	if _recogido or not cuerpo.is_in_group("jugador"):
		return
	_recogido = true
	recogido.emit(self)
	# Se va: sube y se encoge en 0.3 s, y después se borra
	var t := create_tween().set_parallel()
	t.tween_property(_malla, "scale", Vector3.ZERO, 0.3)
	t.tween_property(self, "global_position:y", global_position.y + 1.2, 0.3)
	t.chain().tween_callback(queue_free)
