// Runs the app in the page: hands it the notes and what the visitor does, paints what it draws, and keeps the changes.
import { EV } from './abi.js'
import { openWindow } from './window.js'
import { FACES, fontOf, paint, setPen } from './paint.js'
import { access } from './access.js'
import { Shared, SPREAD_MS } from './tabs.js'

const KEPT = 'bloodstone-notes'
const FIRST_NOTE = 'Home.md'
const GROUND = '#120b0d' // `ground` in lib/theme
const CTRL = 1, SHIFT = 2, ALT = 4 // the app hears Ctrl, and Command on a Mac, as the same key
const NEWS = { keep: 1, link: 2, copied: 4, moved: 8, hand: 16, graph: 32, asks: 64, zooms: 128 } // see `news` in in_browser.blood
const KEYS = {
  Tab: 9, Enter: 13, Escape: 27, Backspace: 127, ArrowUp: 0xf700, ArrowDown: 0xf701, ArrowLeft: 0xf702, ArrowRight: 0xf703,
  F2: 0xf705, Delete: 0xf728, Home: 0xf729, End: 0xf72b, PageUp: 0xf72c, PageDown: 0xf72d,
}
// With Ctrl these stay the browser's: reload, tabs, windows, the address, zoom.
const BROWSERS = new Set(['r', 't', 'w', 'l', 'q', '+', '-', '='])

// There Option writes signs, and Ctrl with a click is the right button.
const MAC = /mac|iphone|ipad/i.test(navigator.userAgentData?.platform ?? navigator.platform)

const $ = id => document.getElementById(id)
const canvas = $('app'), pen = canvas.getContext('2d'), touchKeys = $('touch-keys')
const buttons = { new: $('new'), search: $('search'), graph: $('graph'), reset: $('reset') }
const encoder = new TextEncoder(), decoder = new TextDecoder()

let app = null, wasm, examples, widths, rises, frame = null
let width = 0, height = 0, scale = 1
let shared = null, joining = 0, tidying = 0
let raf = 0, timer = 0, keeping = 0, busyUntil = 0
const tell = access($('controls'), $('reading'), (x, y) => { move(x, y); step(EV.down, 0, x * 16, y * 16); step(EV.up, 0, x * 16, y * 16); canvas.focus() })

function fail(err) {
  console.error(err)
  cancelAnimationFrame(raf); clearTimeout(timer)
  app = null
  for (const b of Object.values(buttons)) b.disabled = b !== buttons.reset
  $('status').textContent = `The app stopped: ${err.message}. Reload the page, or press Reset to start again with the example notes.`
}

// --- Talking to the functions web/in_browser.blood adds to Blood's own.

function give(data, fn) {
  return app.ask((e, handle, alloc) => {
    const at = alloc(Math.max(1, data.length))
    new Uint8Array(e.memory.buffer, at, data.length).set(data)
    try { return fn(e, handle, at) } finally { e.blood_free(at, Math.max(1, data.length)) }
  })
}
function hear(what) {
  return app.ask((e, handle, alloc) => {
    const size = e.tell(handle, what) >>> 0
    if (!size) return ''
    const at = alloc(size)
    try { return decoder.decode(new Uint8Array(e.memory.buffer, at, e.read_said(handle, at, size) >>> 0)) } finally { e.blood_free(at, size) }
  })
}

/** How wide each letter is, asked in the order of rich.Advances.new. */
function measure() {
  setPen(pen)
  const at = 100, letter = (face, c) => { pen.font = fontOf(16 + face, at); return pen.measureText(String.fromCodePoint(c)).width / at }
  rises = FACES.map((_, f) => { pen.font = fontOf(16 + f, at); const m = pen.measureText('x'); return (m.fontBoundingBoxAscent - m.fontBoundingBoxDescent) / 2 / at })
  const all = [...rises], math = FACES.length - 1
  for (let f = 0; f < FACES.length; f++) for (let c = 32; c < 0x250; c++) if (c < 127 || c >= 160) all.push(letter(f, c))
  for (const [from, to] of [[0x370, 0x3ff], [0x2010, 0x2060], [0x2100, 0x214f], [0x2190, 0x21ff], [0x2200, 0x22ff], [0x2308, 0x230b], [0x27e8, 0x27e9], [0x2a00, 0x2a10], [0x1d400, 0x1d7ff]])
    for (let c = from; c <= to; c++) all.push(letter(math, c))
  return new Uint8Array(new Float32Array(all).buffer)
}

// --- Frames.

