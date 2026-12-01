@tool
class_name Terreno
extends StaticBody3D
## TERRENO (Mundo): la isla es una malla PROPIA hecha con ArrayMesh, no una primitiva de Godot.
##
## Es una cuadrícula de (DIVISIONES + 1)² vértices sobre el plano X-Z. A cada vértice se le da:
##   · posición: (x, altura(x, z), z)
##   · normal: perpendicular a la superficie (producto cruz de dos direcciones del terreno)
##   · color: arena cerca del agua, pasto arriba y roca en lo empinado
##   · UV: coordenadas para pegar la textura
## y cada cuadrito se parte en DOS TRIÁNGULOS (índices). La misma malla sirve de colisión.

const TAMANO := 100.0        ## metros de lado
const DIVISIONES := 120      ## cuadritos por lado (más = más suave, más triángulos)
const RADIO_ISLA := 40.0     ## metros del centro a la orilla
const NIVEL_AGUA := 0.0

@export var material_suelo: Material:
	set(m):
		material_suelo = m
		if _malla:
			_malla.material_override = m

var _malla: MeshInstance3D


func _ready() -> void:
	add_to_group("terreno")
	construir()


## La forma de la isla. Es ESTÁTICA: cualquiera (cristales, árboles, erizos) pregunta la altura
## del piso en (x, z) sin necesitar la malla.
static func altura(x: float, z: float) -> float:
	# 1 en el centro de la isla y 0 en la orilla (smoothstep = curva suave en S)
	var d := Vector2(x, z).length() / RADIO_ISLA
	var isla := 1.0 - smoothstep(0.55, 1.0, d)
	# Lomas: suma de ondas (senos y cosenos) de distinto tamaño
	var lomas := 0.8 * sin(x * 0.13) * cos(z * 0.11) + 0.4 * sin(x * 0.31 + 1.3) * sin(z * 0.27 + 0.4)
	# Un cerro: campana de Gauss centrada en (14, −12), de 5.5 m
	var cerro := 5.5 * exp(-(pow(x - 14.0, 2) + pow(z + 12.0, 2)) / 120.0)
	# Del fondo del mar (−3 m) a la isla (1.2 m + lomas + cerro)
	return lerpf(-3.0, 1.2 + lomas + cerro, isla)


## Normal en (x, z) con diferencias finitas: dos vectores sobre la superficie (uno hacia +X y otro
## hacia +Z) y su PRODUCTO CRUZ, que es perpendicular a los dos.
static func normal(x: float, z: float) -> Vector3:
	var e := 0.1
	var hacia_x := Vector3(2.0 * e, altura(x + e, z) - altura(x - e, z), 0.0)
	var hacia_z := Vector3(0.0, altura(x, z + e) - altura(x, z - e), 2.0 * e)
	return hacia_z.cross(hacia_x).normalized()  # en este orden apunta hacia arriba


func construir() -> void:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var paso := TAMANO / DIVISIONES
	var arena := Color("d8c38c")
	var pasto := Color("5f9b45")
	var pasto_alto := Color("7aa84e")
	var roca := Color("8a8478")

	for fila in DIVISIONES + 1:
		for col in DIVISIONES + 1:
			var x := -TAMANO / 2.0 + col * paso
			var z := -TAMANO / 2.0 + fila * paso
			var y := altura(x, z)
			var n := normal(x, z)
			vertices.append(Vector3(x, y, z))
			normales.append(n)
			# Color: de arena a pasto según la altura, y a roca según lo empinado (n.y = coseno
			# del ángulo con la vertical: 1 = plano, 0 = pared)
			var c := arena.lerp(pasto, clampf((y - 0.3) / 0.8, 0.0, 1.0))
			c = c.lerp(pasto_alto, clampf((y - 3.0) / 3.0, 0.0, 1.0))
			c = c.lerp(roca, clampf((0.93 - n.y) / 0.12, 0.0, 1.0))
			colores.append(c)
			uvs.append(Vector2(x, z) / 4.0)  # la textura se repite cada 4 m

	# Dos triángulos por cuadrito. Vértice (fila, col) = fila·(DIVISIONES+1) + col.
	# Vistos desde arriba van en el sentido de las manecillas del reloj: así Godot sabe que esa es
	# la cara de enfrente (la de atrás no se dibuja ni choca).
	var ancho := DIVISIONES + 1
	for fila in DIVISIONES:
		for col in DIVISIONES:
			var a := fila * ancho + col
			var b := a + 1
			var c := a + ancho
			var d := c + 1
			indices.append_array([a, b, c, b, d, c])

	var arreglos := []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_COLOR] = colores
	arreglos[Mesh.ARRAY_TEX_UV] = uvs
	arreglos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)

	# Se crean aquí (no se guardan en la escena): la malla que se ve y su colisión
	for hijo in get_children():
		if hijo.name in ["Malla", "Colision"]:
			hijo.free()
	_malla = MeshInstance3D.new()
	_malla.name = "Malla"
	_malla.mesh = malla
	_malla.material_override = material_suelo
	add_child(_malla)
	var colision := CollisionShape3D.new()
	colision.name = "Colision"
	colision.shape = malla.create_trimesh_shape()  # la misma malla, como triángulos de colisión
	add_child(colision)
