extends CanvasLayer
## PANEL DE DEPURACIÓN (para la defensa del Personaje):
##   F3 cambia los cuadros por segundo de la física: 30 → 60 → 144.
##   F1 muestra u oculta el panel.
## Mide en vivo la rapidez y la altura de cada salto: con cualquier F3 el salto mide lo mismo,
## porque todo se multiplica por dt. Así se DEMUESTRA, no solo se dice.

@export var personaje: Personaje

const CUADROS := [30, 60, 144]
var _i := 1                 # empieza en 60
var _en_el_aire := false
var _y_despegue := 0.0
var _y_maxima := 0.0
var _ultimo_salto := 0.0

@onready var _texto: Label = $Texto


func _ready() -> void:
	Engine.physics_ticks_per_second = CUADROS[_i]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("depuracion_fps"):
		_i = (_i + 1) % CUADROS.size()
		Engine.physics_ticks_per_second = CUADROS[_i]
		# Para que a 144 la física alcance a dar todos sus pasos aunque la pantalla vaya más lento
		Engine.max_physics_steps_per_frame = maxi(8, CUADROS[_i] / 20)
	elif evento.is_action_pressed("depuracion_panel"):
		visible = not visible


func _physics_process(_dt: float) -> void:
	if personaje == null:
		return
	var y := personaje.global_position.y
	if not personaje.is_on_floor():
		if not _en_el_aire:  # acaba de despegar
			_en_el_aire = true
			_y_despegue = y
			_y_maxima = y
		_y_maxima = maxf(_y_maxima, y)
	elif _en_el_aire:  # acaba de caer
		_en_el_aire = false
		_ultimo_salto = _y_maxima - _y_despegue


func _process(_dt: float) -> void:
	if personaje == null:
		return
	var v := personaje.velocity
	_texto.text = "Física: %d cuadros/s   (F3 cambia)\nPantalla: %d FPS\nRapidez: %.2f m/s\nÚltimo salto: %.2f m (altura_salto = %.2f)\nAnimación: %s\n\nWASD / flechas: caminar · Shift: correr · Espacio: saltar\nQ / E o arrastrar el mouse: girar la cámara · F1: ocultar" % [
		CUADROS[_i], Engine.get_frames_per_second(), Vector2(v.x, v.z).length(),
		_ultimo_salto, personaje.altura_salto, personaje.animacion.current_animation]
