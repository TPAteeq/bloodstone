# Bloodstone

[![BloodPkg](https://bloodpkg.org/badge/tpateeq/bloodstone.svg)](https://bloodpkg.org/pkg/tpateeq/bloodstone/)

**Your Obsidian vault in a small native Mac app, written in [Blood](https://github.com/anomalyco/blood).**

Bloodstone opens a folder of plain Markdown notes as they are. No conversion, no database, no web view, no account: a native
window drawn on the GPU with Blood's own `ui` library.

**[Try it in your browser](https://tpateeq.github.io/bloodstone/)** · [Download for Mac](https://github.com/TPAteeq/bloodstone/releases/latest)

![Bloodstone reading the Job queue note](docs/images/reading.png)

> **Early alpha.** Blood itself is pre-alpha. Keep a backup or git history of any vault you write in.

## Where it comes from

Bloodstone is a Mac port of **[Bloodsidian](https://github.com/sakib3201/bloodsidian) by
[sakib3201](https://github.com/sakib3201)**, who designed and wrote almost all of this app for Linux. Its full history is kept
in this repository. This port adds:

- the Mac app: vault picker, reopening the last vault, room for the window buttons, Cmd keys, and packaging
- pasted pictures, opening links, and the agent socket on macOS
- tasks from all notes, a calendar with daily and weekly notes, and boards you can drag cards on
- Obsidian's bases as tables, cards and lists, and canvases you can edit
- a graph grouped by [Graphify](https://github.com/Graphify-Labs/graphify) when it is installed, and by the app's own links when not
- backlinks, unlinked mentions, tags and previews of links; replacing and renaming in all notes with a preview
- a menu after `/`, templates, folding, footnotes, bookmarks, merging notes, unused files, and saving a note as a web page
- a browser version of its own, with end-to-end tests that run on [Bloodwright](https://www.npmjs.com/package/bloodwright),
  Playwright and [Blood Browser](https://github.com/context-dot-dev/blood-browser)
- Blood 0.0.25, and test scripts that run on macOS

It is not made by or connected with Obsidian or Anomaly.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

1. With [Homebrew](https://brew.sh): `brew install --cask tpateeq/tap/bloodstone`. Or download the zip from
   [Releases](https://github.com/TPAteeq/bloodstone/releases), unpack it, and move `Bloodstone.app` to Applications.
2. The app has no Apple developer signature, so macOS stops it the first time. Open **System Settings > Privacy & Security**
   and choose **Open Anyway**. If you would rather not, build it yourself as shown below.
3. Choose your vault. Click the vault's name later to open another one.

## Measured

On one Apple silicon laptop, with the 39 demo notes:

| | |
|---|---|
| App on disk | 17 MB (9 MB to download) |
| First frame | about 0.09 s after start, measured without a window |
| Memory when idle | 43 MB (peak while starting: 206 MB) |
| Stress test | 60 s of the app and a script changing the same notes, with 25 renames and 12 changes across many notes: 421 and 158 words written, none lost |
| Random use | 2000 sessions of random clicks, drags and keys on the sample notes: no crash |

## Known limits

- Screen readers cannot read the notes in the Mac app yet.
- No Obsidian plugins, themes or sync. Tasks, boards, a calendar, bases and canvases are built in instead.
- Ticking a repeating task does not make the next one. Lanes of a board cannot be added or renamed on the board itself.
- Bases have no map view and no `html()` or `icon()`. Links and tasks inside canvas cards cannot be clicked, and search and the graph see notes only.
- In the light look, letters on a half-transparent dark box in a Mermaid diagram can be hard to read.
- The browser version uses the keys of the Linux app, also on a Mac.
- Built and tested on Apple silicon only. The Linux code is still here, but this port has not been tested there.

## Features

### A calm place to read

- Opens an existing Obsidian vault in place, with the same files, links, folders and properties Obsidian sees.
- Tabs, back and forward history, quick open, a resizable sidebar that one click hides, a section list, two side-by-side panes and
  remembered reading positions.
- Built for long notes: a readable line width, a blood-red look with quiet dark and light ones beside it, fast layout and smooth scrolling.
- The window is native and GPU-drawn. Nothing is rendered in a browser.

### Obsidian notes, as they are

- Wikilinks with aliases, heading targets and embeds; standard Markdown links; images; callouts; checkboxes; tables;
  block quotes; code blocks with syntax highlighting.
- Frontmatter properties at the top of notes. Click a property to edit it — only its value changes, so comments, order
  and quoting stay. "Add a property" adds a row.
- **Tasks** (`Cmd+Shift+X`): every `- [ ]` of the vault, as overdue, today, next and without a date. It reads the signs of the
  Tasks plugin (📅 ⏳ 🛫 ✅ 🔁 ⏫) and `[due:: 2026-12-31]`. Ticking changes one line, and `Cmd+Z` takes it back.
- **A calendar** under the tree: days with a note have a dot, a click opens or makes the day's note, and a week number the week's.
- **Boards**: a note with `kanban-plugin: board`, as the Kanban plugin writes it, is lanes with cards. Drag, tick, add and reword them;
  the rest of the file stays as it is. `Cmd+Shift+K` switches to Markdown and back.
![A board, with the calendar under the notes](docs/images/board.png)

![Tasks from every note](docs/images/tasks.png)

- Daily and weekly notes (`Cmd+D`, `Cmd+Shift+D`), templates, and the vault's `.obsidian` settings for folders and
  note names. Settings are only read, never written.
- Renaming or moving a note updates every link that would break, across the vault, and `Cmd+Z` takes the rename and
  links back.
- Obsidian Bases: `.base` files and `base` blocks show notes as a table, cards or a list, with filters, formulas, groups
  and sums. Click a head to sort, or a cell to change that property in its note; `Cmd+Z` takes it back. The app never changes
  a `.base` file. What it does not know gets a message that names it. "New base for this folder" is in the command palette.

![A base as cards](docs/images/base.png)

- The vault's files stay plain Markdown. Other tools, git and Obsidian can change them while the app is open.

### Diagrams, charts and math

- Mermaid `flowchart`, `graph`, `xychart-beta`, `pie` and `quadrantChart` blocks are drawn natively. A node like
  `A[Text]:::key` becomes solid in the accent colour. Kinds that cannot be drawn stay as code with one clear line explaining why.
- A `chart` block draws the table just above it as a `bar`, `line`, `area`, `points` or `pie` chart. Change a cell and
  the chart follows.
- `$a^2$` in text and `$$ ... $$` display formulas are typeset in TeX. Prices such as `$5` stay text.
- Click a picture to enlarge it; hover a chart to read its numbers. Flowcharts, stepped diffs and script drawings can
  be played and dragged.

![Properties, a callout, TeX math, a table and a chart in one note](docs/images/reports.png)

### Interactive script blocks

- A `psycho` block is a small JavaScript program with sliders, number boxes, choices, toggles, buttons, text, tables,
  charts and drawings.
- It runs sandboxed for at most one second, with no files, network or timers. Moving a control never changes the note.
- "Save as default" writes the chosen values into the first lines of the block; `//=` lines carry those defaults.

````md
```psycho
const years = slider("Years", {min: 1, max: 40, value: 10})
text("In", years, "years")
```
````

![A psycho block with sliders and a live line chart](docs/images/scripts.png)

### Code changes that explain themselves

- A `diff` block shows a patch with line numbers, syntax colours and your comments (`#>`) between the lines. Switch
  between **Column**, **Sides** and **One** layouts.
- Steps (`=== Step 1: ...`) play one after another, so a change can be read as a story.
- A `ref` block shows lines straight from a file and says when the file changed since you wrote the note. It reads
  only the vault, read-only.
- `sh`, `python` and `js` blocks have a **Run** button. The first time in a note, and whenever the code is new, the app
  shows the exact command and folder and asks. Code stops after a minute, or with **Stop**. Agents can never run code.
- The full `diff` block format is in [docs/diff-block.md](docs/diff-block.md).

![Side-by-side and stepped code changes with comments](docs/images/code-changes.png)

### Search and quick open

- `Cmd+Shift+F` searches the text of every note and opens the result at the matching line.
- All words must match; `"exact words"` must stay together; `path:folder` and `tag:name` narrow the search.
- `Cmd+O` opens a note by part of its name.
- `Cmd+F` finds words in the open note, and `Cmd+H` finds and replaces.
- `Cmd+Shift+H` replaces words in all notes. Every change is shown first and can be left out, and `Cmd+Z` takes all of them back.
- The same panel renames or merges a tag, with the tags below it, and renames a property. Code, links and addresses stay as they are.

### Keep the vault in order

These are in the command palette (`Cmd+P`).

- `Cmd+Shift+N` adds a line or a task to today's note without leaving the open one.
- **New unique note** makes a note named after this minute, such as `202612291045`.
- **Sort notes** puts the newest or oldest change on top, or goes by name either way.
- **Unused attachments and notes without links** lists them and moves the ticked ones to `.trash`.
- **Merge this note into another** adds its text there and points all links there. `Cmd+Z` makes them two again.

![Searching the vault for lease](docs/images/search.png)

### See how notes connect

- `Cmd+G` opens the graph of all notes. Drag to move, zoom with the wheel, click a note to open it, and press `Tab`
  to show only what is around the current note.
- The graph is made by [Graphify](https://github.com/Graphify-Labs/graphify) when it is installed (`uv tool install graphifyy`). It runs on
  your Mac without a language model or keys, finds which notes belong together, and never writes into the vault. Without
  it, the graph shows the links and colours notes by folder.
- Click a community to see it alone, press `/` to find a note in the graph, and `H` to show headings too. The card tells what a
  note is linked to, and how.
- If you made a map with the `/graphify` skill (`graphify-out/` in the vault), its ideas show as squares and the links it
  only supposes as dashed lines.
- Links are kept up to date when notes are renamed or moved.

![The graph of all notes, grouped by Graphify](docs/images/graph.png)

### Think on a canvas

- Obsidian's `.canvas` files open in a tab. Drag the ground or use the wheel to move, hold `Cmd` with the wheel to zoom, and press `0`
  to see everything. From afar, cards show only their titles.
- Double-click the ground for a new card and a card to write in it, with the same live Markdown as in notes. Drag from a dot on
  a card's side to another card to join them, or to nothing for a new card. A group takes its cards along.
- Only what you change is written: fields that Bloodstone does not know, and the order of the file, stay as they are.

![A canvas](docs/images/canvas.png)

### Write without fighting the file

- Click in a note and type: the block with the cursor shows its Markdown while the rest stays formatted. `Cmd+E` and
  `Escape` start and stop keyboard writing.
- Undo and redo, bold and italic, list indentation, find and replace, property editing, `[[` note-name completion and
  pasted pictures.
- Type `/` for a menu of blocks, dates and templates, and `#` for the vault's tags. Pasting a web address over chosen text makes a link.
- Headings and list items fold; what is folded is remembered by the app and never written into the note.
- Footnotes are numbered, shown at the end, and lead there and back.
- Stars keep notes above the file tree, beside Obsidian's own bookmarks, which are only read.
- Chosen text can move to a new note that leaves a link or shows itself in place (command palette).
- A word count with reading time, and a view with only the note.
- Any note becomes one web page with its pictures, diagrams and formulas inside, as a new file in `~/Downloads`. Print it or save a PDF from the browser.
- Saves by itself after a short pause, with `Cmd+S` to save now. A dot on the tab means something is not saved yet.
- If another program changed the same note, the app shows both versions and asks before replacing anything. Every
  replaced version goes to `~/.local/state/bloodstone/backup/`; a deleted note goes to `.trash/` in the vault.
- The Mac app opens with writing on. Started from a terminal with a folder, it only reads, unless you add `--edit`. Writing is new, so keep a
  copy of your vault or have it in git.
- `Cmd+Shift+G` opens the git panel: tick the files to commit, or put a commit into the open note. It never pushes.

### Agents in your terminal

- Coding agents such as Claude Code and OpenCode can read and change the open note from your own terminal through
  `bin/bloodstone-mcp`.
- A thin line in the accent colour marks what an agent wrote, and `Cmd+Z` takes it back. Each change names the note version it was
  made for; agents cannot change a note that is not open or run code blocks.
- Setup instructions are in [skills/bloodstone/README.md](skills/bloodstone/README.md).

### Make it yours

- Colours, sizes and layout live in `~/.config/bloodstone/look.json` as named settings, and apply as soon as the file
  is saved. `lib/theme/settings.blood` lists every setting.
- Unreadable looks and damaged files are refused; the last good look stays. `--plain-look` starts without the file.
- `Cmd+Shift+L` lists look changes, `Cmd+Alt+Z` undoes the last one and `Cmd+Alt+0` restores the default look.
- Motion is short, interruptible and can be turned off completely with `Cmd+Shift+M` or `--no-motion`.

### Keys worth knowing

| Key | What it does |
|---|---|
| `Cmd+P` | Command palette: everything the app can do, with its key |
| `Cmd+O`, `Cmd+T` | Open a note by part of its name; in a new tab |
| `Cmd+Alt+Left`, `Cmd+Alt+Right` | Back and forward |
| `Ctrl+Tab`, `Ctrl+Shift+Tab`, `Cmd+1` to `Cmd+8`, `Cmd+9` | Next tab, previous tab, a tab by its number, the last tab |
| `Cmd+W`, `Cmd+Shift+T` | Close the tab; open the closed tab again |
| `Cmd+click` | Open a link or note in a new tab |
| `Cmd+\` | Show or hide the sidebar, like the button beside the tabs |
| `Cmd+Shift+O`, `Cmd+Shift+B` | Show or hide the list of sections; links to this note, places that only name it, and links from it |
| Pointer on a link | Shows the note it leads to (while writing, with `Cmd`); a link to a missing note makes it |
| `Cmd+Shift+P` | Show or hide properties at the top of notes |
| `Cmd+Shift+\`, `Alt+1`, `Alt+2` | Open a second side; go to the left or right side |
| `Cmd+F`, `Cmd+Shift+F` | Find in the open note; search all notes |
| `Cmd+Shift+X` | Tasks of all notes; there `Cmd+Enter` or `Cmd+L` ticks one, and `Cmd+Z` takes it back |
| `Cmd+Shift+K` | Switch between board and Markdown |
| `Cmd+G` | Graph of all notes; `Tab` shows only nearby notes, `/` finds one, `H` shows headings |
| `Cmd+Shift+H` | Replace in all notes, or rename a tag or property |
| `Cmd+Shift+N` | Add a line to today's note |
| `0`, `+`, `-`, arrows, `Enter`, `Delete` | On a canvas: show all, zoom, move the chosen card, edit it, delete it |
| `Cmd+D`, `Cmd+Shift+D` | Today's note (while not writing); this week's note |
| `Cmd+E`, `Escape` | Start and stop writing with the keyboard |
| `Cmd+Z`, `Cmd+Y` | Undo, redo (also takes back an agent's change) |
| `Alt+arrows`, `Cmd+arrows` | While writing: by word; to the start or end of the line or note |
| `Cmd+B`, `Cmd+I`, `Cmd+K`, `Cmd+/` | Bold, italic, link, comment |
| `Cmd+L`, `Cmd+D` | While writing: check or uncheck a task; delete the line |
| `Cmd+S`, `Cmd+Alt+F` | Save now; find and replace in the open note |
| `Cmd+;` | Add a property |
| `Cmd+Shift+V` | Next view of the open base |
| `Cmd+Alt+[`, `Cmd+Alt+]` | Fold or unfold the section; fold or unfold everything |
| `Cmd+Shift+Enter` | Only the note, without sidebar and tabs (`Escape` leaves) |
| `Cmd+Shift+S` | Star the note, or take the star away |
| `Cmd+N`, `F2`, `Delete` | New note, rename or move, delete (Delete only while not writing) |
| `Cmd+Shift+G` | Git panel: commit ticked files or insert a commit (never pushes) |
| `F5` | Show a note step by step; arrow keys go on and back |
| `Cmd+Shift+M` | Turn all movement off or on |
| `Cmd+,` or `Cmd+Shift+L`, `Cmd+Alt+Z`, `Cmd+Alt+0` | List look changes, undo the last look change, restore the default look |

The keys follow Obsidian's defaults on a Mac where both apps can do the same thing. The looks (Blood, dark and light) are in the command palette.

## Development

    # Blood 0.0.25: see https://github.com/anomalyco/blood
    xcode-select --install
    tools/package-mac.sh            # makes dist/Bloodstone.app
    blood test app                  # or any folder in lib/
    tools/torture.sh 60             # looks for lost words
    web/build.sh                    # makes the browser version, see web/README.md

[docs/developing.md](docs/developing.md) is the original guide for Linux. [docs/diff-block.md](docs/diff-block.md) has the format of
`diff` blocks, and [skills/bloodstone/README.md](skills/bloodstone/README.md) connects Claude Code or OpenCode.

## License

MIT, see [LICENSE](LICENSE). Bloodsidian is copyright Sakib. `pkg/` holds unmodified packages of Blood, also MIT. The fonts have
their own licences in `assets/fonts`.