function step(kind = 0, mods = 0, a = 0, b = 0) {
  if (!app) return
  try {
    frame = app.step(performance.now(), kind, mods, Math.round(a), Math.round(b))
    paint(pen, frame, width, height, scale, GROUND, rises)
    tell(frame)
    const news = app.ask((e, handle) => e.news(handle))
    frame.news = news
    if (news & (NEWS.keep | NEWS.moved)) keeping ||= setTimeout(keep, 300)
    if (news & NEWS.link) window.open(hear(1), '_blank', 'noopener')
    if (news & NEWS.copied) navigator.clipboard?.writeText(hear(2)).catch(() => {})
    canvas.style.cursor = news & NEWS.hand ? 'pointer' : ''
    const title = hear(3)
    document.title = title ? `${title} – Bloodstone` : 'Bloodstone'
  } catch (err) { return fail(err) }
  if (kind) busyUntil = performance.now() + 3000
  cancelAnimationFrame(raf); clearTimeout(timer)
  // The app saves and loads a little after it was touched, and has no thread to do so. Later nothing runs.
  const now = performance.now(), { kind: wake, deadline } = frame.wakeup
  if (wake === 'now') raf = requestAnimationFrame(() => step())
  else {
    const waits = [...(wake === 'at' ? [Math.max(0, deadline - now)] : []), ...(now < busyUntil ? [100] : [])]
    if (waits.length) timer = setTimeout(() => step(), Math.min(...waits))
  }
}

const store = {
  get(key) { try { return localStorage.getItem(key) } catch { return null } },
  set(key, text) { localStorage.setItem(key, text) },
  drop(key) { try { localStorage.removeItem(key) } catch {} },
  keys() { try { return Object.keys(localStorage) } catch { return [] } },
}
const inApp = {
  vault: () => JSON.parse(hear(0)),
  take(news) {
    const data = encoder.encode(JSON.stringify(news))
    if (!give(data, (e, handle, at) => e.take_notes(handle, at, data.length))) throw Error('the notes of another tab could not be read')
    step()
  },
}

/** One tab after another, where the browser can do that. Without it, the steps in tabs.js repair what one tab overwrote. */
const inTurn = fn => (navigator.locks ? navigator.locks.request(KEPT, fn) : Promise.resolve().then(fn)).catch(fail)

function keep() {
  clearTimeout(keeping)
  keeping = 0
  if (!app) return
  shared.note(true)
  inTurn(() => write(true))
}

function write(wanted) {
  joining = 0
  if (!app) return
  const status = $('status')
  let wrote = false
  try { wrote = shared.agree(wanted); if (wrote && status.dataset.full) { delete status.dataset.full; status.textContent = '' } }
  catch (err) {
    if (!(err instanceof DOMException)) throw err
    status.dataset.full = '1'; status.textContent = 'This browser does not keep the changes. They are lost when you leave.'
  }
  if (wrote) tidying ||= setTimeout(tidy, SPREAD_MS)
}

function tidy() {
  inTurn(() => {
    tidying = 0
    if (!app) return
    let more = true
    try { more = shared.tidy() } catch (err) { if (!(err instanceof DOMException)) throw err }
    if (more) tidying ||= setTimeout(tidy, SPREAD_MS)
  })
}

/** Another tab wrote something. What the common text lacks is put in soon, if that tab does not do it. */
function join() {
  if (!app) return
  try { if (shared.look()) joining ||= setTimeout(() => inTurn(() => write(false)), 300) } catch (err) { fail(err) }
}

function resize() {
  const box = canvas.getBoundingClientRect(), next = Math.min(devicePixelRatio || 1, 3)
  if (!box.width || !box.height || (box.width === width && box.height === height && next === scale && canvas.width === Math.round(width * scale))) return
  width = box.width; height = box.height; scale = next
  canvas.width = Math.round(width * scale); canvas.height = Math.round(height * scale)
  step(EV.resize, 0, width * 16, height * 16)
}

// --- Opening.

async function open() {
  const box = canvas.getBoundingClientRect()
  app = await openWindow(wasm, box.width, box.height, matchMedia('(prefers-reduced-motion: reduce)').matches)
  give(widths, (e, handle, at) => e.set_width(handle, at, widths.length / 4))
  const load = vault => {
    const data = encoder.encode(JSON.stringify({ notes: vault.notes, folders: vault.folders ?? [], open: vault.open, saved: vault.saved ?? null, reads: false }))
    const wall = BigInt(Math.round(Date.now() - performance.now())) * 1000000n, zone = BigInt(-60 * new Date().getTimezoneOffset())
    return give(data, (e, handle, at) => e.open_vault(handle, wall, zone, at, data.length))
  }
  shared = new Shared(store, KEPT, Math.random().toString(36).slice(2) + Date.now().toString(36), examples, inApp)
  const vault = shared.open()
  if ((!vault || !load({ open: FIRST_NOTE, ...vault })) && !load({ notes: examples, open: FIRST_NOTE })) throw Error('the notes could not be read')
  width = 0
  resize()
  if (!app) return
  for (const b of Object.values(buttons)) b.disabled = false
  $('status').textContent = ''
  join()
  if (shared.logs().length) tidying ||= setTimeout(tidy, SPREAD_MS)
}

