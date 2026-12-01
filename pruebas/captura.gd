extends SceneTree
## Saca capturas de la isla desde varios puntos de vista (con ventana, no headless):
##   godot --path . --script res://pruebas/captura.gd
## Las guarda en export/capturas/.

var _escena: Node
var _cuadro := 0
var _tomas := [
	# nombre, posición de la cámara, a dónde mira, estado del juego (0 inicio, 1 jugando), ayuda F2
	["1-inicio", null, null, 0, false],
	["2-jugando", null, null, 1, false],
	["3-isla-desde-arriba", Vector3(0, 48, 62), Vector3(0, 0, 2), 1, false],
	["4-cerro-y-curva", Vector3(-6, 16, 14), Vector3(14, 3, -12), 1, true],
	["5-fogata", Vector3(-1, 3.2, 23), Vector3(-5, 0.8, 18), 1, false],
	["6-arbol", Vector3(-7, 3.5, 8), Vector3(-2, 3.5, -12), 1, false],
	["7-oeste", Vector3(-6, 9, 8), Vector3(-14, 1, -12), 1, true],
]
var _i := 0
var _espera := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://export/capturas"))
	_escena = load("res://main.tscn").instantiate()
	root.add_child(_escena)


func _process(_dt: float) -> bool:
	_cuadro += 1
	if _cuadro < 30:
		return false
	if _i >= _tomas.size():
		return true
	var t: Array = _tomas[_i]
	if _espera == 0:
		var juego := _escena.get_node("Juego")
		if t[3] == 1 and juego.estado == 0:
			juego._cambiar(1)
		for a in get_nodes_in_group("ayuda_curvas"):
			a.visible = t[4]
		var cam: Camera3D = _escena.get_node("Camara")
		if t[1] != null:
			cam.set_physics_process(false)
			cam.global_transform = Transform3D(Basis(), t[1]).looking_at(t[2], Vector3.UP)
			cam.reset_physics_interpolation()
		_escena.get_node("Juego/HUD").visible = t[1] == null
	_espera += 1
	if _espera > 25:
		var img := root.get_texture().get_image()
		img.save_png("res://export/capturas/%s.png" % t[0])
		print("captura ", t[0])
		_espera = 0
		_i += 1
	return false
