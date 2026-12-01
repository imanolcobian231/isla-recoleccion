extends SceneTree
## Prueba automática de Mundo y Juego (sin ventana):
##   godot --headless --path . --script res://pruebas/prueba_mundo_juego.gd
## Comprueba con números lo que se defiende: curvas Bézier y B-spline, la malla del terreno, el
## árbol fractal, y las reglas del juego (cristales, erizos, tiempo, agua, pausa, ganar y perder).

var _fallas := 0
var _total := 0
var escena: Node
var juego: Juego
var p: Personaje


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


## Una tecla del juego (se lee en _process, así que se aprieta al empezar un cuadro)
func _tecla(accion: String) -> void:
	await process_frame
	Input.action_press(accion)
	await process_frame
	Input.action_release(accion)


func _cerca(a: Vector2, b: Vector2, tol := 0.001) -> bool:
	return a.distance_to(b) < tol


## Carga main.tscn de nuevo (cada prueba del juego empieza limpia)
func _nueva_partida(jugar := true) -> void:
	if escena:
		escena.free()
	paused = false
	escena = load("res://main.tscn").instantiate()
	root.add_child(escena)
	juego = escena.get_node("Juego")
	p = escena.get_node("Personaje")
	await _fisica(5)
	if jugar:
		juego._cambiar(Juego.Estado.JUGANDO)


## Aleja y congela los erizos (para probar otra cosa sin que estorben)
func _quitar_erizos() -> void:
	for e in get_nodes_in_group("erizo"):
		e.set_physics_process(false)
		e.global_position = Vector3(500, -50, 500)


func _poner_en(x: float, z: float) -> void:
	p.global_position = Vector3(x, Terreno.altura(x, z) + 0.05, z)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()