async function get(path) {
  const r = await fetch(path)
  if (!r.ok) throw Error(`${path} could not be loaded (${r.status})`)
  return r
}

async function start() {
  const fonts = Promise.all(FACES.map((_, f) => document.fonts.load(fontOf(16 + f, 20), 'a')))
  ;[wasm, examples] = await Promise.all([get('app.wasm').then(r => r.arrayBuffer()), get('notes.json').then(r => r.json()).then(j => j.notes), fonts])
  widths = measure()
  await open()
  new ResizeObserver(resize).observe(canvas)
  if (document.activeElement === document.body) canvas.focus({ preventScroll: true, focusVisible: false })
}

// --- What the visitor does.

function move(x, y, mods = 0) { step(EV.move, mods, x * 16, y * 16) }

const modsOf = e => ((MAC ? e.metaKey : e.ctrlKey || e.metaKey) ? CTRL : 0) | (e.shiftKey ? SHIFT : 0) | (e.altKey ? ALT : 0)

const place = e => { const box = canvas.getBoundingClientRect(); return [e.clientX - box.left, e.clientY - box.top] }
// A finger scrolls, unless the graph is open. There it moves things, as a mouse does.
let finger = null, moved = null
canvas.addEventListener('pointerdown', e => {
  if (e.button !== 0 || !e.isPrimary) return
  e.preventDefault()
  canvas.focus({ preventScroll: true, focusVisible: false })
  canvas.setPointerCapture(e.pointerId)
  const [x, y] = place(e)
  if (e.pointerType === 'touch' && !(frame?.news & NEWS.graph)) { finger = { x, y, scrolls: false }; return }
  move(x, y, modsOf(e))
  step(EV.down, modsOf(e), x * 16, y * 16)
})
canvas.addEventListener('pointermove', e => {
  if (!e.isPrimary) return
  const [x, y] = place(e)
  if (finger) {
    if (!finger.scrolls && Math.hypot(x - finger.x, y - finger.y) < 8) return
    if (!finger.scrolls) { finger.scrolls = true; move(finger.x, finger.y) }
    step(EV.scroll, 0, (x - finger.x) * 16, (y - finger.y) * 16)
    finger.x = x; finger.y = y
    return
  }
  // Many moves can come between two frames. Only the last one counts.
  if (!moved) requestAnimationFrame(() => { const at = moved; moved = null; if (at) move(...at) })
  moved = [x, y, modsOf(e)]
})
canvas.addEventListener('pointerup', e => {
  if (e.button !== 0 || !e.isPrimary) return
  const [x, y] = place(e), tapped = finger && !finger.scrolls, scrolled = finger?.scrolls
  finger = moved = null
  if (scrolled) return
  move(x, y, modsOf(e))
  if (tapped) step(EV.down, 0, x * 16, y * 16)
  step(EV.up, modsOf(e), x * 16, y * 16)
  // A phone shows its keyboard only for a field of the page, and only right after a tap.
  if (tapped && (frame?.news & NEWS.asks || frame?.focus)) touchKeys.focus({ preventScroll: true })
})
canvas.addEventListener('pointercancel', () => { finger = moved = null; step(EV.blur) })
canvas.addEventListener('pointerleave', e => { if (!canvas.hasPointerCapture(e.pointerId)) { moved = null; move(-1, -1) } })
canvas.addEventListener('wheel', e => {
  // A pinch on a trackpad comes as the wheel with Ctrl, in small steps. Where the app has nothing to zoom, the browser zooms the page.
  const zoom = e.ctrlKey || e.metaKey
  if (zoom && !(frame?.news & NEWS.zooms)) return
  e.preventDefault()
  const unit = e.deltaMode === 1 ? 24 : e.deltaMode === 2 ? height : e.ctrlKey && !ctrlDown ? 4 : 1
  move(...place(e))
  step(EV.scroll, zoom ? CTRL : 0, -e.deltaX * unit * 16, -e.deltaY * unit * 16)
}, { passive: false })
let ctrlDown = false
for (const kind of ['keydown', 'keyup']) addEventListener(kind, e => { ctrlDown = e.ctrlKey }, true)
addEventListener('blur', () => { ctrlDown = false })

