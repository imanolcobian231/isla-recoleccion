class_name Erizo
extends Area3D
## ERIZO (Juego): obstáculo que rueda por una curva Bézier o B-spline evaluada en curvas.gd.
##
## Cada cuadro de física:
##   1. avanza el parámetro de la curva: s += velocidad · dt   (igual a cualquier FPS)
##   2. pide el punto de la curva en el plano X-Z y lo pone sobre el piso de la isla
##   3. rueda SIN RESBALAR: gira (distancia recorrida / radio) radianes alrededor del eje
##      ARRIBA × dirección, que es horizontal y perpendicular a su avance.
## Es un Area3D: no empuja, solo AVISA. El Juego revisa si el jugador lo está tocando.

@export var tipo: Curvas.Tipo = Curvas.Tipo.BEZIER
## Puntos de control en el plano del piso: Vector2(x, z) en metros
@export var puntos_control := PackedVector2Array()
@export var velocidad := 0.08          ## unidades del parámetro por segundo
@export var inicio := 0.0              ## en qué parte de la curva empieza
@export var radio := 0.6               ## metros
@export var color_ruta := Color.from_hsv(0.08, 0.7, 0.95)  ## color de los puntos del camino

var s := 0.0

@onready var _cuerpo: Node3D = $Cuerpo


func _ready() -> void:
	add_to_group("erizo")
	s = inicio
	_poner_puas()
	_dibujar_ruta()
	_colocar()
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	var antes := global_position
	s += velocidad * dt
	_colocar()
	var paso := global_position - antes
	paso.y = 0.0
	var distancia := paso.length()
	if distancia > 0.0001:
		var eje := Vector3.UP.cross(paso / distancia)
		_cuerpo.global_basis = (Basis(eje, distancia / radio) * _cuerpo.global_basis).orthonormalized()


## El punto de la curva, sobre el piso
func _colocar() -> void:
	var p := Curvas.punto(tipo, puntos_control, s)
	global_position = Vector3(p.x, Terreno.altura(p.x, p.y) + radio, p.y)


## 26 púas repartidas en la esfera con la espiral de Fibonacci: la altura y baja en pasos
## iguales y cada púa gira el ángulo áureo (≈ 137.5°) respecto a la anterior.
func _poner_puas() -> void:
	var cono := CylinderMesh.new()
	cono.top_radius = 0.0
	cono.bottom_radius = radio * 0.16
	cono.height = radio * 0.75
	cono.radial_segments = 6
	cono.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(0.8, 0.35, 0.9)
	material.roughness = 0.4
	cono.material = material
	var n := 26
	var angulo_aureo := PI * (3.0 - sqrt(5.0))
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var r := sqrt(1.0 - y * y)
		var direccion := Vector3(cos(i * angulo_aureo) * r, y, sin(i * angulo_aureo) * r)
		var pua := MeshInstance3D.new()
		pua.mesh = cono
		# Gira el eje Y del cono hasta la dirección de la púa (cuaternión de un vector a otro)
		pua.basis = Basis(Quaternion(Vector3.UP, direccion))
		pua.position = direccion * radio * 0.95
		_cuerpo.add_child(pua)


## El camino se ve en el piso: 90 puntos de la curva. Con F2 también se ven los puntos de control
## y el polígono de control (las líneas que los unen).
func _dibujar_ruta() -> void:
	var ruta := Node3D.new()
	ruta.top_level = true  # no se mueve con el erizo: se queda en coordenadas del mundo
	add_child(ruta)
	ruta.global_transform = Transform3D.IDENTITY

	var punto := CylinderMesh.new()
	punto.top_radius = 0.12
	punto.bottom_radius = 0.12
	punto.height = 0.04
	punto.radial_segments = 8
	punto.rings = 1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color_ruta
	punto.material = material
	var cantidad := 90
	var varios := MultiMesh.new()
	varios.transform_format = MultiMesh.TRANSFORM_3D
	varios.mesh = punto
	varios.instance_count = cantidad
	var largo := Curvas.largo_parametro(tipo, puntos_control)
	for i in cantidad:
		var p := Curvas.punto(tipo, puntos_control, largo * i / cantidad)
		varios.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, Terreno.altura(p.x, p.y) + 0.03, p.y)))
	var camino := MultiMeshInstance3D.new()
	camino.multimesh = varios
	camino.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ruta.add_child(camino)

	# Ayuda para la defensa (F2): postes en los puntos de control y el polígono de control
	var ayuda := Node3D.new()
	ayuda.add_to_group("ayuda_curvas")
	ayuda.visible = false
	ruta.add_child(ayuda)
	var poste := CylinderMesh.new()
	poste.top_radius = 0.08
	poste.bottom_radius = 0.08
	poste.height = 2.0
	poste.material = material
	var lineas := ImmediateMesh.new()
	lineas.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	var cerrar := 1 if tipo == Curvas.Tipo.BSPLINE else 0  # la B-spline cerrada une el último con el primero
	for i in puntos_control.size() + cerrar:
		var c := puntos_control[i % puntos_control.size()]
		var arriba := Vector3(c.x, Terreno.altura(c.x, c.y) + 2.0, c.y)
		lineas.surface_add_vertex(arriba)
		if i < puntos_control.size():
			var m := MeshInstance3D.new()
			m.mesh = poste
			m.position = arriba - Vector3(0, 1.0, 0)
			ayuda.add_child(m)
	lineas.surface_end()
	var poligono := MeshInstance3D.new()
	poligono.mesh = lineas
	ayuda.add_child(poligono)
