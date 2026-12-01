class_name Curvas
## CURVAS (Juego): Bézier y B-spline evaluadas a mano, sin Curve3D ni Path3D de Godot.
##
## Las dos se arman con PUNTOS DE CONTROL, pero se comportan distinto:
##   · Bézier: empieza en el primer punto y termina en el último; los de en medio la «jalan»
##     sin que pase por ellos. Aquí va de ida y vuelta.
##   · B-spline cúbica cerrada: no pasa por ningún punto de control; da la vuelta completa y
##     regresa al inicio sin esquinas (es suave en todas partes). Aquí va en ciclo.

enum Tipo { BEZIER, BSPLINE }


## Bézier de cualquier grado con el algoritmo de De Casteljau: interpolar linealmente cada par de
## puntos vecinos con t, y repetir con los puntos nuevos hasta que quede uno. Con 4 puntos da la
## Bézier cúbica: B(t) = (1−t)³·P0 + 3(1−t)²t·P1 + 3(1−t)t²·P2 + t³·P3.
static func bezier(puntos: PackedVector2Array, t: float) -> Vector2:
	var p := puntos.duplicate()
	for nivel in range(p.size() - 1, 0, -1):
		for i in nivel:
			p[i] = p[i].lerp(p[i + 1], t)  # (1 − t)·Pi + t·Pi+1
	return p[0]


## B-spline cúbica uniforme y CERRADA. u va de 0 a n (n = número de puntos): la parte entera
## dice en qué tramo va y la parte decimal t, cuánto lleva del tramo. Cada tramo usa 4 puntos
## seguidos (dando la vuelta al final) con los pesos de la base B-spline:
##   B(t) = [(1−t)³·P0 + (3t³ − 6t² + 4)·P1 + (−3t³ + 3t² + 3t + 1)·P2 + t³·P3] / 6
## Los cuatro pesos siempre suman 6 (por eso se divide entre 6) y nunca son negativos: el punto
## queda dentro de sus 4 puntos de control.
static func bspline(puntos: PackedVector2Array, u: float) -> Vector2:
	var n := puntos.size()
	var tramo := int(floor(u))
	var t := u - tramo
	var p0 := puntos[posmod(tramo - 1, n)]
	var p1 := puntos[posmod(tramo, n)]
	var p2 := puntos[posmod(tramo + 1, n)]
	var p3 := puntos[posmod(tramo + 2, n)]
	var t2 := t * t
	var t3 := t2 * t
	var w0 := (1.0 - t) * (1.0 - t) * (1.0 - t)
	var w1 := 3.0 * t3 - 6.0 * t2 + 4.0
	var w2 := -3.0 * t3 + 3.0 * t2 + 3.0 * t + 1.0
	var w3 := t3
	return (p0 * w0 + p1 * w1 + p2 * w2 + p3 * w3) / 6.0


## El punto de la curva para un avance s (que solo crece con el tiempo):
##   Bézier: s se convierte en t de ida y vuelta (0 → 1 → 0 …) con una onda triangular.
##   B-spline: s da la vuelta completa cada n unidades (posmod).
static func punto(tipo: Tipo, puntos: PackedVector2Array, s: float) -> Vector2:
	if tipo == Tipo.BEZIER:
		var t := pingpong(s, 1.0)
		return bezier(puntos, t)
	return bspline(puntos, fposmod(s, float(puntos.size())))


## Cuánto avanza s en un ciclo completo (para dibujar la curva entera)
static func largo_parametro(tipo: Tipo, puntos: PackedVector2Array) -> float:
	return 1.0 if tipo == Tipo.BEZIER else float(puntos.size())
