# Personaje — guía para la defensa (Imanol Cobian)

Rol: **Personaje** — «el que juegas: cómo se mueve y cómo lo sigue la cámara».
Mis cuatro piezas y dónde están:

| Pieza | Archivo · función |
|---|---|
| 1. Movimiento con el teclado, normalizado | `personaje.gd` · `_direccion_de_las_teclas()` y la parte 1 de `_physics_process` |
| 2. Salto con gravedad que no depende de los FPS | `personaje.gd` · parte 2 de `_physics_process` |
| 3. Cámara que sigue al personaje, suavizada con `dt` | `camara.gd` · `_physics_process` y `_posicion_deseada()` |
| 4. Animación por cuadros clave | `personaje.tscn` → nodo `AnimationPlayer` (quieto, caminar, correr, saltar) y `_elegir_animacion()` |

Para demostrar en vivo: **F1** muestra el panel del personaje (en el juego empieza oculto, abajo
del HUD); mide la rapidez y la altura de cada salto. **F3** cambia los cuadros por segundo de la
física (30 → 60 → 144). En `pruebas/escena_personaje.tscn` está el piso plano donde se probó,
con el panel ya visible.

---

## 1. Movimiento normalizado

**Qué hace.** Las teclas forman un vector de dos componentes: derecha − izquierda y atrás − adelante.
Cada uno vale −1, 0 o 1.

**El problema.** En diagonal el vector es (1, −1) y su largo es √(1² + 1²) = √2 ≈ 1.41. Si lo uso
así, el personaje va **41 % más rápido** en diagonal.

**La solución.** Si el largo es mayor que 1, lo **normalizo**: divido cada componente entre el
largo. Queda la misma dirección con largo 1 → (0.707, −0.707). Así la rapidez es la misma en
cualquier dirección.

**Relativo a la cámara.** «Adelante» no es el eje −Z del mundo, es hacia donde mira la cámara.
La **base** de la cámara son sus tres ejes en el mundo (`global_basis`, las columnas de su matriz
de rotación): −Z es hacia donde mira y X es su derecha. Los **proyecto al piso** (y = 0) y los
normalizo; si no, al mirar hacia abajo el personaje se frenaría. La dirección final es una
**combinación lineal**: `derecha · x − adelante · y`.

**Aceleración.** La velocidad horizontal se acerca a la deseada con `move_toward(objetivo, aceleracion · dt)`:
en cada cuadro cambia como mucho `aceleracion · dt`. Con más cuadros por segundo los pasos son
más chicos, pero suman los mismos m/s por segundo.

**Voltear.** `atan2(−x, −z)` da el ángulo en Y para que el frente del modelo (−Z) apunte a donde
camina, y `lerp_angle` con `1 − e^(−giro·dt)` lo gira suave (mismo truco que la cámara).

> **Pregunta probable:** ¿por qué normalizas solo si mide más de 1? — Porque un control analógico
> a medio camino da un vector más corto que 1 (caminar despacio) y eso sí lo quiero respetar.

## 2. Salto con gravedad

**Velocidad inicial desde la altura.** Uso tiro vertical: v² = v₀² − 2·g·h. En lo más alto v = 0,
entonces **v₀ = √(2·g·h)**. Por eso el salto se define con `altura_salto` (metros) y no con un
número de velocidad inventado. Con g = 24 m/s² y h = 1.6 m: v₀ = √76.8 ≈ 8.76 m/s.

**Caer.** La gravedad resta `g · dt` a la velocidad en Y. La parte importante: la resto **en dos
mitades**, `g·dt/2` antes de mover y `g·dt/2` después (integración de punto medio o «velocity
Verlet»). Así la posición avanza con la velocidad **promedio** del cuadro. Con aceleración
constante eso da la parábola exacta: el salto llega a la misma altura a 30, 60 o 144 cuadros por
segundo. Si restara todo de golpe (Euler), a 30 cuadros/s subiría unos centímetros más.

**Que no dependa de los FPS.** La física corre a cuadros fijos (`_physics_process`, 60 por
segundo) aunque la pantalla vaya a otra velocidad, y todo se multiplica por `dt`. **Demostración:**
F3 a 30, 60 y 144, salto, y el panel dice la misma altura (las pruebas automáticas lo miden:
1.60 m en los tres).

> **Pregunta probable:** ¿qué pasa si el piso desaparece? — `is_on_floor()` se vuelve falso y la
> gravedad empieza a sumar; cae con la misma parábola.

## 3. Cámara en perspectiva que sigue al personaje

**Perspectiva.** Es una `Camera3D` con campo de visión (`fov` = 65°). Al proyectar a la pantalla,
cada punto se divide entre su distancia a la cámara: lo lejano se ve más chico.

**Dónde va.** Atrás (`distancia`) y arriba (`altura`) del personaje. Ese desplazamiento lo giro con
la **matriz de rotación en Y**, `Basis(Vector3.UP, ángulo)`:

```
[ cos θ   0   sin θ ]   [ 0         ]
[   0     1     0   ] × [ altura    ]
[ −sin θ  0   cos θ ]   [ distancia ]
```

Q / E (o arrastrar el mouse) cambian θ.

**Suavizado con dt (lo central).** Cada cuadro la cámara recorre la fracción
**t = 1 − e^(−suavidad·dt)** de lo que le falta (`lerp`). ¿Por qué no un t fijo como 0.1? Porque
con t fijo, a 144 FPS se acercaría 144 veces por segundo y a 30 solo 30: iría más rápido con más
FPS. Con la exponencial, dos cuadros de dt/2 equivalen a uno de dt: e^(−k·dt/2) · e^(−k·dt/2) =
e^(−k·dt). Después de un tiempo T le falta siempre la fracción **e^(−suavidad·T)**, a cualquier
FPS. Las pruebas lo miden: tras 0.5 s le falta 0.0498 (= e^−3) a 30, 60 y 144.

