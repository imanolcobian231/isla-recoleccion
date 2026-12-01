class_name Hud
extends Control
## HUD (Juego): todo se dibuja en 2D con PRIMITIVAS propias dentro de _draw():
##   · polígonos (draw_colored_polygon): el panel, el cristal, el reloj y los corazones
##   · líneas (draw_polyline): el borde de los corazones perdidos y el aro del reloj
##   · texto (draw_string): puntos, tiempo y mensajes
## Colores con el modelo HSV (tono, saturación, valor): Color.from_hsv(h, s, v). El tono va de
## 0 a 1 alrededor del círculo de color: 0 rojo, 0.08 naranja, 0.17 amarillo, 0.33 verde,
## 0.5 cian, 0.67 azul, 0.83 morado.
## El cristal del panel se dibuja con una MATRIZ DE TRANSFORMACIÓN 2D (rotación + escala +
## traslación) para que dé un brinco cada vez que recoges uno.

var juego: Juego

var _t := 0.0          ## segundos (para animar)
var _pulso := 0.0      ## 1 al recoger un cristal, baja a 0 en 0.4 s
var _aviso := ""
var _aviso_t := 0.0    ## segundos que le quedan al aviso

# Colores (HSV)
var color_panel := Color.from_hsv(0.6, 0.6, 0.12, 0.6)       # azul muy oscuro, translúcido
var color_texto := Color.from_hsv(0.0, 0.0, 1.0)              # blanco: saturación 0, valor 1
var color_cristal := Color.from_hsv(0.5, 0.65, 1.0)           # cian
var color_cristal_claro := Color.from_hsv(0.5, 0.25, 1.0)     # el mismo tono, menos saturado
var color_corazon := Color.from_hsv(0.98, 0.75, 0.95)         # rojo
var color_vacio := Color.from_hsv(0.0, 0.0, 0.75, 0.8)        # gris

var _fuente: Font = ThemeDB.fallback_font
var _corazon := PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # que el mouse siga girando la cámara
	# Corazón con su curva paramétrica, t de 0 a 2π:
	#   x = 16·sen³(t),  y = −(13·cos t − 5·cos 2t − 2·cos 3t − cos 4t)
	# (el signo menos es porque en pantalla la y crece hacia abajo)
	for i in 40:
		var t := TAU * i / 40.0
		_corazon.append(Vector2(16.0 * pow(sin(t), 3),
			-(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * 0.75)


func _process(dt: float) -> void:
	_t += dt
	_pulso = maxf(_pulso - dt / 0.4, 0.0)
	_aviso_t = maxf(_aviso_t - dt, 0.0)
	queue_redraw()


func pulso() -> void:
	_pulso = 1.0


func avisar(texto: String) -> void:
	_aviso = texto
	_aviso_t = 2.0


func _draw() -> void:
	if juego == null:
		return
	var pantalla := get_viewport_rect().size
	_panel()
	_reloj(Vector2(pantalla.x - 70.0, 70.0))
	if _aviso_t > 0.0:
		var a := clampf(_aviso_t / 0.5, 0.0, 1.0)  # se desvanece el último medio segundo
		_texto_centrado(_aviso, Vector2(pantalla.x / 2.0, pantalla.y - 90.0), 26, Color(1, 0.92, 0.6, a))
	match juego.estado:
		Juego.Estado.INICIO:
			_pantalla(pantalla, "Isla de recolección",
				["Recoge los %d cristales antes de que se acabe el tiempo." % juego.total,
				"Los erizos ruedan por sus curvas: si te tocan pierdes una vida.",
				"WASD: caminar · Shift: correr · Espacio: saltar · Q/E o mouse: cámara",
				"P: pausa · F2: ver las curvas · F1: panel del personaje",
				"", "Presiona Enter para empezar"], Color.from_hsv(0.5, 0.6, 1.0))
		Juego.Estado.PAUSA:
			_pantalla(pantalla, "Pausa", ["Presiona Enter o P para seguir"], Color.from_hsv(0.6, 0.3, 1.0))
		Juego.Estado.GANASTE:
			_pantalla(pantalla, "¡Ganaste!",
				["Recogiste los %d cristales." % juego.total,
				"Puntos: %d (cristales) + %d (segundos que sobraron) = %d" % [juego.puntos_cristales, juego.bono_tiempo, juego.puntos],
				"", "Presiona Enter para jugar otra vez"], Color.from_hsv(0.33, 0.6, 1.0))
		Juego.Estado.PERDISTE:
			_pantalla(pantalla, "Perdiste",
				[juego.motivo, "Recogiste %d de %d cristales." % [juego.recogidos, juego.total],
				"", "Presiona Enter para intentarlo otra vez"], Color.from_hsv(0.0, 0.6, 1.0))


## Panel de arriba a la izquierda: un polígono de 8 lados (rectángulo con las esquinas cortadas)
func _panel() -> void:
	var x := 16.0
	var y := 16.0
	var w := 290.0
	var h := 118.0
	var c := 12.0  # tamaño del corte de las esquinas
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + c, y), Vector2(x + w - c, y), Vector2(x + w, y + c), Vector2(x + w, y + h - c),
		Vector2(x + w - c, y + h), Vector2(x + c, y + h), Vector2(x, y + h - c), Vector2(x, y + c)]), color_panel)

	# Cristal con matriz de transformación: Transform2D(rotación, escala, sesgo, traslación).
	# Las columnas de la matriz son los ejes x e y ya girados y escalados; la última es la posición.
	var escala := 1.0 + 0.6 * _pulso
	var giro := 0.15 * sin(_t * 2.0) + _pulso * PI * 0.5
	draw_set_transform_matrix(Transform2D(giro, Vector2(escala, escala), 0.0, Vector2(x + 34.0, y + 34.0)))
	var rombo := PackedVector2Array([Vector2(0, -16), Vector2(11, 0), Vector2(0, 16), Vector2(-11, 0)])
	draw_colored_polygon(rombo, color_cristal)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -16), Vector2(11, 0), Vector2(0, 0)]), color_cristal_claro)
	draw_polyline(PackedVector2Array([Vector2(0, -16), Vector2(11, 0), Vector2(0, 16), Vector2(-11, 0), Vector2(0, -16)]), color_texto, 1.5, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)  # de vuelta a la identidad para lo demás

	_texto(" %d / %d cristales" % [juego.recogidos, juego.total], Vector2(x + 56.0, y + 30.0), 22, color_texto)
	_texto(" %d puntos" % juego.puntos, Vector2(x + 56.0, y + 56.0), 18, Color.from_hsv(0.13, 0.5, 1.0))

	# Vidas: corazones rellenos (las que quedan) y solo el contorno (las perdidas)
	for i in juego.vidas_iniciales:
		var centro := Vector2(x + 34.0 + i * 36.0, y + 92.0)
		var forma := PackedVector2Array()
		for p in _corazon:
			forma.append(centro + p)
		if i < juego.vidas:
			draw_colored_polygon(forma, color_corazon)
		else:
			forma.append(forma[0])
			draw_polyline(forma, color_vacio, 2.0, true)


