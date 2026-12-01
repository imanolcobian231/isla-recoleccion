# Mundo — guía para la defensa (Duran)

Rol: **Mundo** — «la isla: lo que se ve y cómo se ilumina».

> **Uso de IA (léelo primero).** Esta parte la programó una IA (Claude) a pedido del equipo. El
> curso lo permite **si se documenta**: en la etapa 6 di qué le pidieron, qué entregó, qué
> cambiaste tú y cómo lo verificaste. Antes de defender: lee cada archivo de `mundo/`, corre la
> prueba (abajo) y haz tú cada cambio de la tabla del Hechizo Mutador. En la defensa explicas tú,
> no la IA.

| Pieza | Archivo · función |
|---|---|
| 1. Terreno con malla propia (`ArrayMesh`) | `terreno.gd` · `construir()`, `altura()`, `normal()` |
| 2. Decoración fractal con regla recursiva | `arbol_fractal.gd` · `_rama()` (7 árboles en `mundo.tscn` → `Arboles`) |
| 3. Materiales propios: color, brillo y textura | `materiales/*.tres` y `texturas/suelo.png` |
| 4. Luces con sombras | `mundo.tscn` → `Sol`, `Ambiente`; `fogata.tscn` → `Luz` (`fogata.gd`) |
| 5. Shader escrito a mano | `agua.gdshader` (agua que se mueve) y `bandas.gdshader` (bandas de luz en las hojas) |

---

## 1. Terreno con malla propia

La isla **no** es una primitiva de Godot: es una cuadrícula de vértices que armo yo.

- **Cuadrícula:** 100 × 100 m partidos en `DIVISIONES = 120` cuadritos por lado →
  (120 + 1)² = **14 641 vértices**. El vértice de la fila `f` y columna `c` es el número
  `f · 121 + c` en el arreglo.
- **Triángulos:** cada cuadrito con esquinas `a` (arriba izq.), `b = a + 1`, `c = a + 121`,
  `d = c + 1` se parte en dos: `(a, b, c)` y `(b, d, c)` → 2 · 120² = **28 800 triángulos**.
  Godot dibuja la cara de enfrente cuando los vértices van **en el sentido del reloj**; si los
  volteo, la isla se vuelve invisible desde arriba.
- **Altura** `altura(x, z)` — suma de funciones:
  - **Isla:** `d` = distancia al centro / 40 m. `smoothstep(0.55, 1, d)` vale 0 adentro y 1 en la
    orilla, con curva en «S» (3t² − 2t³) para que la playa sea suave.
  - **Lomas:** `0.8·sen(0.13x)·cos(0.11z) + 0.4·sen(0.31x + 1.3)·sen(0.27z + 0.4)` (ondas de
    distinto tamaño).
  - **Cerro:** campana de Gauss `5.5 · e^(−((x − 14)² + (z + 12)²) / 120)`: 5.5 m en (14, −12).
  - Al final `lerp(−3, isla, máscara)`: afuera es fondo de mar a −3 m.
- **Normal** `normal(x, z)` con **diferencias finitas**: dos vectores sobre la superficie
  (`hacia_x` = un pasito en x con lo que sube el piso, `hacia_z` igual en z) y su **producto
  cruz** `hacia_z × hacia_x`, que es perpendicular a los dos. Se normaliza (largo 1). Sin
  normales la luz no sabría hacia dónde mira cada parte.
- **Color por vértice:** arena abajo, pasto arriba y **roca en lo empinado**. Lo empinado sale de
  la normal: `n.y` es el **coseno del ángulo con la vertical** (1 = plano, 0 = pared).
- **UV:** `(x, z) / 4` → la textura se repite cada 4 m.
- **Colisión:** la misma malla, `create_trimesh_shape()` (triángulos de colisión), para que el
  personaje camine encima. La pendiente máxima de la isla es 39° y el personaje sube hasta 45°.

## 2. Árbol fractal (regla recursiva)

`_rama(base, largo, radio, nivel)`:

1. Dibuja un tronco (cilindro de 7 lados) a lo largo del eje Y de `base`.
2. Si `nivel == 0` → **caso base**: pone una esfera de hojas y termina.
3. Si no: en la punta salen `ramas` = 3 hijas. Cada hija es **la misma regla** con `nivel − 1`,
   `largo · 0.7` y `radio · 0.7`.

La orientación de cada hija es una **multiplicación de matrices**:
`punta.basis · Basis(ARRIBA, giro) · Basis(DERECHA, inclinación)` → primero se reparte alrededor
del eje de la madre (giro = 360° · i / 3) y luego se abre `angulo` = 34°. Como se multiplica por
la base de la madre, cada rama hereda la orientación de todas las de abajo.

**Cuántas ramas:** 1 + 3 + 9 + 27 + 81 = (3⁵ − 1) / (3 − 1) = **121 ramas y 3⁴ = 81 hojas**
(serie geométrica). Un nivel más **multiplica las hojas por 3** (243). La altura no crece sin
límite: 2 · (1 + 0.7 + 0.7² + …) < 2 / (1 − 0.7) ≈ 6.7 m.
`semilla` mueve un poco los ángulos (números aleatorios con semilla fija) para que los 7 árboles
no salgan iguales. Solo el tronco tiene colisión (`_colision_del_tronco()`).

## 3. Materiales (color, brillo y textura)

