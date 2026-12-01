# Isla de recolección — Graficación · Proyecto final

Juego 3D en **Godot 4.7** (renderizador *Compatibility*, para que corra en el navegador).
Equipo de 3: **Duran** (Mundo), **Imanol Cobian** (Personaje), **Isaac Méndez Navarrete** (Juego).

**Cómo se juega:** recoge los **12 cristales** de la isla antes de que se acaben los **2:30**.
Tres erizos ruedan por curvas (una Bézier y dos B-spline): si te tocan pierdes una vida (tienes 3).
Dos cristales flotan alto y hay que saltar. Si caes al agua vuelves a la playa.

| Carpeta | Qué es | De quién | Guía para la defensa |
|---|---|---|---|
| `mundo/` | La isla: terreno con `ArrayMesh`, árboles fractales, materiales y textura, sol, fogata y cielo, shaders de agua y de bandas de luz | Duran (Mundo) | **`mundo/DEFENSA.md`** |
| `personaje/` | Movimiento normalizado, salto con gravedad, cámara suavizada con `dt`, animaciones por cuadros clave y panel de depuración | Imanol (Personaje) | **`personaje/DEFENSA.md`** |
| `juego/` | Cristales, erizos sobre curvas Bézier y B-spline, colisiones, HUD dibujado con primitivas y estados | Isaac (Juego) | **`juego/DEFENSA.md`** |
| `main.tscn` | Escena principal: junta las tres partes | | |
| `pruebas/` | Pruebas automáticas y la escena plana donde se probó el personaje | | |

> **Uso de IA:** el código de las tres partes lo escribió una IA (Claude) a pedido del equipo, y
> cada quien lo revisa, lo prueba y lo defiende. Cada integrante debe documentarlo en la etapa 6
> («qué le preguntaste, qué respondió, qué aceptaste, cómo lo verificaste»).

## Controles

| Tecla | Qué hace |
|---|---|
| **Enter** | Empezar · seguir · jugar otra vez |
| **WASD** o flechas | Caminar (relativo a la cámara) |
| **Shift** | Correr |
| **Espacio** | Saltar |
| **Q / E** o arrastrar el mouse | Girar la cámara |
| **P** | Pausa |
| **F2** | Ver los puntos de control y el polígono de las curvas (Juego) |
| **F1** | Panel del personaje · **F3** cambia los cuadros por segundo de la física (30 / 60 / 144) |

## Abrir y correr

1. Godot 4.7 → *Importar* → elegir `project.godot`.
2. **F5** para jugar.

Pruebas automáticas (sin ventana):

```
godot --headless --path . --script res://pruebas/prueba_personaje.gd    # 16 comprobaciones
godot --headless --path . --script res://pruebas/prueba_mundo_juego.gd   # 32 comprobaciones
```

Capturas desde varios puntos de vista (con ventana): `godot --path . --script res://pruebas/captura.gd`
→ `export/capturas/`.

## Exportar a web

*Proyecto → Exportar… → Web* (ya configurado, **sin hilos**: funciona en GitHub Pages e itch.io
sin cabeceras especiales) → exporta a `export/web/index.html`. Se publica esa carpeta (GitHub
Pages, o en itch.io comprimida en `.zip` como «HTML»). Para probarla en el navegador:
`node pruebas/prueba_web.cjs` (necesita `puppeteer-core`).