## Reloj: un círculo y una rebanada (sector) que se achica con el tiempo. El sector es un polígono:
## el centro y los puntos centro + r·(sen θ, −cos θ) para θ de 0 a fracción·2π (de las 12 en
## punto, en el sentido del reloj). El tono pasa de verde (0.33) a rojo (0) con el tiempo.
func _reloj(centro: Vector2) -> void:
	var fraccion := juego.tiempo / juego.tiempo_limite
	var r := 46.0
	var latido := 1.0
	if juego.tiempo < 15.0 and juego.estado == Juego.Estado.JUGANDO:
		latido = 1.0 + 0.06 * absf(sin(_t * 6.0))  # late en los últimos 15 s
	r *= latido
	var fondo := PackedVector2Array()
	for i in 48:
		var th := TAU * i / 48.0
		fondo.append(centro + Vector2(sin(th), -cos(th)) * (r + 6.0))
	draw_colored_polygon(fondo, color_panel)
	var color := Color.from_hsv(0.33 * fraccion, 0.75, 0.95)
	if fraccion > 0.0:
		var sector := PackedVector2Array([centro])
		var pasos := maxi(2, int(48 * fraccion))
		for i in pasos + 1:
			var th := TAU * fraccion * i / pasos
			sector.append(centro + Vector2(sin(th), -cos(th)) * r)
		draw_colored_polygon(sector, color)
	fondo.append(fondo[0])
	draw_polyline(fondo, color_texto, 2.0, true)
	var segundos := int(ceil(juego.tiempo))
	_texto_centrado("%d:%02d" % [segundos / 60, segundos % 60], centro + Vector2(0, 9), 24, color_texto)


## Pantalla de estado: un rectángulo translúcido encima de todo y texto centrado
func _pantalla(pantalla: Vector2, titulo: String, lineas: Array, color_titulo: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, pantalla), Color.from_hsv(0.6, 0.5, 0.08, 0.72))
	var y := pantalla.y * 0.32
	_texto_centrado(titulo, Vector2(pantalla.x / 2.0, y), 56, color_titulo)
	y += 64.0
	for linea in lineas:
		_texto_centrado(linea, Vector2(pantalla.x / 2.0, y), 20, color_texto)
		y += 32.0


func _texto(texto: String, pos: Vector2, tam: int, color: Color) -> void:
	draw_string_outline(_fuente, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.6 * color.a))
	draw_string(_fuente, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _texto_centrado(texto: String, centro: Vector2, tam: int, color: Color) -> void:
	var ancho := _fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_texto(texto, Vector2(centro.x - ancho / 2.0, centro.y), tam, color)