| Material | Color | Brillo | Textura / extra |
|---|---|---|---|
| `suelo.tres` | el color de cada vértice | `roughness` 0.95 (mate) | **`texturas/suelo.png`** (128 × 128, se repite cada 4 m, con mipmaps). Color final = color del vértice × textura |
| `tronco.tres` | café, HSV(0.07, 0.55, 0.36) | 0.9 | — |
| `cristal.tres` | cian | `roughness` 0.05 + `metallic` 0.3: brillo chico y fuerte | `emission`: brilla un poco solo |
| `erizo.tres`, `piedra.tres` | morado / gris | 0.45 / 0.8 | — |
| `fuego.tres` | naranja | sin luz (`unshaded`) | — |
| `hojas.tres`, `agua.tres` | | | mis shaders |

**Brillo:** `roughness` es qué tan áspera es la superficie. Baja = el reflejo del sol es un punto
chico y fuerte (cristal, agua); alta = se reparte y no hay brillo (pasto).
**La textura** se generó con ruido (`FastNoiseLite`, versión que se repite sin costura) más un
grano aleatorio, y se guardó como PNG.

## 4. Luces y sombras

| Luz | Qué es | Qué hace aquí |
|---|---|---|
| **Sol** (`DirectionalLight3D`) | Rayos paralelos: solo importa su **dirección** (su rotación) | Ilumina toda la isla y da las sombras largas de árboles, personaje y erizos. Sombras hasta 70 m |
| **Fogata** (`OmniLight3D`) | Sale de un **punto** hacia todos lados y se debilita con la distancia; a 9 m (`omni_range`) ya no ilumina | Luz naranja con sombras que parpadea: `energía · (1 + 0.3 · f)`, con `f` = suma de 3 senos; el tiempo se suma con `dt` |
| **Cielo** (`WorldEnvironment`) | Luz **ambiental**: llega de todas direcciones | Aclara las partes en sombra (energía 0.3). También la **bruma**: lo lejano se mezcla con el horizonte (`1 − e^(−0.0015·distancia)`) |

Cuánta luz recibe una cara: **ley de Lambert**, `brillo = N · L = cos θ` (θ = ángulo entre la
normal y la dirección de la luz). De frente cos 0° = 1; de lado cos 90° = 0.

## 5. Shaders escritos a mano

**`agua.gdshader`** (en el plano `Agua` de 480 × 480 m):
- `vertex()`: cada vértice sube y baja con **dos olas**. Una ola que avanza en la dirección `d`:
  `y = A · sen(k · (d · p) + ω · t)`, con `k = 2π / largo`. `d · p` (producto punto) es cuánto
  avanzó el punto en la dirección de la ola. Dos direcciones y largos distintos (9 m y 5.5 m) para
  que no se forme una cuadrícula.
- La **normal** sale de las **derivadas**: si `y = f(x, z)`, la normal es
  `normalizar(−∂f/∂x, 1, −∂f/∂z)`. La derivada de `sen(u)` es `cos(u) · u′`.
- `fragment()`: color entre profundo y claro según la altura de la ola; `ROUGHNESS` 0.15 para
  que el sol brille en el agua.

**`bandas.gdshader`** (en las hojas): toma Lambert `d = N · L` (por la sombra, `ATTENUATION`) y lo
**cuantiza**: `floor(d · bandas) / (bandas − 1)` → con 2 bandas solo hay luz o sombra, estilo
caricatura. La función `light()` se llama una vez por cada luz.

---

## Hechizo Mutador — cambios en vivo

Abrir `mundo/mundo.tscn` o `main.tscn`, cambiar en el **Inspector** y probar con **F5**.

| Me piden | Qué cambio | Qué demuestro |
|---|---|---|
| Malla más burda / más fina | `terreno.gd` → `DIVISIONES` 120 → **30** | Se ven las facetas: 31² = 961 vértices, 2 · 30² = 1800 triángulos |
| Cerro más alto | `terreno.gd` → en `altura()`, `5.5` → **8** | La campana de Gauss sube; la prueba avisa si la pendiente pasa de 45° |
| Árbol más complejo | Un `Arbol` → `niveles` 4 → **5** | Hojas × 3 (81 → 243): crecimiento geométrico |
| Árbol más abierto / más chico | `angulo` 34 → **60**; `escala` 0.7 → **0.5** | La regla es la misma, cambian los números |
| Árbol de 2 ramas | `ramas` 3 → **2** | 1 + 2 + 4 + 8 + 16 = 31 ramas |
| Más bandas de luz | `materiales/hojas.tres` → `bandas` 2 → **4** (con 1 = Lambert normal) | 4 tonos en vez de 2 |
| Olas más grandes / más cortas | `materiales/agua.tres` → `altura_ola` 0.12 → **0.4**; `largo_ola` 9 → **4** | La normal se recalcula sola con la derivada |
| Atardecer | `Sol` → girarlo hacia el horizonte y `light_color` naranja | Sombras más largas (el ángulo es más bajo) |
| Apagar sombras | `Sol` → `shadow_enabled` off | Lo que aporta cada luz |
| Fogata más grande / luz fija | `Fogata/Luz` → `omni_range` 9 → **15**; `Fogata` → `parpadeo` 0.3 → **0** | Alcance y parpadeo |
| Textura más repetida | `terreno.gd` → `Vector2(x, z) / 4.0` → **/ 1.0** | Se repite cada 1 m (UV) |
| Cristal mate | `materiales/cristal.tres` → `roughness` 0.05 → **0.8** | Desaparece el brillo |

## Cómo lo verifiqué

`godot --headless --path . --script res://pruebas/prueba_mundo_juego.gd` (32 comprobaciones). Lo
de Mundo: 14 641 vértices y 28 800 triángulos; la normal es perpendicular al piso (producto punto
0) y mide 1; la isla está arriba del agua y el fondo abajo; pendiente máxima 39° < 45°; el árbol
de nivel 4 tiene 121 ramas y 81 hojas, y el de nivel 5 tiene 364 y 243.
