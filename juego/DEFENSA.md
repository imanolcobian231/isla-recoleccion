# Juego — guía para la defensa (Isaac Méndez Navarrete)

Rol: **Juego** — «las reglas: qué se recoge, qué te estorba y cómo se gana».

> **Uso de IA (léelo primero).** Esta parte la programó una IA (Claude) a pedido del equipo. El
> curso lo permite **si se documenta**: en la etapa 6 di qué le pidieron, qué entregó, qué
> cambiaste tú y cómo lo verificaste. Antes de defender: lee cada archivo de `juego/`, corre la
> prueba (abajo) y haz tú cada cambio de la tabla del Hechizo Mutador. En la defensa explicas tú,
> no la IA.

| Pieza | Archivo · función |
|---|---|
| 1. Al menos 10 objetos que se recogen y suman puntos | `cristal.tscn` + `coleccionable.gd` (12 en `main.tscn` → `Objetos/Cristales`) |
| 2. Al menos 2 obstáculos sobre curva Bézier o B-spline evaluada por mí | `curvas.gd` · `bezier()`, `bspline()`; `erizo.gd` (3 en `Objetos/Erizos`) |
| 3. Colisiones: recoger y chocar | `coleccionable.gd` · `_al_tocar()`; `juego.gd` · `_physics_process()`, `_golpe()` |
| 4. HUD en 2D con puntaje y tiempo | `hud.gd` · `_draw()` |
| 5. Estados: jugando, ganaste, perdiste | `juego.gd` · `enum Estado`, `_cambiar()` |

Las reglas: recoge los **12 cristales** en **2:30**. Cada uno vale 10 puntos; al ganar se suman
los segundos que sobraron. Tienes **3 vidas**: un erizo te quita una y te avienta. Si caes al
agua vuelves a la playa. **F2** muestra los puntos de control de las curvas.

---

## 1. Cristales

- Cada cristal es un **`Area3D`**: no estorba al caminar, solo **avisa** con la señal
  `body_entered` cuando un cuerpo entra a su esfera (radio 0.6 m).
- `_al_tocar()`: si el cuerpo está en el grupo **`jugador`** y no se había recogido → emite
  `recogido` → `juego.gd` suma 10 puntos y cuenta. El cristal sube y se encoge en 0.3 s y se borra.
- Gira `giro · dt` radianes por cuadro (rad/s × s = rad) y flota con `0.15 · sen(2.5 · t)`.
- Se ponen sobre el piso con `Terreno.altura(x, z)`. Dos están a **2.8 m**: parado no los
  alcanzas (tu cabeza llega a 1.8 m y el cristal empieza en 2.2 m); saltando sí (1.8 + 1.6 m).

## 2. Curvas y erizos

**Bézier** (`bezier()`, algoritmo de **De Casteljau**): con los puntos de control, interpolar
cada par de vecinos con `t` — `(1 − t)·Pᵢ + t·Pᵢ₊₁` — y repetir con los puntos nuevos hasta que
quede uno. Con 4 puntos da la **Bézier cúbica**:

  B(t) = (1 − t)³·P0 + 3(1 − t)²t·P1 + 3(1 − t)t²·P2 + t³·P3,  t de 0 a 1

- Pasa **por P0 y P3**; P1 y P2 la «jalan» pero no pasa por ellos. Queda dentro del polígono de
  los puntos de control.
- El erizo va **de ida y vuelta**: `t = pingpong(s, 1)` (0 → 1 → 0 …, onda triangular).
- Sirve para cualquier número de puntos (grado = puntos − 1).

**B-spline cúbica uniforme cerrada** (`bspline()`): `u` va de 0 a n; la parte entera es el
tramo y la decimal `t`. Cada tramo usa 4 puntos seguidos con estos pesos:

  B(t) = [ (1 − t)³·P0 + (3t³ − 6t² + 4)·P1 + (−3t³ + 3t² + 3t + 1)·P2 + t³·P3 ] / 6

