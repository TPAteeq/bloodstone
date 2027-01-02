// node web/notes.mjs VAULT OUT: writes the notes, bases and canvases of a folder as the JSON the page starts with.
import { readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
const [vault, out] = process.argv.slice(2)
if (!out) { console.error('usage: node web/notes.mjs VAULT OUT'); process.exit(2) }
const files = (dir = '') => readdirSync(join(vault, dir), { withFileTypes: true }).filter(f => !f.name.startsWith('.'))
  .flatMap(f => f.isDirectory() ? files(`${dir}${f.name}/`) : /\.(md|base|canvas|excalidraw)$/i.test(f.name) ? [dir + f.name] : [])
const notes = files().sort().map(path => ({ path, text: readFileSync(join(vault, path), 'utf8') }))
if (!notes.length) { console.error(`no notes in ${vault}`); process.exit(1) }
writeFileSync(out, JSON.stringify({ notes }))
console.log(`notes.json: ${notes.length} notes`)
