// Prueba la exportación web como la abriría el maestro: sirve export/web y la abre en Edge,
// entra al juego con Enter, juega con el teclado (caminar, correr, saltar, pausa, F2, girar la cámara) y toma capturas.
// Uso: node pruebas/prueba_web.cjs [carpeta-capturas]   (necesita puppeteer-core: npm i puppeteer-core)
const http = require('http'), fs = require('fs'), path = require('path')
const puppeteer = require(process.env.PUPPETEER || 'puppeteer-core')
const WEB = path.join(__dirname, '..', 'export', 'web')
const SALIDA = process.argv[2] || path.join(__dirname, '..', 'export', 'capturas')
fs.mkdirSync(SALIDA, { recursive: true })
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' }
const espera = (ms) => new Promise((r) => setTimeout(r, ms))

const srv = http.createServer((req, res) => {
  const f = path.join(WEB, decodeURIComponent(req.url.split('?')[0]) === '/' ? 'index.html' : decodeURIComponent(req.url.split('?')[0]))
  if (!f.startsWith(WEB) || !fs.existsSync(f)) { res.writeHead(404); return res.end() }
  res.writeHead(200, { 'Content-Type': tipos[path.extname(f)] || 'application/octet-stream' })
  fs.createReadStream(f).pipe(res)
})
srv.listen(0, async () => {
  const url = `http://localhost:${srv.address().port}/`
  const b = await puppeteer.launch({
    executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', headless: true,
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  })
  const errores = []
  let fallas = 0
  const ok = (n, c, d = '') => { if (!c) fallas++; console.log(`${c ? 'PASA ' : 'FALLA'} ${n}${c ? '' : '  - ' + d}`) }
  try {
    const p = await b.newPage()
    await p.setViewport({ width: 1280, height: 720 })
    p.on('pageerror', (e) => errores.push(e.message))
    p.on('console', (m) => { if (m.type() === 'error') errores.push(m.text()) })
    await p.goto(url, { waitUntil: 'load' })
    // Arrancó cuando el canvas ya no muestra la pantalla de carga (el estado de Godot)
    const t0 = Date.now()
    let listo = false
    while (Date.now() - t0 < 90000 && !listo) {
      await espera(1000)
      listo = await p.evaluate(() => { const s = document.getElementById('status'); return !s || getComputedStyle(s).visibility === 'hidden' || s.style.display === 'none' || s.style.visibility === 'hidden' })
    }
    ok(`El juego arranca en el navegador (${((Date.now() - t0) / 1000).toFixed(0)} s)`, listo)
    await espera(3000)
    await p.click('canvas')
    await p.screenshot({ path: path.join(SALIDA, '1-inicio.png') })
    await p.keyboard.press('Enter'); await espera(800)
    await p.screenshot({ path: path.join(SALIDA, '2-jugando.png') })
    await p.keyboard.down('KeyW'); await espera(1500)
    await p.screenshot({ path: path.join(SALIDA, '3-caminando.png') })
    await p.keyboard.down('ShiftLeft'); await espera(1200)
    await p.keyboard.press('Space'); await espera(250)
    await p.screenshot({ path: path.join(SALIDA, '4-corriendo-y-saltando.png') })
    await p.keyboard.up('ShiftLeft'); await p.keyboard.up('KeyW')
    await espera(1000)
    await p.keyboard.press('KeyP'); await espera(800)
    await p.screenshot({ path: path.join(SALIDA, '5-pausa.png') })
    await p.keyboard.press('Enter'); await espera(500)
    await p.keyboard.press('F2')
    await p.keyboard.down('KeyQ'); await espera(1200); await p.keyboard.up('KeyQ')
    await espera(800)
    await p.screenshot({ path: path.join(SALIDA, '6-curvas-y-camara.png') })
    ok('Sin errores en la consola', !errores.length, errores.join(' | ').slice(0, 500))
  } finally {
    await b.close(); srv.close()
    console.log(fallas ? `${fallas} falla(s)` : 'todo bien')
  }
})