const listens = () => [canvas, touchKeys, document.body].includes(document.activeElement)
const type = text => { for (const c of text) c === '\n' ? step(EV.key, 0, KEYS.Enter) : step(EV.text, 0, 0, c.codePointAt(0)) }

addEventListener('keydown', e => {
  if (!app || !listens() || e.isComposing || e.defaultPrevented) return
  const ctrl = e.ctrlKey || e.metaKey, mods = (ctrl ? CTRL : 0) | (e.shiftKey ? SHIFT : 0) | (e.altKey ? ALT : 0)
  if (KEYS[e.key]) {
    // Otherwise the keyboard could never leave the canvas.
    if (e.key === 'Tab' && !frame?.focus && !(frame?.news & NEWS.graph)) return
    if (e.target === touchKeys && e.key === 'Backspace') return
    e.preventDefault()
    step(EV.key, mods, KEYS[e.key])
  } else if ([...e.key].length === 1) {
    const key = e.key.toLowerCase()
    if (ctrl && !e.altKey) {
      // The text comes with the `paste` event.
      if (key === 'v' || BROWSERS.has(key)) return
      e.preventDefault()
      step(EV.key, mods, key.codePointAt(0))
    } else if (ctrl) {
      // AltGr is Ctrl and Alt on Windows, and writes a sign.
      e.preventDefault()
      if (e.getModifierState('AltGraph')) type(e.key); else step(EV.key, mods, key.codePointAt(0))
    } else if (e.altKey && !MAC && !e.getModifierState('AltGraph')) {
      // The app has Alt with 1 and 2. The others belong to the browser and its menus.
      if (key !== '1' && key !== '2') return
      e.preventDefault()
      step(EV.key, mods, key.codePointAt(0))
    } else if (e.target !== touchKeys) {
      e.preventDefault()
      type(e.key)
    }
  }
})
document.addEventListener('paste', e => {
  if (!app || !listens()) return
  e.preventDefault()
  const data = encoder.encode(e.clipboardData.getData('text/plain'))
  give(data, (x, handle, at) => x.take_clip(handle, at, data.length))
  step(EV.key, CTRL, 'v'.codePointAt(0))
})
// The keyboard of a phone writes into the hidden field. It always holds one letter, so that Backspace has something to take.
const refill = () => { touchKeys.value = ' '; touchKeys.setSelectionRange(1, 1) }
refill()
touchKeys.addEventListener('input', e => {
  if (e.isComposing) return
  if (e.inputType?.startsWith('delete')) step(EV.key, 0, KEYS.Backspace); else type(e.data ?? (e.inputType === 'insertLineBreak' ? '\n' : ''))
  refill()
})
touchKeys.addEventListener('compositionend', e => { type(e.data); refill() })

function press(key, mods, { over = 0 } = {}) {
  // What covers the window holds back the other keys. `over` is what the key itself opens and closes.
  if (frame.news & (NEWS.asks | NEWS.graph) & ~over) step(EV.key, 0, KEYS.Escape)
  step(EV.key, mods, key.codePointAt(0))
  if (matchMedia('(pointer: coarse)').matches && !(frame?.news & NEWS.graph)) touchKeys.focus({ preventScroll: true })
  else canvas.focus({ preventScroll: true, focusVisible: false })
}
buttons.new.onclick = () => press('n', CTRL)
buttons.search.onclick = () => press('f', CTRL | SHIFT)
buttons.graph.onclick = () => press('g', CTRL, { over: NEWS.graph })
buttons.reset.onclick = async () => {
  if (!confirm('Throw away your changes and bring back the example notes?')) return
  for (const t of [keeping, joining, tidying]) clearTimeout(t)
  clearTimeout(timer); cancelAnimationFrame(raf)
  keeping = joining = tidying = 0
  try { app?.close() } catch {}
  app = null
  await inTurn(() => shared.reset())
  try { await open(); canvas.focus({ preventScroll: true }) } catch (err) { fail(err) }
}

// Whoever leaves the page takes along what was typed last.
addEventListener('pagehide', settle)
document.addEventListener('visibilitychange', () => { if (document.hidden) settle(); else { join(); step() } })
// Another tab kept its notes, or threw all of them away.
addEventListener('storage', e => { if (e.key === null || e.key === KEPT || (e.key.startsWith(`${KEPT}+`) && e.newValue !== null)) join() })
addEventListener('pageshow', e => { if (e.persisted) join() })
function settle() {
  if (!app) return
  try {
    app.ask((e, handle) => e.settle(handle))
    if (app.ask((e, handle) => e.news(handle)) & (NEWS.keep | NEWS.moved) || keeping) keep()
  } catch (err) { fail(err) }
}

start().catch(fail)