- Los 4 pesos **suman 6** para cualquier t (por eso se divide entre 6) y nunca son negativos.
- **No pasa por los puntos de control**: en t = 0 vale (P0 + 4·P1 + P2) / 6.
- Es **suave en las uniones** (el final de un tramo es el inicio del siguiente) y es **cerrada**:
  los índices dan la vuelta con `posmod`, así el último tramo regresa al primero.
- Diferencia clave: un punto de control de B-spline solo mueve **4 tramos** cerca de él (control
  local); en Bézier mover un punto cambia **toda** la curva.

**Los 3 erizos** (`erizo.gd`):

| Erizo | Curva | Puntos de control (x, z) |
|---|---|---|
| `ErizoBezier` | Bézier cúbica, ida y vuelta, cruza la isla | (−22, 6) (−8, 22) (8, −6) (22, 10) |
| `ErizoBsplineCerro` | B-spline cerrada de 6 puntos alrededor del cerro | hexágono de radio 11 m alrededor de (14, −12) |
| `ErizoBsplineOeste` | B-spline cerrada de 5 puntos al oeste | (−24, −6) (−18, −20) (−6, −22) (−6, −10) (−14, −2) |

Cada cuadro de física: `s += velocidad · dt` (igual a cualquier FPS) → punto de la curva en el
plano → altura del piso + radio. **Rueda sin resbalar**: gira `distancia / radio` radianes
alrededor del eje `ARRIBA × dirección` (horizontal y perpendicular al avance). Las 26 púas se
reparten con la **espiral de Fibonacci** (ángulo áureo ≈ 137.5°). El camino se dibuja con 90
puntos de la curva; **F2** muestra los postes de los puntos de control y el polígono de control.

Nota honesta: `velocidad` es en unidades del **parámetro**, no en metros; el erizo va un poco más
rápido donde los puntos de control están más separados. Arreglarlo sería reparametrizar por
longitud de arco.

## 3. Colisiones

- **Cristal:** señal `body_entered` del `Area3D` (arriba).
- **Erizo:** en cada cuadro de física `juego.gd` pregunta `erizo.overlaps_body(personaje)`. Si
  toca: pierdes una vida y te avienta con el vector **del erizo hacia ti**, sin la parte vertical
  y **normalizado** (largo 1), por 9 m/s, más 6 m/s hacia arriba. Luego 1.5 s de
  invulnerabilidad (el personaje parpadea: `fmod(tiempo, 0.2) > 0.1`).
- **Agua:** si los pies quedan 0.7 m bajo el nivel del agua, vuelves al inicio.

## 4. HUD (2D, con primitivas propias)

Todo se dibuja en `_draw()` con **polígonos, líneas y texto**, sin imágenes:
- **Panel:** polígono de 8 vértices (rectángulo con las esquinas cortadas).
- **Cristal del panel con matriz de transformación 2D:** `Transform2D(giro, escala, 0, posición)`.
  Sus columnas son los ejes x e y ya girados y escalados, y la última es la traslación. Al
  recoger un cristal la escala sube a 1.6 y gira 90°, y en 0.4 s regresa.
- **Reloj:** círculo y **sector** (rebanada) = polígono con el centro y los puntos
  `centro + r · (sen θ, −cos θ)` para θ de 0 a fracción · 2π (empieza en las 12 y va como el
  reloj). En los últimos 15 s late.
- **Corazones:** curva paramétrica `x = 16 sen³t`, `y = −(13 cos t − 5 cos 2t − 2 cos 3t − cos 4t)`
  (el menos es porque en pantalla la y crece hacia abajo). Llenos = vidas que quedan; solo el
  contorno (`draw_polyline`) = perdidas.
- **Modelo de color: HSV** (tono, saturación, valor) con `Color.from_hsv(h, s, v)`. Tono de 0 a 1
  en el círculo de color: 0 rojo, 0.17 amarillo, 0.33 verde, 0.5 cian, 0.67 azul. El reloj va de
  verde a rojo con **tono = 0.33 · fracción de tiempo que queda**. Blanco = saturación 0, valor 1.

