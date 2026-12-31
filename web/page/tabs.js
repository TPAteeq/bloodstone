// Several tabs of the browser can have the app open, and each has all notes in memory. What one keeps, the others take in.
//
// All of them write the same text, and a browser may show one tab what another wrote a moment too late. So a tab first writes what it changed
// as a step with a number, each under a name of its own that is never written twice. The common text says up to which step it has heard
// each tab. Steps it has not heard are put in again by whoever sees them, also when their tab is long closed.

/** The notes and folders of a kept vault. */
export const vaultOf = v => ({ notes: new Map(v.notes.map(n => [n.path, n.text])), folders: v.folders ?? [] })

/** A free name beside `path`: `Ideas (other tab).md`. */
function beside(path, taken) {
  const dot = path.lastIndexOf('.'), at = dot > path.lastIndexOf('/') ? dot : path.length
  for (let n = 1; ; n++) {
    const name = `${path.slice(0, at)} (other tab${n > 1 ? ` ${n}` : ''})${path.slice(at)}`
    if (!taken(name)) return name
  }
}

/**
 * What this tab has to take in. `base` is what it knew to be kept, `ours` what it has now, `theirs` what is kept now.
 * A note that only one of the two changed is taken from that one. Of a note that both changed, both texts stay: theirs gets a name of its own.
 * `mixed` says that the result is not yet what is kept.
 */
export function newsFrom(base, ours, theirs) {
  const news = { notes: [], gone: [], folders: [] }
  let mixed = false
  for (const path of new Set([...base.notes.keys(), ...theirs.notes.keys()])) {
    const was = base.notes.get(path), our = ours.notes.get(path), their = theirs.notes.get(path)
    if (their === was || their === our) continue
    if (our === was || our === undefined) {
      if (their === undefined) news.gone.push(path); else news.notes.push({ path, text: their })
      continue
    }
    mixed = true
    if (their === undefined) continue
    const name = beside(path, p => [ours, theirs].some(v => v.notes.has(p)) || news.notes.some(n => n.path === p))
    news.notes.push({ path: name, text: their })
  }
  const { folders } = ours
  news.folders = [...new Set([
    ...theirs.folders.filter(f => folders.includes(f) || !base.folders.includes(f)),
    ...folders.filter(f => theirs.folders.includes(f) || !base.folders.includes(f)),
  ])]
  const same = news.folders.length === folders.length && folders.every(f => news.folders.includes(f))
  return { news: news.notes.length || news.gone.length || !same ? news : null, mixed }
}

/** What leads from one vault to another: each changed note with its text before and after, `null` where there was none. */
export function stepFrom(from, to) {
  const notes = []
  for (const path of new Set([...from.notes.keys(), ...to.notes.keys()])) {
    const was = from.notes.get(path), text = to.notes.get(path)
    if (was !== text) notes.push({ path, was: was ?? null, text: text ?? null })
  }
  const same = from.folders.length === to.folders.length && from.folders.every(f => to.folders.includes(f))
  return notes.length || !same ? { notes, was: from.folders, folders: to.folders } : null
}

const withNews = (vault, news) => {
  const notes = new Map(vault.notes)
  for (const path of news.gone) notes.delete(path)
  for (const { path, text } of news.notes) notes.set(path, text)
  return { notes, folders: news.folders }
}

/**
 * Puts the steps into `vault` that it has not heard. `logs` has the steps of each tab: `{ tab, steps }`.
 * `fresh` says that there were any.
 */
export function putIn(vault, heard, logs) {
  heard = { ...heard }
  let fresh = false
  for (const { tab, steps } of logs) for (const step of steps) {
    if (step.seq <= (heard[tab] ?? 0)) continue
    const side = key => ({ notes: new Map(step.notes.filter(n => n[key] !== null).map(n => [n.path, n[key]])) })
    const { news } = newsFrom({ ...side('was'), folders: step.was }, vault, { ...side('text'), folders: step.folders })
    if (news) vault = withNews(vault, news)
    heard[tab] = step.seq
    fresh = true
  }
  return { vault, heard, fresh }
}

/** The vault as it was before these steps. */
function before(vault, steps) {
  const notes = new Map(vault.notes)
  let { folders } = vault
  for (const step of [...steps].reverse()) {
    for (const { path, was } of step.notes) if (was === null) notes.delete(path); else notes.set(path, was)
    folders = step.was
  }
  return { notes, folders }
}

const parsed = (text, field) => { try { const v = JSON.parse(text); return Array.isArray(v?.[field]) ? v : null } catch { return null } }
/** A kept vault, or nothing when the text is none. */
export const readVault = text => { const v = parsed(text, 'notes'); return v?.notes.length ? v : null }

/** By then every tab of the browser sees what was written. */
export const SPREAD_MS = 2000

/**
 * One tab's side of what is kept. `store` has `get`, `set`, `drop` and `keys`; `set` may throw when there is no room.
 * `app` has `vault()`, the notes as they are in the app, and `take(news)`, which changes them there.
 */
export class Shared {
  /** The kept text this tab saw last, what all agreed on then, and up to which step each tab is in it. */
  seen = null; known = null; heard = {}
  /** This tab's last steps, and whether `known` is without those that were not heard. */
  steps = []; seq = 0; undone = false

