import { test } from 'node:test'
import assert from 'node:assert/strict'
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { execFileSync } from 'node:child_process'

test('a web vault keeps mixed-case extensions, nested paths and CRLF', () => {
  const dir = mkdtempSync(join(tmpdir(), 'vault-'))
  try {
    mkdirSync(join(dir, 'Café notes'))
    const text = 'first\r\nsecond\r\n'
    for (const name of ['a.md', 'b.MD', 'c.Md', 'skip.txt']) writeFileSync(join(dir, 'Café notes', name), text)
    const out = join(dir, 'notes.json')
    execFileSync(process.execPath, ['web/notes.mjs', dir, out])
    const { notes } = JSON.parse(readFileSync(out, 'utf8'))
    assert.deepEqual(notes[0], { path: 'Café notes/a.md', text })
    assert.deepEqual(notes.map(n => n.path), ['Café notes/a.md', 'Café notes/b.MD', 'Café notes/c.Md'])
  } finally { rmSync(dir, { recursive: true }) }
})
