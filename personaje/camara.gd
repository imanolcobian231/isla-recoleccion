class_name CamaraSeguidora
extends Camera3D
## CÁMARA en tercera persona: sigue al personaje desde atrás y arriba, suavizada con dt.
##
## Es una cámara en PERSPECTIVA (Camera3D con fov): lo lejano se ve más chico porque cada punto
## se divide entre su distancia a la cámara al proyectarlo a la pantalla.

@export var objetivo: Node3D            ## a quién sigue (el Personaje)
@export var distancia := 6.5            ## metros atrás del personaje
@export var altura := 3.2               ## metros arriba del personaje
@export var mira_a_altura := 1.2        ## a qué altura del personaje apunta (su pecho, no sus pies)
## 1/s: qué tan rápido alcanza su lugar. El doble = la mitad del retraso, a cualquier FPS.
@export var suavidad := 6.0
@export var giro_teclas := 2.2          ## rad/s al girar con Q / E
@export var giro_mouse := 0.006         ## rad por pixel al arrastrar con el mouse

var _angulo := 0.0  ## en radianes, alrededor del personaje (eje Y)


func _ready() -> void:
	# Empieza ya en su lugar (si no, se vería volar desde el origen al arrancar)
	if objetivo:
		global_position = _posicion_deseada()
		look_at(objetivo.global_position + Vector3.UP * mira_a_altura, Vector3.UP)


func _unhandled_input(evento: InputEvent) -> void:
	# Arrastrar con el mouse (botón izquierdo o derecho) gira la cámara alrededor del personaje
	if evento is InputEventMouseMotion and evento.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_angulo -= evento.relative.x * giro_mouse


func _physics_process(dt: float) -> void:
	if objetivo == null:
		return
	# Girar con Q / E: radianes por SEGUNDO × dt = radianes en este cuadro
	_angulo += (Input.get_action_strength("camara_izquierda") - Input.get_action_strength("camara_derecha")) * giro_teclas * dt

	# SUAVIZADO EXPONENCIAL. Cada cuadro recorre la fracción t = 1 − e^(−suavidad·dt) de lo que le
	# falta. Por qué así y no «t = 0.1»: con t fijo, a 144 FPS se acercaría 144 veces por segundo y
	# a 30 FPS solo 30 (más rápida con más FPS). Con la exponencial, dos cuadros de dt/2 juntos
	# avanzan lo mismo que uno de dt: e^(−k·dt/2)·e^(−k·dt/2) = e^(−k·dt). No depende de los FPS.
	var t := 1.0 - exp(-suavidad * dt)
	global_position = global_position.lerp(_posicion_deseada(), t)

	# look_at arma la matriz de rotación de la cámara: su −Z apunta al personaje y su Y queda
	# lo más cerca posible de «arriba» (Vector3.UP).
	look_at(objetivo.global_position + Vector3.UP * mira_a_altura, Vector3.UP)


## Dónde debería estar: el personaje + un desplazamiento (atrás y arriba) girado _angulo en Y.
func _posicion_deseada() -> Vector3:
	# Basis(eje, ángulo) es la MATRIZ DE ROTACIÓN alrededor de Y:
	#   [ cos θ   0   sin θ ]
	#   [   0     1     0   ]   × (0, altura, distancia)
	#   [ −sin θ  0   cos θ ]
	var desplazamiento := Basis(Vector3.UP, _angulo) * Vector3(0.0, altura, distancia)
	return objetivo.global_position + desplazamiento
