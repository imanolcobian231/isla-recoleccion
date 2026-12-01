extends Node3D
## FOGATA (Mundo): una LUZ PUNTUAL (OmniLight3D) con sombras que parpadea como fuego.
##
## Las tres luces de la isla:
##   · Sol (DirectionalLight3D): rayos paralelos, solo importa su DIRECCIÓN. Ilumina todo igual
##     y proyecta las sombras largas de los árboles y del personaje.
##   · Fogata (OmniLight3D): sale de un PUNTO hacia todos lados y se debilita con la distancia
##     hasta apagarse en `omni_range` metros. Sus sombras salen del centro de la fogata.
##   · Cielo (luz ambiental del WorldEnvironment): llega de todas direcciones; aclara las partes
##     en sombra para que no queden negras.
##
## El parpadeo es una suma de tres senos de distinta frecuencia (no se repite a simple vista).
## El tiempo se acumula con dt, así parpadea igual a cualquier FPS.

@export var energia := 2.6     ## energía media de la luz
@export var parpadeo := 0.3    ## cuánto sube y baja (0 = luz fija)

var _t := 0.0

@onready var _luz: OmniLight3D = $Luz
@onready var _llama: Node3D = $Llama


func _ready() -> void:
	position.y = Terreno.altura(position.x, position.z)


func _process(dt: float) -> void:
	_t += dt
	var f := 0.5 * sin(_t * 11.0) + 0.3 * sin(_t * 17.3 + 1.1) + 0.2 * sin(_t * 29.7 + 2.3)  # entre −1 y 1
	_luz.light_energy = energia * (1.0 + parpadeo * f)
	_llama.scale = Vector3(1.0, 1.0 + 0.15 * f, 1.0)
