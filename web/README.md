# Bloodstone in the browser

The same app as on the desktop, built as WebAssembly, in a small page of our own.

```sh
web/build.sh                              # writes web/dist
node e2e/serve.mjs web/dist 4173          # http://127.0.0.1:4173/
```

The build needs Blood 0.0.25, Node, `rsync`, and a clang and `wasm-ld` that know wasm32. Apple's clang does not:
`brew install llvm lld`. On Linux the ones on `PATH` are taken. `BLOOD_WASM_CC` and `BLOOD_WASM_LD` choose others.
`PAGE_ONLY=1` rebuilds only the page. `web/dist` holds static files and can be served by any web server that sends `.wasm` as
`application/wasm`. It should compress: that saves about 3 MB of the app alone.

- `in_browser.blood` keeps the notes in memory and is what the page calls. `build.sh` puts it beside `app/`.
- `page/page.js` hands over notes, keys, pointer and clipboard. `paint.js` draws a frame. `access.js` speaks to screen readers.
- `notes.mjs` makes `notes.json` from `docs/demo-vault`.
- Blood's `abi.js`, `render.js`, `trap.js` and `window.js` come unchanged from its release, but for one line added to `window.js`.

Edits are kept in `localStorage` under `bloodstone-notes` and sent nowhere. Reset deletes them, in all tabs.

Several tabs can be open at once. `page/tabs.js` first writes what a tab changed as a step under a name of its own (`bloodstone-notes+TAB+NUMBER`), at once
and also when the page closes, and then puts it into the common text, one tab after another (Web Locks). The common text says up to which step it has
heard each tab (`heard`). A step that is missing in it, because another tab overwrote it or its own tab was closed too early, is put in again by any tab that sees it,
or when the page is opened next. Steps are thrown away two seconds after they were heard. `take_notes` hands the changes to the app, as if another program
had changed its files: a note that is being written is never replaced without asking. When two tabs changed the same note, the second text becomes a note
beside it, `Home (other tab).md`.

## Accessibility

The notes are drawn on a canvas. Beside it stands an unseen copy for screen readers: the controls Blood reports, as buttons, named by the
words drawn in them, and the text on screen, line by line. It has limits: only what is scrolled into view is there, headings and links in a
note are plain text, controls drawn without words are left out, and the cursor is not announced while editing.

## Known gaps

- No input methods and dead keys on the canvas, so no Chinese, Japanese or Korean typing with a keyboard.
- On a Mac, Ctrl+V does not paste in a browser; Cmd+V does.
- Ctrl with the wheel, or a pinch, zooms canvases, drawings and the graph. Everywhere else it zooms the page. On a Mac it is Cmd that opens a link in a new tab.
- Pictures in notes are not shown, and code in notes cannot be run.
- Tested in Chromium and Blood Browser on macOS only.