## 5. Estados del juego

```
INICIO ──Enter──► JUGANDO ──P──► PAUSA ──Enter o P──► JUGANDO
                     ├── 12 cristales ────────────────► GANASTE ──Enter──► otra vez
                     └── sin tiempo o sin vidas ──────► PERDISTE ──Enter──► otra vez
```

- Es una **máquina de estados**: `enum Estado` y una sola variable `estado`; `_cambiar()` es el
  único lugar donde cambia.
- Fuera de JUGANDO se pausa el árbol de la escena (`get_tree().paused`): personaje, erizos y
  cristales se congelan. `Juego` y el HUD siguen con `PROCESS_MODE_ALWAYS` para leer Enter/P y
  dibujar las pantallas.
- El tiempo baja con `dt` (`tiempo -= dt`): segundos reales a cualquier FPS.
- «Otra vez» recarga la escena (`reload_current_scene()`); una variable `static` (sobrevive a la
  recarga) hace que la segunda vez empiece directo en JUGANDO.

---

## Hechizo Mutador — cambios en vivo

Abrir `main.tscn`, cambiar en el **Inspector** y probar con **F5** (con **F2** se ven las curvas).

| Me piden | Qué cambio | Qué demuestro |
|---|---|---|
| Erizo al doble de rápido | `ErizoBezier` → `velocidad` 0.07 → **0.14** | Tarda la mitad (avanza con dt) |
| Mover un punto de control | `ErizoBezier` → `puntos_control` → cambiar el 2.º | Toda la Bézier cambia; los extremos no |
| Mover un punto de la B-spline | `ErizoBsplineCerro` → un punto | Solo cambia la parte cercana (control local) |
| Bézier de 5 puntos (grado 4) | Agregar un punto a `puntos_control` | De Casteljau sirve para cualquier grado |
| Cambiar Bézier por B-spline | `ErizoBezier` → `tipo` → BSPLINE | Ahora da vueltas cerrada y ya no pasa por los extremos |
| Menos tiempo | `Juego` → `tiempo_limite` 150 → **60** | El reloj y su color se ajustan solos |
| Más vidas | `Juego` → `vidas_iniciales` 3 → **5** | El HUD dibuja 5 corazones |
| Más cristales | Duplicar un `Cristal` (Ctrl + D) y moverlo | El total sale del grupo `cristal` |
| Cada cristal vale más | Un `Cristal` → `puntos` 10 → **25** | Suma en el HUD |
| Otro color en el HUD | `hud.gd` → `color_cristal = Color.from_hsv(0.5, …)` → **0.83** | Morado: solo cambió el tono |
| Reloj de azul a rojo | `hud.gd` → `Color.from_hsv(0.33 * fraccion, …)` → `0.67 * fraccion` | Mapeo del tono |
| Que el cristal del panel gire más | `hud.gd` → `_pulso * PI * 0.5` → `_pulso * TAU` | Rotación de la matriz 2D |
| Corazones más grandes | `hud.gd` → el `* 0.75` de la curva → **1.0** | Escala de la curva paramétrica |
| Invulnerable más tiempo | `Juego` → `invulnerable_tras_golpe` 1.5 → **3** | Parpadea el doble |

## Cómo lo verifiqué

`godot --headless --path . --script res://pruebas/prueba_mundo_juego.gd` (32 comprobaciones). Lo
de Juego:
- **Curvas:** la Bézier pasa por P0 y P3; De Casteljau da lo mismo que la fórmula cúbica; los
  pesos de la B-spline suman 6; la B-spline no tiene saltos entre tramos y cierra.
- **Partida:** empieza en INICIO y en pausa; cada erizo está exactamente sobre su curva y sobre
  el piso; el parámetro y el reloj avanzan con `dt`; P pausa y Enter sigue.
- **Reglas:** el cristal alto solo se alcanza saltando; el agua te regresa; con los 12 cristales
  ganas; los erizos quitan vidas con invulnerabilidad y sin vidas pierdes; sin tiempo pierdes.
