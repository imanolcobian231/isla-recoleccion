# Lo que va en la plataforma (borradores — revísalos y escríbelos con tus palabras)

## 3. El avance jugable (semana 15)

- **Enlace:** el de la versión web publicada (GitHub Pages o itch.io), o el del repositorio.
- Marca **«El personaje se mueve por la escena»** y **«La escena se ve»** solo después de abrir el
  enlace en una ventana privada y mover al personaje tú mismo.

## 5. Dónde te atoraste

Tiene que ser lo que te pasó a ti. Para que tengas material, esto sí pasó al construir tu parte:

- **Godot no encontraba el tipo de la cámara.** Al agregar `class_name CamaraSeguidora`, la prueba
  falló con «Could not find type "CamaraSeguidora"». Hubo que volver a importar el proyecto para
  que Godot registrara la clase.
- **Al correr, la rapidez salía en 6 m/s en vez de 7.5.** No era el personaje: venía de la
  diagonal y se estaba rozando con una plataforma. Se probó en línea recta y dio 7.50.

(No pasó, pero es una decisión que puedes explicar: la gravedad se resta en dos mitades, antes y
después de mover, para que el salto mida lo mismo a cualquier cuadro por segundo. Restándola de
golpe después de mover, la teoría dice que a 30 cuadros/s subiría unos centímetros de más; si
quieres contarlo como atasco, pruébalo tú: cambia a una sola resta y mira el panel con F3.)

## 6. Uso de IA

Borrador honesto (ajústalo a lo que tú hagas al revisarlo):

- **¿Qué le preguntaste?** Le pedí a Claude (IA) que hiciera mi parte del proyecto, Personaje, en
  Godot 4: movimiento con teclado normalizado, salto con gravedad que no dependa de los FPS,
  cámara que sigue al personaje suavizada con dt y una animación por cuadros clave, explicando la
  matemática.
- **¿Qué respondió?** El código (`personaje.gd`, `camara.gd`), la escena del personaje con 4
  animaciones (quieto, caminar, correr, saltar), un panel de depuración, una prueba automática y
  una guía que explica vectores, normalización, la matriz de rotación de la cámara, el suavizado
  exponencial y la fórmula del salto v₀ = √(2·g·h).
- **¿Qué aceptaste o rechazaste?** (Escribe lo que de verdad decidas al revisarlo; por ejemplo, si
  cambias la velocidad, la altura del salto o los colores.)
- **¿Cómo lo verificaste?** Corrí la prueba automática (16 de 16: diagonal y recto a 4.00 m/s,
  salto de 1.60 m a 30, 60 y 144 cuadros/s, cámara que llega igual a cualquier FPS), jugué con el
  panel (F3) y cambié valores para ver el efecto: `suavidad` 12 y `altura_salto` 0.8.
  **Hazlo tú antes de escribirlo**, para que sea cierto.

## Si el equipo usa lo de Mundo y Juego

La IA también programó `mundo/` (Duran) y `juego/` (Isaac) a petición tuya. Cada uno tiene que
decirlo en **su** etapa 6 y defender su parte con su guía (`mundo/DEFENSA.md`,
`juego/DEFENSA.md`). En la tuya puedes agregar: «También le pedí que hiciera las partes de Mundo
y Juego para tener el juego completo; mis compañeros las revisaron y las defienden ellos».
(Escríbelo solo si así pasa.)
