# Isla de recolección — Graficación · Proyecto final

Juego 3D en **Godot 4.7** (renderizador *Compatibility*, para que corra en el navegador).
Equipo de 3: **Duran** (Mundo), **Imanol Cobian** (Personaje), **Isaac Méndez Navarrete** (Juego).

## Lo que hay hoy (avance jugable, semana 15)

| Carpeta | Qué es | De quién |
|---|---|---|
| `personaje/` | El personaje: movimiento normalizado, salto con gravedad, cámara suavizada con `dt`, animaciones por cuadros clave y un panel de depuración. **`personaje/DEFENSA.md`** explica cada pieza. | Imanol (Personaje) |
| `mundo_provisional/` | Piso, plataformas, rampa y mar **solo para probar** el personaje. Se reemplaza por la isla de Mundo. | provisional |
| `main.tscn` | Escena principal: cielo, sol con sombras, mundo, personaje, cámara y panel. | |
| `pruebas/` | Prueba automática del personaje (números, sin ventana). | Imanol |

Falta (entrega final): la isla de **Mundo** (terreno con `ArrayMesh`, fractal, materiales, luces,
shader) y lo de **Juego** (10 objetos, 2 obstáculos con curva Bézier o B-spline, HUD, ganaste y
perdiste).

## Controles

WASD o flechas: caminar · **Shift**: correr · **Espacio**: saltar · **Q / E** o arrastrar el mouse:
girar la cámara · **F3**: cuadros por segundo de la física (30 / 60 / 144) · **F1**: panel.

## Abrir y correr

1. Godot 4.7 → *Importar* → elegir `project.godot`.
2. **F5** para jugar.

Prueba automática del personaje:

```
godot --headless --path . --script res://pruebas/prueba_personaje.gd
```

## Exportar a web

*Proyecto → Exportar… → Web* (ya configurado, **sin hilos**: funciona en GitHub Pages e itch.io
sin cabeceras especiales) → exporta a `export/web/index.html`. Se publica esa carpeta (GitHub
Pages, o en itch.io comprimida en `.zip` como «HTML»).
