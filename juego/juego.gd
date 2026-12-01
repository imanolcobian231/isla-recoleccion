class_name Juego
extends Node
## JUEGO: las reglas. Qué se recoge, qué estorba, cómo se gana y cómo se pierde.
##
## Estados (una máquina de estados: en cada momento el juego está en UNO solo):
##
##   INICIO ──Enter──► JUGANDO ──P──► PAUSA ──Enter o P──► JUGANDO
##                        │
##                        ├── recogiste todos los cristales ──► GANASTE ──Enter──► (de nuevo)
##                        └── se acabó el tiempo o las vidas ──► PERDISTE ──Enter──► (de nuevo)
##
## Fuera de JUGANDO el árbol de la escena se pausa (get_tree().paused): el personaje, los erizos y
## los cristales se congelan. Este nodo y el HUD siguen funcionando (PROCESS_MODE_ALWAYS) para
## leer el teclado y dibujar las pantallas.

enum Estado { INICIO, JUGANDO, PAUSA, GANASTE, PERDISTE }

@export var personaje: Personaje
@export var camara: CamaraSeguidora
@export var tiempo_limite := 150.0       ## segundos para recoger todo
@export var vidas_iniciales := 3
@export var invulnerable_tras_golpe := 1.5  ## segundos en que otro erizo no te quita vida
@export var empujon := 9.0               ## m/s que te avienta un erizo
@export var nivel_agua := 0.0            ## si los pies quedan bajo el agua, vuelves a la playa

var estado := Estado.INICIO
var recogidos := 0
var total := 0
var puntos := 0
var puntos_cristales := 0
var bono_tiempo := 0
var tiempo := 0.0       ## segundos que quedan
var vidas := 0
var motivo := ""        ## por qué perdiste

## Al reiniciar desde GANASTE o PERDISTE ya no se muestra la pantalla de INICIO. Es «static»
## para que sobreviva a reload_current_scene().
static var _directo_a_jugar := false

var _invulnerable := 0.0
var _inicio := Vector3.ZERO

@onready var hud: Hud = $HUD/Pantalla


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tiempo = tiempo_limite
	vidas = vidas_iniciales
	_inicio = personaje.global_position
	for cristal in get_tree().get_nodes_in_group("cristal"):
		total += 1
		cristal.recogido.connect(_al_recoger)
	hud.juego = self
	_cambiar(Estado.JUGANDO if _directo_a_jugar else Estado.INICIO)
	_directo_a_jugar = false


func _cambiar(nuevo: Estado) -> void:
	estado = nuevo
	get_tree().paused = estado != Estado.JUGANDO
	if estado != Estado.JUGANDO:
		personaje.modelo.visible = true


## El teclado del juego (también funciona en pausa)
func _process(_dt: float) -> void:
	if Input.is_action_just_pressed("aceptar"):
		match estado:
			Estado.INICIO, Estado.PAUSA:
				_cambiar(Estado.JUGANDO)
			Estado.GANASTE, Estado.PERDISTE:
				reiniciar()
	elif Input.is_action_just_pressed("pausa"):
		if estado == Estado.JUGANDO:
			_cambiar(Estado.PAUSA)
		elif estado == Estado.PAUSA:
			_cambiar(Estado.JUGANDO)
	if Input.is_action_just_pressed("ver_curvas"):
		for ayuda in get_tree().get_nodes_in_group("ayuda_curvas"):
			ayuda.visible = not ayuda.visible


func _physics_process(dt: float) -> void:
	if estado != Estado.JUGANDO:
		return
	# El tiempo baja con dt: segundos reales, sin importar los cuadros por segundo
	tiempo = maxf(tiempo - dt, 0.0)
	if tiempo <= 0.0:
		_perder("Se acabó el tiempo.")
		return

	# Colisión con los erizos. Después de un golpe hay unos segundos de invulnerabilidad en los
	# que el personaje parpadea (se muestra 0.1 s y se oculta 0.1 s).
	if _invulnerable > 0.0:
		_invulnerable = maxf(_invulnerable - dt, 0.0)
		personaje.modelo.visible = _invulnerable == 0.0 or fmod(_invulnerable, 0.2) > 0.1
	else:
		for erizo in get_tree().get_nodes_in_group("erizo"):
			if erizo.overlaps_body(personaje):
				_golpe(erizo)
				break

	if personaje.global_position.y < nivel_agua - 0.7:
		_al_agua()


func _al_recoger(cristal: Coleccionable) -> void:
	recogidos += 1
	puntos_cristales += cristal.puntos
	puntos = puntos_cristales
	hud.pulso()
	if recogidos >= total:
		_ganar()


func _golpe(erizo: Node3D) -> void:
	vidas -= 1
	_invulnerable = invulnerable_tras_golpe
	# El empujón: del erizo hacia el personaje (en el piso) y un poco hacia arriba
	var lejos := personaje.global_position - erizo.global_position
	lejos.y = 0.0
	lejos = lejos.normalized() if lejos.length() > 0.01 else Vector3.BACK
	personaje.velocity = lejos * empujon + Vector3.UP * 6.0
	if vidas <= 0:
		_perder("Los erizos te quitaron todas las vidas.")
	else:
		hud.avisar("¡Auch! Un erizo: te quedan %d %s" % [vidas, "vida" if vidas == 1 else "vidas"])


func _al_agua() -> void:
	personaje.global_position = _inicio
	personaje.velocity = Vector3.ZERO
	personaje.reset_physics_interpolation()
	if camara:
		camara.global_position = camara._posicion_deseada()
		camara.reset_physics_interpolation()
	hud.avisar("¡Al agua! Vuelves a la playa")


func _ganar() -> void:
	bono_tiempo = int(tiempo)
	puntos = puntos_cristales + bono_tiempo
	_cambiar(Estado.GANASTE)


func _perder(por_que: String) -> void:
	motivo = por_que
	_cambiar(Estado.PERDISTE)


func reiniciar() -> void:
	_directo_a_jugar = true
	get_tree().paused = false
	get_tree().reload_current_scene()