  constructor(store, key, me, examples, app, clock = Date.now) { Object.assign(this, { store, key, me, examples, app, clock }) }

  /** The steps of all tabs in their order, also of tabs that are closed. */
  logs() {
    const lead = `${this.key}+`, logs = new Map()
    for (const key of this.store.keys()) {
      if (!key.startsWith(lead)) continue
      const step = parsed(this.store.get(key), 'notes'), tab = key.slice(lead.length).split('+')[0]
      if (step) logs.set(tab, [...logs.get(tab) ?? [], step])
    }
    return [...logs].map(([tab, steps]) => ({ tab, steps: steps.sort((a, b) => a.seq - b.seq) }))
  }
  name(tab, step) { return `${this.key}+${tab}+${step.seq}` }
  /** Forgets those of this tab's steps that `gone` picks. */
  forget(gone) { this.steps = this.steps.filter(s => { if (gone(s)) this.store.drop(this.name(this.me, s)); return !gone(s) }) }

  /** The vault to open, or nothing when none is kept: then the examples are. */
  open() {
    this.seen = this.store.get(this.key)
    let vault = readVault(this.seen)
    // What a tab wrote down when it was closed.
    const logs = this.logs(), got = putIn(vaultOf(vault ?? { notes: this.examples }), vault?.heard ?? {}, logs)
    if (got.fresh) {
      const last = logs.flatMap(l => l.steps).reduce((a, b) => b.at > a.at ? b : a)
      vault = { notes: [...got.vault.notes].map(([path, text]) => ({ path, text })), folders: got.vault.folders, saved: last.saved ?? vault?.saved }
    }
    Object.assign(this, { known: got.vault, heard: got.heard, steps: [], undone: false })
    return vault
  }

  /** Writes down at once what changed here, where no other tab writes. So it is kept even when the page closes now. */
  note(always) {
    const vault = this.app.vault(), now = vaultOf(vault)
    const step = stepFrom(this.known, now) ?? (always ? { notes: [], was: now.folders, folders: now.folders } : null)
    const old = this.undone ? this.steps.filter(s => s.seq > (this.heard[this.me] ?? 0)) : []
    if (step) {
      const full = { seq: ++this.seq, at: this.clock(), saved: vault.saved, ...step }
      this.steps.push(full)
      try { this.store.set(this.name(this.me, full), JSON.stringify(full)) } catch {}
    }
    // The new step has all that is in these.
    this.forget(s => old.includes(s))
    this.undone = false
    this.known = now
    return vault
  }

  /** Takes in what other tabs kept. True when the common text lacks something that a tab wrote down. */
  look() {
    const text = this.store.get(this.key)
    // Nothing is kept any more after a reset in another tab.
    if (text === null && this.seen !== null) { this.forget(() => true); this.undone = false }
    const theirs = text === null ? { notes: this.examples } : readVault(text), heard = theirs?.heard ?? {}
    const mine = this.steps.filter(s => s.seq > (heard[this.me] ?? 0))
    const got = putIn(theirs ? vaultOf(theirs) : this.known, heard, this.logs().filter(l => l.tab !== this.me))
    if (text === this.seen && !got.fresh && !mine.length) return false
    // An older text than last time may lack more of them.
    const base = before(this.known, mine.filter(s => !this.undone || s.seq <= (this.heard[this.me] ?? 0)))
    const { news, mixed } = newsFrom(base, vaultOf(this.app.vault()), got.vault)
    Object.assign(this, { seen: text, known: got.vault, heard: got.heard, undone: mine.length > 0 })
    if (news) this.app.take(news)
    return got.fresh || mixed || mine.length > 0
  }

  /** Takes in what the others have, and writes what all have now. One tab after another, where the browser can do that. */
  agree(wanted) {
    if (!this.look() && !wanted) return false
    const vault = this.note(false)
    this.heard[this.me] = this.seq
    // Tabs whose steps are gone need not be remembered for ever.
    const there = new Set(this.logs().map(l => l.tab)), names = Object.keys(this.heard)
    for (const name of names.slice(0, Math.max(0, names.length - 40))) if (name !== this.me && !there.has(name)) delete this.heard[name]
    const text = JSON.stringify({ ...vault, heard: this.heard })
    this.store.set(this.key, text)
    this.seen = text
    return true
  }

  /** Forgets steps that have been in the common text for a while, and puts in those that are missing. True when some are left. */
  tidy() {
    this.agree(false)
    const heard = readVault(this.store.get(this.key))?.heard ?? {}, old = this.clock() - SPREAD_MS
    const done = (tab, step) => step.seq <= (heard[tab] ?? 0) && step.at <= old
    let more = false
    for (const { tab, steps } of this.logs()) if (tab !== this.me) for (const step of steps) if (done(tab, step)) this.store.drop(this.name(tab, step)); else more = true
    this.forget(s => done(this.me, s))
    return more || this.steps.length > 0
  }

  /** Throws everything away, for all tabs. */
  reset() {
    for (const { tab, steps } of this.logs()) for (const step of steps) this.store.drop(this.name(tab, step))
    this.store.drop(this.key)
  }
}
