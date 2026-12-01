extends SceneTree
## Prueba automática del Personaje (sin ventana):
##   godot --headless --path . --script res://pruebas/prueba_personaje.gd
## Comprueba con números lo que se defiende: movimiento normalizado, salto que no depende de los
## cuadros por segundo, cámara suavizada con dt, animaciones y movimiento relativo a la cámara.

var _fallas := 0
var _total := 0
var p: Personaje
var cam: CamaraSeguidora


func _initialize() -> void:
	_correr()


func _ok(nombre: String, cumple: bool, detalle := "") -> void:
	_total += 1
	if not cumple:
		_fallas += 1
	print(("PASA  " if cumple else "FALLA ") + nombre + ("" if cumple else "   — " + detalle))


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


func _soltar_todo() -> void:
	for a in ["adelante", "atras", "izquierda", "derecha", "correr", "saltar"]:
		Input.action_release(a)


func _detener() -> void:
	_soltar_todo()
	for i in 600:
		await physics_frame
		if p.is_on_floor() and Vector2(p.velocity.x, p.velocity.z).length() < 0.01:
			return


func _al_inicio() -> void:
	p.global_position = Vector3(0, 0.1, 8)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()


func _rapidez() -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()


func _correr() -> void:
	var escena: Node = load("res://pruebas/escena_personaje.tscn").instantiate()
	root.add_child(escena)
	p = escena.get_node("Personaje")
	cam = escena.get_node("Camara")
	Engine.physics_ticks_per_second = 60
	await _fisica(90)
	_ok("Arranca parado sobre el piso", p.is_on_floor(), "y = %.2f" % p.global_position.y)
	_ok("Animación quieto", p.animacion.current_animation == "quieto", p.animacion.current_animation)

	# --- Movimiento normalizado ---
	Input.action_press("adelante")
	await _fisica(60)
	var recto := _rapidez()
	_ok("Animación caminar", p.animacion.current_animation == "caminar", p.animacion.current_animation)
	Input.action_press("derecha")
	await _fisica(60)
	var diagonal := _rapidez()
	_ok("En diagonal no va más rápido (%.2f vs %.2f m/s; sin normalizar serían %.2f)" % [diagonal, recto, recto * sqrt(2.0)],
		absf(diagonal - recto) < 0.05 and absf(recto - p.velocidad_caminar) < 0.05, "%.3f vs %.3f" % [diagonal, recto])
	# Correr en línea recta desde el inicio (en diagonal llegaría a una plataforma y la rozaría)
	await _detener()
	_al_inicio()
	Input.action_press("adelante")
	Input.action_press("correr")
	await _fisica(45)
	_ok("Con Shift corre (%.2f m/s) y la animación es correr" % _rapidez(),
		absf(_rapidez() - p.velocidad_correr) < 0.05 and p.animacion.current_animation == "correr", p.animacion.current_animation)
	await _detener()

	# --- «Adelante» es hacia donde mira la cámara ---
	var adelante_cam := -cam.global_basis.z
	adelante_cam.y = 0.0
	adelante_cam = adelante_cam.normalized()
	_al_inicio()
	await _fisica(5)
	var antes := p.global_position
	Input.action_press("adelante")
	await _fisica(45)
	var recorrido := p.global_position - antes
	recorrido.y = 0.0
	_ok("Adelante = hacia donde mira la cámara (coseno %.3f)" % recorrido.normalized().dot(adelante_cam), recorrido.normalized().dot(adelante_cam) > 0.98)
	var frente_modelo := -p.modelo.global_basis.z
	frente_modelo.y = 0.0
	_ok("El modelo voltea hacia donde camina (coseno %.3f)" % frente_modelo.normalized().dot(adelante_cam), frente_modelo.normalized().dot(adelante_cam) > 0.97)
	await _detener()

	# --- Salto: misma altura a 30, 60 y 144 cuadros de física por segundo ---
	for cuadros in [30, 60, 144]:
		var h := await _saltar_y_medir(cuadros)
		_ok("Salto a %d cuadros/s: %.3f m (altura_salto = %.2f)" % [cuadros, h, p.altura_salto], absf(h - p.altura_salto) < 0.02, "%.3f" % h)
	var alto := p.altura_salto
	p.altura_salto = alto / 2.0
	var corto := await _saltar_y_medir(60)
	_ok("Hechizo: salto más corto sin tocar la gravedad (%.3f m con altura_salto = %.2f)" % [corto, p.altura_salto], absf(corto - alto / 2.0) < 0.02, "%.3f" % corto)
	p.altura_salto = alto
	Engine.physics_ticks_per_second = 60

	# --- Cámara suavizada con dt: queda la misma fracción e^(−suavidad·t) a cualquier FPS ---
	var esperado := exp(-cam.suavidad * 0.5)
	for cuadros in [30, 60, 144]:
		var resta := await _medir_camara(cuadros, 0.5)
		_ok("Cámara a %d cuadros/s: le falta %.4f (esperado %.4f)" % [cuadros, resta, esperado], absf(resta - esperado) < 0.003, "%.4f" % resta)
	var suave := cam.suavidad
	cam.suavidad = suave * 2.0
	var doble := await _medir_camara(60, 0.5)
	_ok("Hechizo: cámara al doble de velocidad (le falta %.4f = e^(−%.0f·0.5))" % [doble, cam.suavidad], absf(doble - exp(-cam.suavidad * 0.5)) < 0.003, "%.4f" % doble)
	cam.suavidad = suave
	Engine.physics_ticks_per_second = 60

	# --- Animación en el aire ---
	Input.action_press("saltar")
	await _fisica(2)
	Input.action_release("saltar")
	await _fisica(8)
	_ok("Animación saltar en el aire", p.animacion.current_animation == "saltar", p.animacion.current_animation)
	await _detener()

	print("\n%d/%d pasan" % [_total - _fallas, _total])
	quit(_fallas)


## Salta desde el piso con N cuadros de física por segundo y devuelve cuánto subió.
func _saltar_y_medir(cuadros: int) -> float:
	Engine.physics_ticks_per_second = cuadros
	await _detener()
	await _fisica(10)
	var y0 := p.global_position.y
	var maxima := y0
	Input.action_press("saltar")
	await physics_frame
	Input.action_release("saltar")
	for i in cuadros * 3:
		await physics_frame
		maxima = maxf(maxima, p.global_position.y)
		if p.is_on_floor() and i > 2:
			break
	return maxima - y0


## Aleja la cámara 10 m de su lugar y mide qué fracción le falta tras `segundos`.
func _medir_camara(cuadros: int, segundos: float) -> float:
	Engine.physics_ticks_per_second = cuadros
	await _detener()
	await _fisica(cuadros)  # que llegue a su lugar
	var deseada: Vector3 = cam._posicion_deseada()
	cam.global_position = deseada + Vector3(10, 0, 0)
	await _fisica(int(round(cuadros * segundos)))
	return cam.global_position.distance_to(cam._posicion_deseada()) / 10.0
