class_name Personaje
extends CharacterBody3D
## PERSONAJE: cómo se mueve, cómo salta y qué animación toca.
##
## Regla de oro: todo lo que cambia con el tiempo se multiplica por dt (delta, los segundos que
## pasaron desde el cuadro anterior). Así el personaje recorre los mismos metros por segundo a 30
## que a 144 cuadros por segundo.

# --- Lo que se puede cambiar en el Inspector (y en el «Hechizo Mutador») ---
@export var velocidad_caminar := 4.0   ## m/s caminando
@export var velocidad_correr := 7.5    ## m/s con Shift
@export var aceleracion := 30.0        ## m/s²: qué tan rápido llega a su velocidad (y frena)
@export var gravedad := 24.0           ## m/s² hacia abajo
@export var altura_salto := 1.6        ## metros que sube un salto. La velocidad inicial sale de aquí
@export var giro := 12.0               ## 1/s: qué tan rápido voltea hacia donde camina
@export var umbral_correr := 5.5       ## arriba de esta rapidez (m/s) se ve la animación de correr

## La cámara que sigue al personaje: «adelante» es hacia donde mira ella, no el eje Z del mundo.
@export var camara: Node3D

@onready var modelo: Node3D = $Modelo
@onready var animacion: AnimationPlayer = $AnimationPlayer
@onready var _inicio := global_position  ## si cae al mar, vuelve aquí


func _physics_process(dt: float) -> void:
	var direccion := _direccion_de_las_teclas()

	# --- 1. Caminar o correr (plano horizontal X-Z) ---
	var rapidez := velocidad_correr if Input.is_action_pressed("correr") else velocidad_caminar
	var objetivo := direccion * rapidez
	# La velocidad horizontal se acerca al objetivo, cambiando como mucho aceleracion·dt en este
	# cuadro: a más cuadros por segundo, pasos más chicos, pero los mismos m/s² por segundo.
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(objetivo, aceleracion * dt)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# --- 2. Saltar y caer (eje Y) ---
	if is_on_floor() and Input.is_action_just_pressed("saltar"):
		# Tiro vertical: v² = v0² − 2·g·h. En lo más alto v = 0, así que v0 = √(2·g·h).
		# Por eso el salto se define por su ALTURA y no por un número mágico de velocidad.
		velocity.y = sqrt(2.0 * gravedad * altura_salto)

	# Gravedad en dos mitades (antes y después de mover): la posición avanza con la velocidad
	# PROMEDIO del cuadro. Con aceleración constante eso da la parábola exacta, así que el salto
	# llega a la misma altura con cualquier dt (con una sola resta tras mover, a 30 cuadros/s
	# subiría unos centímetros más que a 144).
	if not is_on_floor() or velocity.y > 0.0:
		velocity.y -= gravedad * dt * 0.5
	move_and_slide()
	if not is_on_floor():
		velocity.y -= gravedad * dt * 0.5

	# Se cayó de la isla: de regreso al inicio (sin interpolar el salto de lugar en pantalla)
	if global_position.y < -12.0:
		global_position = _inicio
		velocity = Vector3.ZERO
		reset_physics_interpolation()

	# --- 3. Voltear hacia donde camina ---
	if direccion.length() > 0.01:
		# El modelo mira hacia −Z. atan2 da el ángulo en Y para que −Z apunte a «direccion».
		var angulo := atan2(-direccion.x, -direccion.z)
		# Suavizado exponencial: el mismo giro a cualquier cuadro por segundo (ver camara.gd)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, angulo, 1.0 - exp(-giro * dt))

	_elegir_animacion()


## Dirección en el mundo (largo 0 a 1) según las teclas y hacia dónde mira la cámara.
func _direccion_de_las_teclas() -> Vector3:
	# Cada eje vale entre −1 y 1. Con flechas: (1, 0), (0, −1)… En diagonal: (1, −1).
	var entrada := Vector2(
		Input.get_action_strength("derecha") - Input.get_action_strength("izquierda"),
		Input.get_action_strength("atras") - Input.get_action_strength("adelante"))
	# NORMALIZAR: en diagonal (1, −1) mide √2 ≈ 1.41 y el personaje iría 41 % más rápido.
	# Si mide más de 1, se divide entre su largo: misma dirección, largo 1.
	if entrada.length() > 1.0:
		entrada = entrada.normalized()

	if camara == null:
		return Vector3(entrada.x, 0.0, entrada.y)
	# Base de la cámara: sus ejes en el mundo. −Z = hacia donde mira; X = su derecha. Se
	# PROYECTAN al piso (y = 0) y se normalizan, para que mirar hacia abajo no frene al personaje.
	var adelante := -camara.global_basis.z
	adelante.y = 0.0
	adelante = adelante.normalized()
	var derecha := camara.global_basis.x
	derecha.y = 0.0
	derecha = derecha.normalized()
	# Combinación lineal de los dos ejes (entrada.y es −1 hacia adelante)
	return derecha * entrada.x - adelante * entrada.y


## Qué animación toca: en el aire salta; en el piso, según la rapidez horizontal.
func _elegir_animacion() -> void:
	var rapidez := Vector2(velocity.x, velocity.z).length()
	var nombre := "quieto"
	if not is_on_floor():
		nombre = "saltar"
	elif rapidez > umbral_correr:
		nombre = "correr"
	elif rapidez > 0.3:
		nombre = "caminar"
	if animacion.current_animation != nombre:
		animacion.play(nombre, 0.15)  # 0.15 s mezclando la anterior con la nueva
	# Los pasos van al ritmo de la velocidad: a media velocidad, la animación va a la mitad
	if nombre == "caminar":
		animacion.speed_scale = clampf(rapidez / velocidad_caminar, 0.5, 1.5)
	elif nombre == "correr":
		animacion.speed_scale = clampf(rapidez / velocidad_correr, 0.6, 1.4)
	else:
		animacion.speed_scale = 1.0
