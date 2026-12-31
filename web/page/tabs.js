// Several tabs of the browser can have the app open, and each has all notes in memory. What one keeps, the others take in.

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