**Mirar.** `look_at(punto, arriba)` arma la matriz de rotación de la cámara: su −Z apunta al pecho
del personaje (`mira_a_altura`) y su Y queda lo más cerca posible de «arriba». Por dentro:
adelante = normalizar(objetivo − posición); derecha = arriba × adelante (producto cruz);
arriba real = adelante × derecha.

## 4. Animación por cuadros clave

**Cómo está hecho.** El modelo son piezas (`MeshInstance3D`) colgadas de **pivotes** (`Node3D`):
hombros y caderas. La animación gira los pivotes y la extremidad se mueve con ellos, porque en la
**jerarquía** la transformación global del hijo es la del padre multiplicada por la suya:
`global_hijo = global_padre × local_hijo`.

**Cuadros clave.** Cada animación del `AnimationPlayer` tiene **pistas** (una propiedad de un nodo,
p. ej. `PiernaIzq:rotation:x`), y cada pista, cuadros clave (tiempo → valor). Godot **interpola**
entre ellos con una curva cúbica (suave):

| Animación | Duración | Qué se mueve |
|---|---|---|
| quieto | 2.0 s, en ciclo | la cadera sube 1.5 cm (respira) y los brazos se mecen |
| caminar | 0.8 s, en ciclo | piernas ±0.5 rad, brazos al revés ±0.4, la cadera sube en cada paso |
| correr | 0.5 s, en ciclo | piernas ±0.9, brazos ±0.8, cuerpo inclinado −0.18 rad |
| saltar | 0.3 s, una vez | rodilla arriba, brazos arriba |

Pierna y brazo del mismo lado van al revés, como al caminar de verdad. Rotar el pivote +x lleva el
pie hacia −Z (adelante).

**Cuál toca.** `_elegir_animacion()`: en el aire → saltar; en el piso según la rapidez horizontal:
más de `umbral_correr` (5.5 m/s) → correr; más de 0.3 → caminar; si no, quieto. Al cambiar, mezcla
0.15 s (`play(nombre, 0.15)`). Además, la velocidad de la animación sigue a la del personaje
(`speed_scale`), para que los pies no «patinen».

---

## Hechizo Mutador — cambios en vivo

Todo lo de abajo se cambia en el **Inspector** (los `@export`) o en una línea. Probar con F5.

| Me piden | Qué cambio | Qué demuestro |
|---|---|---|
| Duplica la velocidad de la cámara sin que cambie con los FPS | Nodo **Camara** → `suavidad`: 6 → **12** | F3 a 30 y a 144: llega igual de rápido. Le falta e^(−12·T) en vez de e^(−6·T) |
| Haz el salto más corto sin tocar la gravedad | Nodo **Personaje** → `altura_salto`: 1.6 → **0.8** | El panel dice «Último salto: 0.80 m». v₀ sale sola de √(2·g·h) |
| Cambia la animación de caminar a correr según la velocidad | Ya pasa: `umbral_correr` en `_elegir_animacion()`. Para que corra antes: `umbral_correr` 5.5 → **4.5** y `velocidad_caminar` 4 → 5 | Al acelerar pasa de caminar a correr sola |
| Cámara más lejos o más alta | Camara → `distancia` / `altura` | La matriz de rotación sigue girando el nuevo desplazamiento |
| Más o menos perspectiva | Camara → `fov` (65 → 90 = más «ojo de pez») | Con más fov entra más escena y lo lejano se ve más chico |
| Caminar más lento / correr más rápido | Personaje → `velocidad_caminar` / `velocidad_correr` | El panel muestra la rapidez nueva; en diagonal sigue igual |
| Que voltee más rápido | Personaje → `giro`: 12 → 24 | Mismo suavizado exponencial que la cámara |
| Pasos más amplios | En `AnimationPlayer` → caminar → pistas de `PiernaIzq`/`PiernaDer`: 0.5 → 0.7 | Interpolación entre los cuadros clave nuevos |
| Doble salto | Ver abajo | |

**Doble salto (por si lo piden):** en `personaje.gd`, una variable `var saltos := 0`; en el piso
`saltos = 0`; al saltar, en vez de `is_on_floor() and …` usar `saltos < 2 and …` y sumar 1.

---

## Cómo lo verifiqué

- **Pruebas automáticas** (sin ventana): `godot --headless --path . --script res://pruebas/prueba_personaje.gd`.
  Miden con números: rapidez recta = diagonal, salto de la misma altura a 30/60/144, cámara que
  llega igual a cualquier FPS, que «adelante» es hacia donde mira la cámara y las animaciones.
- **Jugando:** con el panel (F3/F1) a la vista.

## Cómo se junta con Mundo y Juego (ya está hecho en `main.tscn`)

- **Mundo (Duran):** el terreno es un `StaticBody3D` con la colisión sacada de su propia malla
  (`create_trimesh_shape()`); el personaje lo pisa con `move_and_slide()`. Las laderas llegan a
  39° y `floor_max_angle` (45°) deja subirlas.
- **Juego (Isaac):** el Personaje está en el grupo **`jugador`**. Los cristales (`Area3D`) lo
  detectan con `body_entered`; los erizos con `overlaps_body()`. Cuando un erizo te golpea,
  `juego.gd` cambia tu `velocity` (el empujón) y tu propio código lo frena con `aceleracion · dt`.
  Fuera de JUGANDO el juego se pausa y tu personaje se congela.
- Si caes al agua, `juego.gd` te regresa al inicio y acomoda la cámara con `_posicion_deseada()`,
  tu misma función.
