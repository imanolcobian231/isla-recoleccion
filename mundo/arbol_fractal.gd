@tool
class_name ArbolFractal
extends MeshInstance3D
## ÁRBOL FRACTAL (Mundo): se genera con una REGLA RECURSIVA.
##
##   rama(nivel): dibuja un tronco; si nivel > 0, en su punta salen `ramas` ramas hijas, cada una
##   girada `angulo`, más corta (× escala) y más delgada, y a cada hija se le aplica la MISMA regla
##   con nivel − 1. En nivel 0 la rama termina en un racimo de hojas.
##
## Cuántas ramas salen: el nivel de arriba tiene 1, el siguiente `ramas`, luego ramas², ramas³…
## Total = 1 + r + r² + … + r^n = (r^(n+1) − 1) / (r − 1). Con r = 3 y n = 4: 121 ramas y 81 hojas.
## Un nivel más MULTIPLICA las hojas por r (crecimiento geométrico): por eso crece tan rápido.

@export_range(0, 6) var niveles := 4:
	set(v): niveles = v; _rehacer()
@export_range(2, 5) var ramas := 3:
	set(v): ramas = v; _rehacer()
@export var angulo := 34.0:  ## grados que se abre cada rama hija
	set(v): angulo = v; _rehacer()
@export var escala := 0.7:  ## cada rama hija mide esto × la madre
	set(v): escala = v; _rehacer()
@export var largo := 2.0:  ## metros del tronco
	set(v): largo = v; _rehacer()
@export var grosor := 0.2:  ## radio del tronco
	set(v): grosor = v; _rehacer()
@export var semilla := 1:  ## variación pequeña para que no salgan todos iguales
	set(v): semilla = v; _rehacer()
@export var material_tronco: Material:
	set(v): material_tronco = v; _rehacer()
@export var material_hojas: Material:
	set(v): material_hojas = v; _rehacer()

var total_ramas := 0
var total_hojas := 0
var _tronco: SurfaceTool
var _hojas: SurfaceTool
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	construir()
	# Se planta en el piso de la isla
	global_position.y = Terreno.altura(global_position.x, global_position.z) - 0.15
	if not Engine.is_editor_hint():
		_colision_del_tronco()


## Solo el tronco choca (un cilindro): las ramas y hojas no estorban al caminar
func _colision_del_tronco() -> void:
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var cilindro := CylinderShape3D.new()
	cilindro.radius = grosor * 1.3
	cilindro.height = largo
	forma.shape = cilindro
	forma.position.y = largo / 2.0
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _rehacer() -> void:
	if is_inside_tree():
		construir()


func construir() -> void:
	_azar.seed = semilla
	total_ramas = 0
	total_hojas = 0
	_tronco = SurfaceTool.new()
	_tronco.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hojas = SurfaceTool.new()
	_hojas.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rama(Transform3D.IDENTITY, largo, grosor, niveles)
	var malla := ArrayMesh.new()
	_tronco.commit(malla)
	_hojas.commit(malla)
	malla.surface_set_material(0, material_tronco)
	malla.surface_set_material(1, material_hojas)
	mesh = malla


## LA REGLA. `base` es la transformación donde nace la rama (su eje Y = hacia donde crece).
func _rama(base: Transform3D, l: float, r: float, nivel: int) -> void:
	total_ramas += 1
	_cilindro(base, l, r, r * 0.7)
	# La punta: la misma transformación movida l metros por su propio eje Y
	var punta := base.translated_local(Vector3(0, l, 0))
	if nivel == 0:
		total_hojas += 1
		_esfera(punta.origin, 0.55)
		return
	for i in ramas:
		# Cada hija: girada alrededor del eje de la madre (repartidas en círculo) y luego inclinada
		# `angulo` hacia afuera. Multiplicar matrices = aplicar una rotación después de otra.
		var giro := TAU * i / ramas + _azar.randf_range(-0.35, 0.35)
		var inclinacion := deg_to_rad(angulo + _azar.randf_range(-6.0, 6.0))
		var b := punta.basis * Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, inclinacion)
		_rama(Transform3D(b, punta.origin), l * escala, r * 0.7, nivel - 1)


## Cilindro de 7 lados, de radio r0 abajo a r1 arriba, a lo largo del eje Y de `base`.
func _cilindro(base: Transform3D, l: float, r0: float, r1: float) -> void:
	var lados := 7
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var n0 := base.basis * Vector3(cos(a0), 0, sin(a0))
		var n1 := base.basis * Vector3(cos(a1), 0, sin(a1))
		var b0 := base * Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var b1 := base * Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var t0 := base * Vector3(cos(a0) * r1, l, sin(a0) * r1)
		var t1 := base * Vector3(cos(a1) * r1, l, sin(a1) * r1)
		_triangulo(_tronco, b0, n0, b1, n1, t0, n0)
		_triangulo(_tronco, b1, n1, t1, n1, t0, n0)


## Esfera chica (hojas): anillos de latitud θ y longitud φ; la normal de un punto de la esfera es
## su dirección desde el centro.
func _esfera(centro: Vector3, radio: float) -> void:
	var anillos := 5
	var lados := 8
	var p := func(i: int, j: int) -> Vector3:
		var th := PI * i / anillos
		var ph := TAU * j / lados
		return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
	for i in anillos:
		for j in lados:
			var a: Vector3 = p.call(i, j)
			var b: Vector3 = p.call(i + 1, j)
			var c: Vector3 = p.call(i, j + 1)
			var d: Vector3 = p.call(i + 1, j + 1)
			_triangulo(_hojas, centro + a * radio, a, centro + b * radio, b, centro + c * radio, c)
			_triangulo(_hojas, centro + c * radio, c, centro + b * radio, b, centro + d * radio, d)


func _triangulo(st: SurfaceTool, a: Vector3, na: Vector3, b: Vector3, nb: Vector3, c: Vector3, nc: Vector3) -> void:
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)