func _correr() -> void:
	Engine.physics_ticks_per_second = 60

	# ------------------------------------------------------------ CURVAS (Juego)
	var c4 := PackedVector2Array([Vector2(0, 0), Vector2(2, 6), Vector2(8, 6), Vector2(10, 0)])
	_ok("Bézier empieza en P0 y termina en P3",
		_cerca(Curvas.bezier(c4, 0.0), c4[0]) and _cerca(Curvas.bezier(c4, 1.0), c4[3]))
	var t := 0.3
	var u := 1.0 - t
	var formula := c4[0] * u * u * u + c4[1] * 3.0 * u * u * t + c4[2] * 3.0 * u * t * t + c4[3] * t * t * t
	_ok("De Casteljau da lo mismo que la fórmula cúbica (t = 0.3: %s)" % str(formula),
		_cerca(Curvas.bezier(c4, t), formula), str(Curvas.bezier(c4, t)))
	_ok("Bézier no pasa por los puntos de en medio (los «jala»)",
		Curvas.bezier(c4, 0.5).distance_to(c4[1]) > 1.0 and Curvas.bezier(c4, 0.5).distance_to(c4[2]) > 1.0)
	var iguales := PackedVector2Array([Vector2(3, 4), Vector2(3, 4), Vector2(3, 4), Vector2(3, 4), Vector2(3, 4)])
	var suma_ok := true
	for i in 20:
		suma_ok = suma_ok and _cerca(Curvas.bspline(iguales, i * 0.25), Vector2(3, 4))
	_ok("Pesos B-spline suman 6 (con puntos iguales la curva no se mueve)", suma_ok)
	var c6 := PackedVector2Array([Vector2(10, 0), Vector2(5, 8), Vector2(-5, 8), Vector2(-10, 0), Vector2(-5, -8), Vector2(5, -8)])
	_ok("B-spline en u = 1 vale (P0 + 4·P1 + P2) / 6 y no pasa por P1",
		_cerca(Curvas.bspline(c6, 1.0), (c6[0] + c6[1] * 4.0 + c6[2]) / 6.0) and Curvas.bspline(c6, 1.0).distance_to(c6[1]) > 0.5)
	var continua := true
	for k in 6:
		continua = continua and _cerca(Curvas.bspline(c6, k - 0.00001), Curvas.bspline(c6, k), 0.001)
	_ok("B-spline cerrada: sin saltos entre tramos y la vuelta cierra", continua and _cerca(Curvas.bspline(c6, 6.0), Curvas.bspline(c6, 0.0)))
	_ok("Bézier de ida y vuelta: s = 1.5 es el mismo punto que t = 0.5",
		_cerca(Curvas.punto(Curvas.Tipo.BEZIER, c4, 1.5), Curvas.bezier(c4, 0.5)))

	# ------------------------------------------------------------ TERRENO (Mundo)
	var terreno: Terreno = load("res://mundo/terreno.gd").new()
	root.add_child(terreno)
	await process_frame
	var malla: ArrayMesh = terreno.get_node("Malla").mesh
	var arreglos := malla.surface_get_arrays(0)
	var nv: int = arreglos[Mesh.ARRAY_VERTEX].size()
	var nt: int = arreglos[Mesh.ARRAY_INDEX].size() / 3
	var d := Terreno.DIVISIONES
	_ok("Malla propia: %d vértices = (%d+1)² y %d triángulos = 2·%d²" % [nv, d, nt, d],
		nv == (d + 1) * (d + 1) and nt == 2 * d * d)
	# La normal es perpendicular a la superficie: producto punto 0 con las dos direcciones del piso
	var eps := 0.01
	var n := Terreno.normal(8.0, -6.0)
	var hacia_x := Vector3(2 * eps, Terreno.altura(8.0 + eps, -6.0) - Terreno.altura(8.0 - eps, -6.0), 0)
	var hacia_z := Vector3(0, Terreno.altura(8.0, -6.0 + eps) - Terreno.altura(8.0, -6.0 - eps), 2 * eps)
	_ok("Normal en una ladera: perpendicular al piso (n·x = %.4f, n·z = %.4f), mide 1 y apunta arriba" % [n.dot(hacia_x.normalized()), n.dot(hacia_z.normalized())],
		absf(n.dot(hacia_x.normalized())) < 0.001 and absf(n.dot(hacia_z.normalized())) < 0.001 and absf(n.length() - 1.0) < 0.001 and n.y > 0.0)
	_ok("Isla arriba del agua en el centro (%.2f m) y fondo del mar en la esquina (%.2f m)" % [Terreno.altura(0, 0), Terreno.altura(48, 48)],
		Terreno.altura(0, 0) > 0.5 and Terreno.altura(48, 48) < -2.0)
	var peor := 0.0
	for x in range(-30, 31):
		for z in range(-30, 31):
			if Vector2(x, z).length() <= 30.0:
				peor = maxf(peor, rad_to_deg(acos(Terreno.normal(x, z).y)))
	_ok("Toda la isla se puede caminar: la pendiente máxima es %.1f° (el límite es 45°)" % peor, peor < 45.0)
	terreno.free()

	# ------------------------------------------------------------ FRACTAL (Mundo)
	var arbol: ArbolFractal = load("res://mundo/arbol_fractal.gd").new()
	root.add_child(arbol)
	await process_frame
	_ok("Árbol fractal nivel 4, 3 ramas: %d ramas y %d hojas (121 y 81)" % [arbol.total_ramas, arbol.total_hojas],
		arbol.total_ramas == 121 and arbol.total_hojas == 81)
	arbol.niveles = 5
	_ok("Hechizo: un nivel más multiplica las hojas por 3 (%d hojas, %d ramas)" % [arbol.total_hojas, arbol.total_ramas],
		arbol.total_hojas == 243 and arbol.total_ramas == 364)
	arbol.free()

	# ------------------------------------------------------------ JUEGO
	await _nueva_partida(false)
	_ok("Empieza en INICIO con todo en pausa", juego.estado == Juego.Estado.INICIO and paused)
	_ok("Hay al menos 10 cristales (%d)" % juego.total, juego.total >= 10)
	var erizos := get_nodes_in_group("erizo")
	var tipos := {}
	for e in erizos:
		tipos[e.tipo] = true
	_ok("Hay al menos 2 erizos (%d) con Bézier y B-spline" % erizos.size(), erizos.size() >= 2 and tipos.size() == 2)
	var en_tierra := true
	for c in get_nodes_in_group("cristal"):
		en_tierra = en_tierra and Terreno.altura(c.global_position.x, c.global_position.z) > 0.2
	_ok("Todos los cristales están sobre la isla, no en el agua", en_tierra)
	var s0: float = erizos[0].s
	await _fisica(30)
	_ok("En INICIO los erizos no se mueven", erizos[0].s == s0)

	juego._cambiar(Juego.Estado.JUGANDO)
	await _fisica(60)
	var sobre_curva := true
	for e in erizos:
		var q: Vector2 = Curvas.punto(e.tipo, e.puntos_control, e.s)
		sobre_curva = sobre_curva and _cerca(Vector2(e.global_position.x, e.global_position.z), q, 0.001) \
			and absf(e.global_position.y - (Terreno.altura(q.x, q.y) + e.radio)) < 0.001
	_ok("Cada erizo está exactamente sobre su curva y sobre el piso", sobre_curva)
	_ok("El parámetro avanza con dt: 1 s a 60 cuadros/s = velocidad (%.4f)" % (erizos[0].s - s0),
		absf((erizos[0].s - s0) - erizos[0].velocidad) < 0.0015)
	_ok("El tiempo baja 1 s por segundo (quedan %.2f de %.0f)" % [juego.tiempo, juego.tiempo_limite],
		absf(juego.tiempo - (juego.tiempo_limite - 1.0)) < 0.02)

	# Pausa
	await _tecla("pausa")
	await _fisica(2)
	var s_pausa: float = erizos[0].s
	var tiempo_pausa := juego.tiempo
	await _fisica(30)
	_ok("Con P se pausa: el erizo y el reloj se detienen", juego.estado == Juego.Estado.PAUSA and paused \
		and erizos[0].s == s_pausa and juego.tiempo == tiempo_pausa)
	await _tecla("aceptar")
	await _fisica(2)
	_ok("Con Enter sigue el juego", juego.estado == Juego.Estado.JUGANDO and not paused)

	# Cristal alto: parado no lo alcanza; saltando sí
	_quitar_erizos()
	var alto: Coleccionable = escena.get_node("Objetos/Cristales/Cristal06")
	_poner_en(alto.global_position.x, alto.global_position.z)
	await _fisica(40)
	_ok("Parado debajo del cristal alto (%.1f m) no lo alcanza" % alto.altura_sobre_piso, juego.recogidos == 0)
	Input.action_press("saltar")
	await _fisica(2)
	Input.action_release("saltar")
	await _fisica(50)
	_ok("Saltando sí lo recoge (+%d puntos)" % juego.puntos, juego.recogidos == 1 and juego.puntos == 10)

	# Agua
	_poner_en(0, 46)
	await _fisica(30)
	_ok("Si cae al agua vuelve a la playa del inicio", p.global_position.distance_to(juego._inicio) < 1.0)

	# Ganar: pasar por todos los cristales
	for c in get_nodes_in_group("cristal"):
		if is_instance_valid(c) and not c._recogido:
			_poner_en(c.global_position.x, c.global_position.z)
			p.global_position.y = c.global_position.y - 0.9
			await _fisica(3)
	await _fisica(2)
	_ok("Con los %d cristales: GANASTE y todo se pausa" % juego.total, juego.estado == Juego.Estado.GANASTE and paused)
	_ok("Puntos = 10 por cristal + segundos que sobraron (%d = %d + %d)" % [juego.puntos, juego.puntos_cristales, juego.bono_tiempo],
		juego.puntos_cristales == 10 * juego.total and juego.puntos == juego.puntos_cristales + juego.bono_tiempo and juego.bono_tiempo > 0)

	# Perder por erizos
	await _nueva_partida()
	var erizo: Erizo = get_nodes_in_group("erizo")[0]
	for e in get_nodes_in_group("erizo"):
		if e != erizo:
			e.set_physics_process(false)
			e.global_position = Vector3(500, -50, 500)
	erizo.set_physics_process(false)  # quieto, para pararse encima
	_poner_en(erizo.global_position.x, erizo.global_position.z)
	await _fisica(3)
	_ok("Un erizo quita una vida (quedan %d) y te avienta" % juego.vidas, juego.vidas == juego.vidas_iniciales - 1 and p.velocity.length() > 5.0)
	_poner_en(erizo.global_position.x, erizo.global_position.z)
	await _fisica(int(juego.invulnerable_tras_golpe * 60) - 10)
	_ok("Durante %.1f s después del golpe no quita otra vida" % juego.invulnerable_tras_golpe, juego.vidas == juego.vidas_iniciales - 1)
	for i in 4:
		_poner_en(erizo.global_position.x, erizo.global_position.z)
		await _fisica(int(juego.invulnerable_tras_golpe * 60) + 5)
	_ok("Sin vidas: PERDISTE (%s)" % juego.motivo, juego.estado == Juego.Estado.PERDISTE and juego.vidas == 0 and paused)

	# Perder por tiempo
	await _nueva_partida()
	_quitar_erizos()
	juego.tiempo = 0.5
	await _fisica(40)
	_ok("Se acaba el tiempo: PERDISTE (%s)" % juego.motivo, juego.estado == Juego.Estado.PERDISTE and juego.tiempo == 0.0)

	# Jugar otra vez: recarga la escena y empieza directo en JUGANDO
	current_scene = escena
	var viejo := juego
	juego.reiniciar()
	await _fisica(5)
	escena = current_scene
	juego = escena.get_node("Juego")
	_ok("Jugar otra vez: escena nueva, directo a JUGANDO, sin pausa y con vidas y tiempo completos",
		juego != viejo and juego.estado == Juego.Estado.JUGANDO and not paused \
		and juego.vidas == juego.vidas_iniciales and juego.tiempo > juego.tiempo_limite - 1.0)

	escena.free()
	print("")
	print("%d/%d pasan" % [_total - _fallas, _total])
	quit(1 if _fallas > 0 else 0)
