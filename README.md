# Bloodstone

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
- PDFs in tabs and notes, with quotes that go into your notes, and notes saved as PDFs or printed (Mac)
- sound in notes, and if you turn them on, the events of your calendar and reminders at a time (Mac)
- search in the text of pictures and PDFs, copying text out of a picture, and notes in Spotlight if you want them there
- tasks from all notes, a calendar with daily and weekly notes, and boards you can drag cards on
- Obsidian's bases as tables, cards, lists, boards and calendars, and canvases you can edit
- flashcards that come again at the right time, and related notes, found on this Mac alone
- the day as a column to plan in, a timer for tasks, and habits drawn from your daily notes
- Excalidraw drawings, in tabs and in notes, with simple editing
- Dataview and Tasks queries, answered in the note without the plugins
- a graph grouped by [Graphify](https://github.com/Graphify-Labs/graphify) when it is installed, and by the app's own links when not
- backlinks, unlinked mentions, tags and previews of links; replacing and renaming in all notes with a preview
- small plugins that can do only what you allowed them, own keys for all commands, macros, and buttons in notes
- a menu after `/`, templates, folding, footnotes, bookmarks, merging notes, unused files, and saving a note as a web page
- a browser version of its own, with end-to-end tests that run on [Bloodwright](https://www.npmjs.com/package/bloodwright),
  Playwright and [Blood Browser](https://github.com/context-dot-dev/blood-browser)
- Blood 0.0.25, and test scripts that run on macOS

It is not made by or connected with Obsidian or Anomaly.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

1. With [Homebrew](https://brew.sh): `brew install --cask tpateeq/tap/bloodstone`. Or download the zip from
   [Releases](https://github.com/TPAteeq/bloodstone/releases), unpack it, and move `Bloodstone.app` to Applications.
2. The app has no Apple developer signature, so macOS stops it the first time. In that warning press **Done**, not
   **Move to Trash**, which removes the app. Then open **System Settings > Privacy & Security** and choose **Open Anyway**.
   If you would rather not, build it yourself as shown below.
3. Choose your vault. Click the vault's name later to open another one.

## Measured

On one Apple silicon laptop, with the 43 demo notes:

| | |
|---|---|
| App on disk | 24 MB (13 MB to download) |
| First frame | about 0.09 s after start, measured without a window |
| Memory when idle | 29 MB, measured without a window (peak while starting: 205 MB) |
| Stress test | 60 s of the app and a script changing the same notes, with 23 renames and 21 changes across many notes: 519 and 177 words written, none lost |
| Random use | 2000 sessions of random clicks, drags and keys on the sample notes: no crash |

## Known limits

- Screen readers cannot read the notes in the Mac app yet.
- Plugins and themes made for Obsidian do not run, and there is no sync. Obsidian's plugins expect its inside and the whole computer: every file and the
  network. Bloodstone has [plugins of its own](docs/plugins.md) in a closed box instead, and tasks, boards, a calendar, bases and canvases are built in.
- A plugin that takes too long is stopped, but one huge step, such as a number with millions of digits, can run on for some seconds. The window stays usable meanwhile.
- `button` blocks know the types `command`, `link`, `append template` and `prepend template` of the Buttons plugin. Commands need the names they have in this app, and Meta Bind's buttons stay code.
- Vim keys: one register, the last yank, apart from the clipboard of the Mac (`Cmd+C` and `Cmd+V` work as always). No macros, marks, `:s` or settings. `j` and `k` count
  the lines of the file and pass over what is not drawn, such as the empty line between two paragraphs. A key that only begins an accent, such as `^` on a German keyboard, does
  nothing in normal mode; `_` goes to the first letter as well. Cards on a canvas are written without them.
- The goal of words for the day also counts what is pasted, and counts down when words are deleted.
- Formulas, diagrams, queries, boxes of the Admonition plugin, `toc` blocks and code open as plain text when you click in them. Notes that are shown inside a note are written in place, but not those inside them, and not on a canvas.
- A table stays drawn, and only the cell with the cursor shows its signs. A table that the app cannot cut into cells safely opens as plain text.
- A change inside a table that would move the cells beside it, such as half of a piece of code with a bar, is not made, and a message says so. A table with a comment over several lines opens as plain text.
- Moving an item is refused, with a message, when the result would be read as something else.
- The order you give the sidebar is in a hidden file in the vault. iCloud, Dropbox, Syncthing and git carry it to your other Macs; Obsidian Sync leaves out hidden files.
- Titles and icons of notes are read once after the start when you turn them on, so in a large vault the last ones appear a moment later.
- The trash knows the old place only of what this app threw away. Other things come back to the top of the vault.
- `created:` needs a disk that says when a file was made, and `query` blocks do not know `created:`, `modified:`, `links-to:` and `linked-from:`.
- The bar over chosen words comes only for a choice inside one paragraph, heading, list item or table cell.
- On USB sticks and other disks formatted as ExFAT or FAT, do not let two programs change the same note at the same moment: one of the two changes can be lost.
- Deleting a folder cannot be undone with `Cmd+Z`. It goes to `.trash` in the vault, and can be moved back from there.
- Repeating tasks know the common rules (`every 2 weeks`, `every month on the 15th`, `every weekday`, `when done`). With any other rule the task is ticked and the app says that no next one was made. `🏁 delete` works for repeating tasks; one that does not repeat stays when it is done.
- Deleting several notes at once cannot be undone with `Cmd+Z` either: they are in `.trash`. Moving several can, all at once.
- `Alt+click` and `Shift+click` choose rows with a pointer, and `Shift+Up` and `Shift+Down` without one; single rows cannot be added with the keyboard.
- Bases have no map view, no timeline and no `html()` or `icon()`. Their formulas are changed in the file, and rows are files, never tasks. On a board, lanes cannot be moved, and a card cannot change its folder; in a note, boards and calendars only show. Values within a property (`author.name`) can be shown, sorted and filtered by, but are changed in the note. The graph sees notes only, not canvases or bases.
- The plan of the day shows one day. Its steps are 15 minutes, a task over midnight ends at midnight, and it writes nothing into calendars. It reads times at the start of a list item only.
- The timer writes `[spent:: 25m]`, which Dataview reads. It does not write the `timeEntries` of the plugin TaskNotes. When the line of the task is not surely there any more, for example because it was deleted or because another program changed it or the lines beside it, nothing is written: the time is kept, also over a restart, and "Add 25m of … to this task" in the palette gives it to the task you pick. A deleted task gets its time again after undo, or when you paste what you cut; writing the same words again is not enough.
- A `tracker` block reads daily notes only, by their names. Blocks written for the plugin Tracker are not drawn.
- The slider of the graph goes by the day a file was made on this disk. After copying, cloning or syncing a vault that can be one day for all notes. In a narrow window the filter and colours of the graph count, but cannot be changed. Places of moved dots are kept in the graph of all notes, not in the one around a note.
- A canvas in a note is a still picture: one inside a note that is itself shown in another note is only a name. Obsidian shows folded groups open. Tags in canvases count in the list of tags, but canvases are not in the graph.
- AVIF pictures, and pictures of more than 50 megapixels, are shown on a Mac only, and not when a drawing turns or cuts them. More than 250 megapixels, or files over 64 MB, are too large there as well.
- Text in pictures is read on a Mac only. SVG drawings, scanned PDFs without text of their own, locked PDFs, and files over 64 MB are not read, and small or careless handwriting can be misread. On a canvas, **Copy text** shows only in a card that is being written in.
- Spelling is checked on a Mac only, and not in properties or in a paragraph of more than 20,000 bytes. It does not check grammar.
- PDFs are shown on a Mac only, up to the size and number of pages that fit in memory, and no more than eight at once: others in the same view have a line, and a click opens them. Words are chosen on one page at a time, and forms and notes inside a PDF are not changed. In a saved PDF a table row can go on on the next page, and the head of a table is not repeated.
- Video plays in the player of the Mac, not in the note. Sound in Ogg may not play.
- Reminders ring only while Bloodstone runs, up to a minute late, and not for a time that passed while it was closed.
- Bloodstone has no signature from Apple, so macOS can forget what you allowed (calendar, Reminders, notifications) after an update. Then turn it off and on again in the settings.
- Spotlight follows changes only while Bloodstone runs. To take a vault out of Spotlight, do it in the app before deleting the app.
- Drawings use this app's fonts and not Excalidraw's hand-written one. Pictures and pages from the web are not loaded. Words that are
  there cannot be rewritten, new arrows do not tie to shapes, and drawings over 1 MB or 2,000 elements can only be looked at.
  So can parts that are not fully known here, and what is tied to them. Very dense drawings are not shown whole, and say so.
  Renaming a note changes links in the readable part of an `.excalidraw.md` note, which the app and, as far as we know, the plugin
  follow. Links inside the drawing's own data, and in plain `.excalidraw` files, keep the old name.
- `dataviewjs` and other scripts in queries are shown, not run. Queries do not know `file.starred`, `hash()`, `embed()`,
  `currencyformat()` or `csv()`. Of the settings of the Dataview plugin, ticks that add a day or tick what is under a task are not followed. `query` blocks know what the search in all notes knows.
  What a query asks for beyond that is named in its place. No more than 1,000 results are shown, and a query that takes too long is stopped.
- The search does not know `match-case:`. `file:` and `path:` look at notes and canvases, not at other files. Regular expressions have no
  look-ahead, look-behind or back references, and one that takes too long in a note leaves that note out and says so.
- A heading cannot get the words of another one when links could not tell the two apart. Links to it inside drawings and bases keep the old words.
- Of Mermaid, `gitGraph`, `journey`, `C4`, `sankey` and other rare kinds are not drawn, and neither is a diagram with a line that is not understood: the number of that line is shown.
- A map of a note stops at 3,000 headings and list items. Its picture is an SVG file. Slides have no second window for the speaker and do not follow the layout comments of Advanced Slides.
- Columns come only from `[!multi-column]` callouts. A caption is plain words, and pictures stand in a row only when nothing else is in their paragraph.
- A comment has no author and no answers, and one inside a note that is shown in another is only seen in its own note. Numbers of formulas count within one note.
- Boxes in table cells are no tasks: the list of all tasks does not have them.
- In the light look, letters on a half-transparent dark box in a Mermaid diagram can be hard to read.
- The browser version uses the keys of the Linux app, also on a Mac.
- While writing, formulas, diagrams, queries and the lines around code open as plain Markdown, and the page can shift there.
- Imports: Notion's zip must be unpacked first, and its export must be *Markdown & CSV*. Evernote's locked parts stay there. A book's mark that you deleted comes back at the next import, and a note without its `book-id` is no longer known. A file that would become a very great many or very long notes is refused.
- References have one plain form, not the styles of journals. Sources inside code or bold words get no link.
- The panel that asks `claude` or `codex` keeps its talk only until the app is closed. Codex can also read files outside the vault, and the question before the first use says so.
- A link that starts the app opens the last vault too, when it is for another one. Links with `path=` are refused.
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
  A line break in a value is typed as `\n`. Tags and aliases are also read from lists with comments or over several lines, which are not edited here.
- **Tasks** (`Cmd+Shift+X`): every `- [ ]` of the vault, as overdue, today, next and without a date. It reads the signs of the
  Tasks plugin (📅 ⏳ 🛫 ✅ 🔁 ⏫) and `[due:: 2026-12-31]`. Ticking changes one line, and `Cmd+Z` takes it back.
  A task with 🔁 leaves its next one above it, with its dates moved on, wherever it was ticked. With `🏁 delete` only the next one stays. `Cmd+N` in the list adds a task to today's note,
  `Cmd+D` picks its day in a small month, and `Cmd+Up` and `Cmd+Down` change its priority.
- **A calendar** under the tree: days with a note have a dot, a click opens or makes the day's note, and a week number the week's.
  Weeks start on this Mac's own first weekday, or on Monday or Sunday as you choose in the settings. Names of weekly notes keep following their format.
- **Plan the day** ("Show or hide the plan of the day" in the palette): today's tasks stand at their hours beside the note, with a line for now. They are lines of the daily note such as `- [ ] 09:00 - 10:00 Write`, as the plugin Day Planner has them.
  Drag one to move it, drag its lower end to make it longer, and drag a task without a time into the day. Only the times in that line change, and `Cmd+Z` takes one step back. When the line or one beside it changed during the drag, nothing is moved.
- **A timer for a task** ("Start a timer for this task" in the palette, or `Cmd+Shift+Enter` in the list of tasks): a small sign in the corner counts, also after a restart. Stopping adds the time to the task as `[spent:: 25m]`. A round of 25 minutes (15 or 50 in the settings)
  asks in the corner when it is over. There is no sound and no notification.
- **Habits and numbers**: a `tracker` block draws what your daily notes say. It takes these lines:

  ```text
  property: sleep      a number, a yes or no, or a text such as 7.5 h
  tag: #run            days whose note has the tag, or one below it
  task: Read           days on which a task that begins with this word is ticked
  show: year           a square for each day; or line, or streak
  title: Hours         optional, like the next three
  goal: 8              a line at 8, or the least that a day needs to count
  days: 90             how far back, up to 731
  year: 2026           a whole year instead
  ```

  One of the first three is needed, and a line can show several of them.
- **Boards**: a note with `kanban-plugin: board`, as the Kanban plugin writes it, is lanes with cards. Drag, tick, add and reword them, with
  all their lines; add, rename, move and delete lanes. The rest of the file stays as it is. `Cmd+Shift+K` switches to Markdown and back.
![A board, with the calendar under the notes](docs/images/board.png)

![Tasks from every note](docs/images/tasks.png)

![The day beside the note, with tasks at their hours](docs/images/day.png)

- Daily and weekly notes (`Cmd+D`, `Cmd+Shift+D`), templates, and the vault's `.obsidian` settings for folders and
  note names. Settings are only read, never written.
- Renaming or moving a note updates every link that would break, across the vault, and `Cmd+Z` takes the rename and
  links back. **Rename the heading** (command palette) does the same for the heading at the cursor and all links to it, also in canvases, and says first how many there are.
- Obsidian Bases: `.base` files and `base` blocks show notes as a table, cards, a list or a board, with filters, formulas, groups
  and sums. Click a head to sort, or a cell to change that property in its note; `Cmd+Z` takes it back. **Columns** chooses
  what a view shows, in which order and how it is sorted, and writes only those lines of the `.base` file. What it does not know gets a message that names it. "New base for this folder" is in the command palette.
- A **board** is Obsidian's `kanban` view: a lane for each value of the property the view is grouped by. Drag a card to another lane and that value changes in its note, and
  nothing else; `Cmd+Z` takes it back. A card that cannot be moved says why. To keep cards in an order of your own, choose "Order the cards of this board by hand" in the command
  palette: the view is then sorted by the property `order`, and dragging writes a number there, in as few notes as possible. Obsidian has no setting for this and simply sorts by
  it. A first sorting by `position`, `kanban_order` or a name like that works the same way.
- **Filters** of a base lists its filters in plain words. A click turns one off or on, `×` takes it away, and a click on "All of these" makes it "Any" or "None". Type a property, a tag, a folder
  or a filter such as `days > 50` to add one: `Enter` for this view, `Cmd+Enter` for all views. One that is off stays in the file as the comment `# off: …`, which Obsidian drops when it writes the file itself.
- **New** makes a note that belongs in the view: with the template (`newItemTemplate`) and folder (`newItemFolder`) of the base, and with the values that its filters ask for. `+` in a lane does the same for that lane.
- A base can have a **calendar** ("Add a calendar to this base" in the palette): a month or a week with each note on its day. Drag a note to another day and its date changes, with its end if it has one; click an empty day
  for a new note. In the file it is `type: calendar` with `startDate`, `endDate` and `weekStartDay`, as the plugin Calendar Bases has it. Without that plugin Obsidian says "Unknown view type" for this one view and shows the others.
- The palette also changes boards: a colour for each lane, lanes cut across by a second property, a limit of cards for a lane, and a note in the group of each item of a list. These are keys of this app in the view
  (`laneColors`, `swimlaneBy`, `laneLimit`, `splitLists`), which Obsidian does not use.
- **Flashcards** ("Review flashcards" in the palette) are written as for the plugin Spaced Repetition: `question::answer`, `:::` for both directions, `?` or `??` on a line of its own between longer ones, and `==words==` that are
  left out, in notes with a tag `#flashcards` or `#flashcards/deck`. `Space` shows the answer, `1` to `4` say how well you knew it, `Cmd+Z` takes that back. The next day is kept in the note, in the plugin's own comment, so both can be used in turn.
  Cards that the plugin plans with FSRS are left alone, and other tags or signs set in the plugin are not read.

![A flashcard with its answer](docs/images/flashcards.png)

- **Related notes** at the end of the links panel share rare words, tags or links with the open note, and say which. This happens on your Mac, without any service. Languages written without spaces are compared poorly.
- Properties that lie within another one are shown as a tree.
- Times of files are those the clock showed then, also across summer time, and dates with a time zone are shown in yours. An exported page shows a base as its table.
- Queries: `dataview` blocks (`LIST`, `TABLE`, `TASK`, `CALENDAR`), `= this.field` between words, `tasks` blocks of the Tasks plugin,
  and Obsidian's `query` blocks. The answers follow every change. Ticking a task in one changes the note it came from,
  and `Cmd+Z` takes it back. The settings of both plugins count, such as how dates look and what the letters in boxes stand for.

![A base as cards](docs/images/base.png)

- The vault's files stay plain Markdown. Other tools, git and Obsidian can change them while the app is open.

### Notes in notes, boxes and slides

- Click in `![[Note]]`, `![[Note#Heading]]` or `![[Note#^block]]` and write there. The words, undo and saving belong to that note;
  the note around it does not change. The arrow in the title folds it.
  Commands at the cursor mean that note too: comments, the timer, tidying, plugins, agents, times of a sound, the count of words. Renaming, stars, versions, properties and export are about the open note.
  When another program changes the note in the moment of a click, the click is done where its line stands now, or a line at the bottom says that it was not.
- `---` between empty lines begins a new slide, and what follows a line that begins with `note:` is only for the speaker,
  also in a list, a quote, a callout or a table, but not in a heading or code. In a table all of it is.
  `F5` shows them; **Export the slides as one web page** writes a page without a script and without the speaker's words,
  also not in its contents, footnotes or titles, nor on the cards of a canvas or in a box that a slide shows.

![A slide made from a note](docs/images/slides.png)

- Boxes of the Admonition plugin (` ```ad-note `, with `title:` and `collapse:`) are drawn like callouts.
- A ` ```toc ` block lists the headings (`style: number`, `min_depth:`, `max_depth:`, `title:`).
- Links to headings also work in GitHub's form, such as `#whats-new` for "What's new?", and follow when the heading is renamed.

- Columns: put callouts into a callout called `[!multi-column]`, the form of the Multi-Column Markdown plugin. In a narrow window they stand below each other,
  and in Obsidian they are callouts.
- Pictures of one paragraph stand in a row. **Enlarge** on a picture, or **Show the pictures of this note large**, fills the window with it; the arrow keys go to the next one.
- A table that is too wide scrolls sideways. `[ ]` and `[x]` in its cells, and tasks in `ad-` boxes, are ticked with a click, and only that sign changes in the file.
- A line that begins with `: ` below a term is its definition.
- **Add a comment here** (command palette, while writing) keeps a comment as `%%words%%` behind the word at the cursor. A sign at the margin opens it, and
  **Comments in this note** lists all, to go there, change or remove. They never show in exported pages.
- **Links as cards** in the settings shows a web link on a line of its own with its words and its address. Nothing is fetched. It is off at first.

### Diagrams, charts and math

- Mermaid `flowchart`, `graph`, `sequenceDiagram`, `gantt`, `stateDiagram`, `classDiagram`, `erDiagram`, `mindmap`, `timeline`, `xychart-beta`, `pie` and `quadrantChart` blocks are drawn natively. A node like
  `A[Text]:::key` becomes solid in the accent colour. Kinds that cannot be drawn stay as code with one clear line explaining why.
- A `chart` block draws the table just above it as a `bar`, `line`, `area`, `points` or `pie` chart. Change a cell and
  the chart follows.
- `$a^2$` in text and `$$ ... $$` display formulas are typeset in TeX. Prices such as `$5` stay text.
  `\label{name}` in a `$$` formula gives it a number, and `$\eqref{name}$` or `$\ref{name}$` shows the number and leads there; `\tag{A}` gives one of your own.
- Pictures can be PNG, JPEG, GIF, WebP, BMP, SVG and, on a Mac, AVIF. Large scans and plans are made smaller for the screen, and their files stay as they are.
- `![[boat.png|The boat in May|center|300]]` puts words under a picture, and the picture in the middle or on the `right`.
- **Show this note as a mind map** (command palette) draws the headings and lists as a tree. Drag to move it, scroll to zoom, click a
  branch to go there, click its end to fold it, `F` folds all. **Save as a picture** writes an SVG file into your downloads folder.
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
- All words must match, and `"exact words"` must stay together. The operators are those of Obsidian: `-word`, `one OR two`, brackets, `file:`, `path:`,
  `tag:`, `line:`, `block:`, `section:`, `task:`, `task-todo:`, `task-done:`, `[property]`, `[property:value]` and `/regular expressions/`.
  Four more: `created:` and `modified:` with `today`, `7d`, `2026-12`, `2026-12-01..2026-12-24` or `>2026-12-01`, and `links-to:Note` and `linked-from:Note`.
  **Keep the search in the sidebar** (command palette) puts one above the tree.
  The empty search lists them, and says what is wrong with one that cannot be read.
  Large and small letters and accents do not matter, so `santier` finds `ȘANTIER`. Replacing words ignores case, but never accents.
- On a Mac the search also finds words in pictures and PDFs, with the page. A picture opens in the note that shows it, and a PDF in a tab at its page. The Mac reads
  them by itself, in the background from the first search on, and what it read stays in `~/.local/state/bloodstone/`.
- **Copy text** shows on a picture under the pointer, and is in the command palette too.
- **PDFs** open in a tab, and `![[file.pdf#page=3]]` shows a page in a note. `⌘F` finds, `+`, `-` and `0` change the size, and **Contents** shows the outline. Choose words
  and click **Quote in note** or a colour: the quote goes into the note on the other side, or into one you choose, with a link to its place in the form of PDF++. Quotes are drawn on the page, and a click on one opens its note. The PDF is never changed.
- **Sound**: `![[talk.m4a]]` is a small player with a line of time and a speed. `[[talk.m4a#t=65]]` plays from there, and **Insert the time** writes such a link at the cursor. A video shows a picture, and a click opens it in the player of the Mac.
- **Events of this Mac's calendar** (settings, off until you turn it on) stand under the month, for today or the day you clicked. **Put today's events into the note** writes them as a list that Day Planner reads. The calendar itself is never changed.
- **Reminders at a time** (settings, off): a task with `⏰ 2027-01-05 09:00` or `(@2027-01-05 09:00)` gives a notification, and a click on it opens the task. **Tasks to Reminders** (off) adds the command **Send this task to Reminders**.
- **Add to Bloodstone** in the Services menu of other apps puts the chosen text into today's note as plain words. **Open With** in the Finder opens a folder or an .md file. A folder that is no vault yet is asked about first.
- **Look up this word in the dictionary** and **Read this note aloud** are in the command palette.
- **Show my notes in Spotlight** (command palette, off until you turn it on) puts one vault's notes into this Mac's own search. A click there
  opens the note. **Take my notes out of Spotlight** removes them.
- `Cmd+O` opens a note by part of its name, or of another name from its `aliases`.
- Obsidian's **Excluded files** are followed: such notes come last in quick open and after `[[`, and are left out of the search, `query` blocks, the graph
  and places that only name a note. Links to them and the tree stay as they are, and a search with `path:` still finds them.
  A pattern that would take too much work excludes nothing, and the settings name it.
- `Cmd+F` finds words in the open note, and `Cmd+H` finds and replaces.
- `Cmd+Shift+H` replaces words in all notes. Every change is shown first and can be left out, and `Cmd+Z` takes all of them back.
- The same panel renames or merges a tag, with the tags below it, and renames a property. Code, links and addresses stay as they are.

### Find your way in the sidebar

- **An order of your own:** drag a note or folder between two others. It stays there, also after a rename, and `Cmd+Z` takes it back. New notes stand
  behind their neighbour by name. Right-click a folder to sort it by name or date, and choose in the settings whether folders come first.
  The order is in one small text file, `.bloodstone-sidebar`, at the top of the vault. Nothing goes into `.obsidian`. A change from another window or Mac shows at once.
- **Titles for file names** (settings): the tree, tabs, quick open, links and graph show the property `title`, or else the first heading. Files keep their names.
- **Icons and colours:** right-click a note or folder. A note keeps them in its properties `icon` and `color`; a folder in the file above. An emoji, or one of 33 drawn icons.
- **Folder notes:** a click on a folder opens the note with its name inside it; the arrow still opens the folder. `[[Folder/]]` opens that note, or lists the folder.
- **Other views** (command palette, or a row of names from the settings): all tags as a tree, where several narrow the notes; a folder as a list with
  the first words, date and picture; and the notes opened last. In lists, notes with a star stand on top.
- **Trash:** **Look into the trash** shows what is in `.trash`, brings it back to its place, and deletes for good after a question. What another program changed since you looked is left alone.
- **Workspaces:** **Keep these tabs as a workspace** gives the tabs, both sides and the sidebar a name to come back to.
- Tabs can be pinned. The settings have a home note for the start, links in new tabs, one tab for each note, the folders above a note, and numbers beside folders.

### Keep the vault in order

These are in the command palette (`Cmd+P`).

- `Cmd+Shift+N` adds a line or a task to today's note without leaving the open one.
- **New unique note** makes a note named after this minute, such as `202612291045`.
- **Sort notes** puts the newest or oldest change on top, or goes by name either way.
- **Unused attachments and notes without links** lists them and moves the ticked ones to `.trash`.
- **Merge this note into another** adds its text and properties there and points all links there. Where both have a property with another value, the other note keeps its own. `Cmd+Z` makes them two again.

![Searching the vault for lease](docs/images/search.png)

### See how notes connect

- `Cmd+G` opens the graph of all notes. Drag to move, zoom with the wheel, click a note to open it, and press `Tab`
  to show only what is around the current note.
- The graph is made by [Graphify](https://github.com/Graphify-Labs/graphify) when it is installed (`uv tool install graphifyy`). It runs on
  your Mac without a language model or keys, finds which notes belong together, and never writes into the vault. Without
  it, the graph shows the links and colours notes by folder.
- Click a community to see it alone, press `/` to find a note in the graph, and `H` to show headings too. The card tells what a
  note is linked to, and how.
- **Show only** (`F` in the graph) takes the same words and signs as the search: `beans`, `tag:work`, `path:"Projects"`, `[status:open]`. "Give these a colour" keeps the search as a colour. Nothing moves while you type.
- `T` shows tags as squares, with `#work/plan` tied to `#work`; a click finds their notes. `O` shows a slider over the days on which notes were made; `,` and `.` go a month back or on.
- Drag a dot to move it. It stays there, also after a restart, and the others find their places around it when the graph is opened again. The open note is white or black with a ring.
- If you made a map with the `/graphify` skill (`graphify-out/` in the vault), its ideas show as squares and the links it
  only supposes as dashed lines.
- Links are kept up to date when notes are renamed or moved.

![The graph of all notes, grouped by Graphify](docs/images/graph.png)

### Open Excalidraw drawings

- `.excalidraw` files and the plugin's `.excalidraw.md` notes open in a tab, and `![[drawing.excalidraw|400]]` shows one in a note.
- Press `Cmd+E` or click Edit to change one: choose, move and resize, delete, draw with the pen, add boxes, ellipses, arrows and words,
  and set colour and width. An empty `.excalidraw` file is a new drawing, and typed words are kept when their box closes. `Cmd+Z` takes back one change. The plugin's packed format and all fields we do not know are kept.
- "New drawing" in the palette makes one in the plugin's format.

### Think on a canvas

- Obsidian's `.canvas` files open in a tab. Drag the ground or use the wheel to move, hold `Cmd` with the wheel to zoom, and press `0`
  to see everything. From afar, cards show only their titles.
- Double-click the ground for a new card and a card to write in it, with the same live Markdown as in notes. Drag from a dot on
  a card's side to another card to join them, or to nothing for a new card. A group takes its cards along.
- `Alt+arrows` walk from card to card, and `Cmd+arrows` put a new card on that side of the chosen one, joined to it. The palette lines up chosen cards or makes their gaps equal.
- A group folds to its name with `F`, or with its button. The file gets `"collapsed": true` for that, as the plugin Advanced Canvas has it; Obsidian alone shows the group as before. A card that is dropped into a folded group opens it.
- `![[plan.canvas]]` shows a picture of the canvas in a note, with the words of its cards. The name above it opens it.
- Links in cards open, and tasks in them can be ticked. A click on the name of a PDF opens it in a tab, and a sound or video in its own app. Search in all notes and the links to a note find canvases as well.
- Only what you change is written: fields that Bloodstone does not know, and the order of the file, stay as they are.

![A canvas](docs/images/canvas.png)

### Write without fighting the file

- Click in a note and type: nothing moves, and only the signs that the cursor touches, such as `**` or a link's brackets, are shown. `Cmd+E`
  and `Escape` start and stop keyboard writing. Clicking twice or three times chooses a word or a line, and dragging goes on by words or lines.
- Folders are made, renamed, moved and thrown away in the file tree: right-click one, use its three dots, or the plus above the tree.
  A note or folder can be dragged onto a folder, and all links follow. A new note with `Logs/2026/` in front of its name gets those folders.
  `Shift+click` chooses a range and `Alt+click` adds or takes out one. All of them can then be dragged, moved to a folder or deleted (right-click one of them),
  with one question and, for a move, one `Cmd+Z` that brings all of them and their links back.
  What was just made or moved is marked in the tree. Every opened note is, when "Auto-reveal current file" is on in Obsidian.
- Undo and redo, bold and italic, list indentation, find and replace, property editing, `[[` note-name completion with aliases and
  pasted pictures. After `[[Note#` the note's headings are offered, and after `[[Note#^` its named blocks.
- Type `/` for a menu of blocks, dates and templates, and `#` for the vault's tags. Pasting a web address over chosen text makes a link.
- Paragraphs, list items and table rows move up and down with two keys. An item takes what is under it along, and numbers are counted anew.
  The palette also moves or indents only the item itself.
- Tables are written in place: `Tab` and `Enter` go from cell to cell and add rows, and the palette adds, moves, aligns and deletes rows and columns.
- A small bar over words chosen with the pointer makes them bold, italic, highlighted, a link or a heading. The palette turns it off.
- Headings and list items fold; what is folded is remembered by the app and never written into the note.
- Footnotes are numbered, shown at the end while you read, and lead there and back. While you write they are where they were written.
- Stars keep notes above the file tree, beside Obsidian's own bookmarks, which are only read.
- Chosen text can move to a new note that leaves a link or shows itself in place (command palette).
- A word count with reading time, and a view with only the note.
- Any note becomes one web page with its pictures, diagrams and formulas inside, as a new file in `~/Downloads`. On a Mac **Save this note as a PDF** and **Print this note** (command palette) need no browser: links inside the note work, the headings are the outline, and you choose paper, margins, page numbers and properties.
- Saves by itself after a short pause, with `Cmd+S` to save now. A dot on the tab means something is not saved yet.
- If another program changed the same note, the app shows both versions and asks before replacing anything. Every
  replaced version goes to `~/.local/state/bloodstone/backup/`; a deleted note goes to `.trash/` in the vault.
- The Mac app opens with writing on. Started from a terminal with a folder, it only reads, unless you add `--edit`. Writing is new, so keep a
  copy of your vault or have it in git.
- `Cmd+Shift+Y` shows the versions of the open note or canvas, with the words added and removed, beside what it says now. Enter
  restores one, and one undo takes that back. (More than 16 MB of change is too much for undo; the app says so before.) **Bring back a deleted note** lists notes that have versions but no file. Versions stay
  on this Mac: one at the start and one for every five minutes of writing, thinned with age (at least the newest 40 stay), and one when another
  program, such as a sync, takes text away from an open note. In a git repository the commits of the note are listed as well.
  Bloodstone has no versions of notes it never opened or changed; merges and files in Git LFS are not listed or shown. A note renamed by
  another program starts anew, and its old name stands under the deleted notes.
- Quick capture: `Ctrl+Alt+Cmd+N` in any app opens a small box, Enter adds the line to today's note, and you go on where you were. It is
  off until you choose **Turn on quick capture from other apps** in the command palette, needs no permission from macOS, and works while Bloodstone is open.
- Words your Mac's dictionaries do not know get a row of dots while you write, in every language you use on the Mac: macOS finds out which one. Code,
  addresses, tags, formulas and properties are left alone, and so is the word you are typing. `Cmd+Shift+;` offers up to five words for the one at the
  cursor or for the next unknown one, and can ignore it or add it to the Mac's own dictionary, which counts in all apps. All of it stays on this Mac. **Do not mark
  unknown words while writing** in the command palette turns it off.
- `Cmd+Shift+G` opens the git panel: tick the files to commit, or put a commit into the open note. Committing pushes nothing.
  *Pull and push* works only when you click it, and names the remote and the branch before the first time. It goes forward or joins cleanly; it
  never forces and never settles a conflict: then nothing changes and you are told. The same happens when a file would come in where you have one that git does not track, even an ignored one,
  and when the remote dropped commits that it had. A note that a pull replaces keeps a version. It never asks for a password.
  It goes to the address that you agreed to, also when the remote's name leads elsewhere a moment later; a remote that pulls from one address and pushes to another is left to the Terminal.
  A link to another file that is new or changed at the remote is not brought in, and nothing else with it. Two lines are joined apart from your files, and that commit is not signed.
  No hook of git runs for it, and no setting for merges counts. Where more is needed it says so and leaves it to the Terminal: with a `pre-push` hook, a filter such as Git LFS or git-crypt, a program for merges,
  passwords or proxies in the repository's own settings, and copies with only a part of the history. When not all files can be written, those that were are put back, the branch stays, and you are told which; what cannot be put back
  is not committed by itself or sent before you have put it in order. A file that another program saves in the very moment of a pull can still be replaced if git ignores it. In the settings, the vault
  can be committed by itself every 10, 30 or 60 minutes when something changed. That is off at first, and never pushes.

### Join it with other programs

- **Links:** `bloodstone://` links from Raycast, Alfred, Shortcuts or a bookmark open a vault, note, heading, block, search or today's note, and make
  notes or add text to them. All that a link would write is shown first, and nothing is written until all of it was on show and you say yes (a long text moves by a page at most until then); the settings can trust links for one vault.
  Only vaults you opened before are opened. **Copy link to this note** is in the command palette. `obsidian://open` links inside your notes open here.
  See [docs/links.md](docs/links.md).
- **Save web pages:** **Copy the bookmarklet** in the palette gives a bookmark that sends a page's title, address and the text you chose into a new note in
  `Clippings`, with the properties of Obsidian's Web Clipper. Text that is too long for a link is cut, and the note says so.
- **In the terminal:** `bloodstone search|open|new|append|today|tasks|links|tags|read`, with `--json`, with or without a window. See [docs/cli.md](docs/cli.md).
- **Ask about your notes:** the palette opens a panel that asks your own installed `claude` or `codex` about the open note or all notes. It can only read, and
  a change it proposes waits in the review list until you accept it, also in the open note. Before the first question in a vault it tells you that notes go to that program's company, and asks.
  Each question gets a way into Bloodstone that only it can use; when that cannot be made, nothing is asked.
  **Put into the note** shows the exact text of the answer first, as for a link, and adds just that to the open note when you have seen all of it and say yes.

![Asking Claude about the open note](docs/images/ask.png)

- **Import** (palette): an unpacked Notion export, an Evernote `.enex`, a Kindle's `My Clippings.txt` or a Readwise CSV. You see what would be made and where,
  everything goes into a new folder, and `Cmd+Z` takes it back. Books get one note each in `Books`, and importing again adds only what is new, wherever you moved the note: it is known by its property `book-id`.
  A file that is too large, or has a table that is too long, is refused as a whole, with the line.
- **Sources:** put a `.bib` file or a CSL JSON file (`references.json`, `library.json`, `citations.json`, `bibliography.json` or `NAME.csl.json`), as Zotero exports them, anywhere in the vault.
  `[@` then offers its sources, resting on one shows it, a click makes a note for it, and pages that are read or exported end with the references.
  A list that cannot be read, or is far too long, is left out as a whole, and you are told which line it is.

### Write faster

Everything here is in the command palette, and every switch is in the settings under "While writing".

- **Templates for new notes**: one for the whole vault and one for each folder (**Choose the template for new notes**). Templates may use
  `<% tp.date.now("YYYY-MM-DD", 1) %>`, `tp.date.tomorrow()`, `tp.file.title`, `tp.file.folder()`, `tp.file.creation_date()`, `tp.file.cursor()` and
  `tp.system.prompt("...")`. They are read and never run: there is no JavaScript. A sign that is not known stays as it is written, and is named.
- **Short words that grow** (off): `btw` and a space becomes "by the way". Your list is one note, `Snippets.md`, and `Tab` goes to the
  next place of a long one. **Short words in formulas** (off) works only between dollar signs: `//` is a fraction, `@a` an alpha. One undo takes the growth back.
- **Days after `@`**: `@tomorrow`, `@next friday` or `@in 3 days` offers the date, a link to that day's note, and in a task its due day. **Emoji after `:`**, by name.
- **Whole words** (off): offers longer words from the note and the vault. `Down` goes into the list; until then `Enter` and `Tab` stay what they are.
- **Web pages are pasted as Markdown**: headings, lists, links, bold, tables and code. `Cmd+Shift+V` in a note pastes plain text.
- **Lines**: duplicate, sort, number again, large and small letters, turn into a callout and back, choose more or less around the cursor.
- **The handle** left of the line under the pointer moves a paragraph, a list item with all under it, or a section. A click on it shows only
  that part; "‹ Whole note" at the top goes back. **Fold to level** 1 to 6 folds all deeper headings.
- **Colours** for chosen words, in the bar and the palette, written as `<mark style="...">`, which Obsidian shows as well. The first one is the usual `==`. **Remove formatting** takes all signs away.
- **Vim keys** (off): normal, insert, visual and line mode with counts, `d c y > <`, the motions `h j k l w b e ge 0 ^ $ gg G f t F T ; , % { }`, text objects
  (`iw aw i" i( ip` and more), `x X r s J ~ o O p P u . / ? n N * #`, `Ctrl+R D U F B`, `:w :q :wq` and the number of a line. The corner shows the mode, and `Cmd+E` stops writing.
- **Tidy this note**: spaces at line ends, empty lines, one sign for bullets, order of properties, heading levels. You choose the rules and
  see the change first, nothing happens by itself, and a rule that would change what the note says is left out.
- **Words a day**: a goal, and the corner counts what you write today in all notes. With words chosen it says how many of all, and how many letters.
- **Keep the cursor in the middle**, and **Dim the other paragraphs** (both off).

### Agents in your terminal

- Coding agents such as Claude Code and OpenCode can read your notes and change them from your own terminal through
  `bin/bloodstone-mcp`.
- A change of the note you are looking at appears at once. A change of any other note waits, and writes nothing until you accept it:
  a small "2 to review" beside the tabs says so.
- `Cmd+Shift+A` lists all changes by agents. Each is shown before and after, with **Accept** and **Reject**, or **Undo this** when it is in the
  note already. What you typed since always stays; if you changed that very place, the app leaves it alone and says so. What waits is
  still there after a restart, and the agent can ask what became of it.
- A thin line in the accent colour marks what an agent wrote, and `Cmd+Z` takes it back. Each change names the note version it was
  made for. Agents cannot run code blocks, or make, rename or delete notes.
- No password guards this way in: while Bloodstone is open, **every program that runs under your name on this Mac** can read all notes of the open vault through it, and change the note on screen,
  without a question. Such a program could read and change the files themselves as well, which is also why one that swaps folders for links again and again, in just the right moments, could still make Bloodstone read a note outside the vault. Programs of other users cannot reach it. Bloodstone refuses notes that a link leads to outside the vault.
- Setup instructions are in [skills/bloodstone/README.md](skills/bloodstone/README.md).

### Make it yours

- **Plugins**: "Add a plugin from a folder" in the palette. A plugin is a `manifest.json` and one `main.js`, and adds commands, a panel, or something that
  happens when a note is opened or saved. It has no files and no network. Before anything of it runs, the app shows in plain words what it may do, and it asks again
  after every change of its code. What it does to the open note is one Undo, and changes of other notes wait in "Changes by agents". A plugin that fails three times is turned off.
  Five to try are in [examples/plugins](examples/plugins), and [docs/plugins.md](docs/plugins.md) says how to write one. Plugins for Obsidian do not run here.
- **Your own keys**: in the palette, give any command another key, those of plugins and macros included. A key that is taken is named, and "usual key" brings the old one back.
- **Macros**: a list of commands that run one after another, with a name in the palette and a key if you like. A macro goes on only when the step before did what it says; else it stops and names that step. Keys and macros are in `~/.config/bloodstone/commands.json`.
- **Buttons in notes**: a `button` block in the format of the Buttons plugin runs a command, opens a note or a web page, or puts in a template. Only commands that change no file and start nothing do so at once. All others ask first, with their real name.
- Nine looks: Blood, dark, light, sepia, meadow, frost, forest, fjord and high contrast. **Follow the Mac** in the settings changes between two of them when the Mac becomes light or dark.
- `Cmd+,` opens the settings: colours, text size, line width, the sidebar's side, the first day of the week, movement, spell check, and what is on or off. They apply
  at once. What Obsidian's own settings decide is listed there to read, with the file it comes from.
- Colours, sizes and layout live in `~/.config/bloodstone/look.json` as named settings, and apply as soon as the file
  is saved. `lib/theme/settings.blood` lists every setting.
  Comments (`//` and `/* */`), the order and settings of a newer version stay when the app changes the file.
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
| `Shift+click`, `Alt+click`, `Shift+Up`, `Shift+Down` | In the tree: choose a range, one more or one less, up or down; then `Delete`, or `Escape` for none |
| `Cmd+\` | Show or hide the sidebar, like the button beside the tabs |
| `Cmd+Shift+O`, `Cmd+Shift+B` | Show or hide the list of sections; links to this note, places that only name it, and links from it |
| Pointer on a link | Shows the note it leads to (while writing, with `Cmd`); a link to a missing note makes it |
| `Cmd+Shift+P` | Show or hide properties at the top of notes |
| `Cmd+Shift+\`, `Alt+1`, `Alt+2` | Open a second side; go to the left or right side |
| `Cmd+F`, `Cmd+Shift+F` | Find in the open note; search all notes |
| `Cmd+Shift+X` | Tasks of all notes; there `Cmd+Enter` or `Cmd+L` ticks one, `Cmd+N` adds one, `Cmd+D` sets the day, `Cmd+Up` and `Cmd+Down` the priority, `Cmd+Shift+Enter` starts or stops its timer, and `Cmd+Z` takes a change back |
| `Cmd+Shift+K` | Switch between board and Markdown |
| `Shift+Enter` | In a card of a board: another line |
| `Enter`, `Cmd+Enter`, `Cmd+Up`, `Cmd+Down` | In the columns of a base: show or hide, sort, move |
| `Enter`, `Cmd+Enter`, `Cmd+Backspace` | In the filters of a base: turn off or on, or add; add to all views; take away |
| `Page Up`, `Page Down` | In the calendar of a base: the month or week before or after |
| `Space`, `1` to `4`, `O`, `Cmd+Z` | In flashcards: show the answer, say how well you knew it, open the note, take the last answer back |
| `Cmd+G` | Graph of all notes; `Tab` shows only nearby notes, `/` finds one, `H` shows headings, `F` filters, `T` shows tags, `O` a slider over time, and `,` and `.` move it |
| `Cmd+Shift+H` | Replace in all notes, or rename a tag or property |
| `Cmd+Shift+N` | Add a line to today's note |
| `Ctrl+Alt+Cmd+N` | The same from any other app, once it is turned on in the command palette |
| `Cmd+Shift+A` | Changes by agents: accept, reject, undo |
| `0`, `+`, `-`, arrows | In a drawing: show all, zoom, move the view |
| `V`, `P`, `R`, `O`, `A`, `T`, `Delete`, `Escape` | While a drawing is edited: choose, pen, box, ellipse, arrow, words, delete, stop |
| `0`, `+`, `-`, arrows, `Enter`, `Delete` | On a canvas: show all, zoom, move the chosen card, edit it, delete it |
| `Alt+arrows`, `Cmd+arrows`, `F` | On a canvas: go to the next card, add one beside it, fold a chosen group |
| `Cmd+D`, `Cmd+Shift+D` | Today's note (while not writing); this week's note |
| `Cmd+E`, `Escape` | Start and stop writing with the keyboard |
| `Cmd+Z`, `Cmd+Y` | Undo, redo (also takes back an agent's change) |
| `Alt+arrows`, `Cmd+arrows` | While writing: by word; to the start or end of the line or note |
| `Ctrl+A`, `Ctrl+E`, `Ctrl+K` | While writing: start and end of the line, delete to its end, and the Mac's other Ctrl keys (`B F P N H D`) |
| `Cmd+B`, `Cmd+I`, `Cmd+K`, `Cmd+/` | Bold, italic, link, comment |
| `Cmd+L`, `Cmd+D` | While writing: check or uncheck a task; delete the line |
| `Cmd+Alt+Up`, `Cmd+Alt+Down` | Move the paragraph, list item or table row |
| `Tab`, `Shift+Tab`, `Enter` in a table | Next cell, previous cell, the cell below; at the end a new row |
| `Cmd+Shift+V` in a note | Paste as plain text |
| `Ctrl+Shift+Cmd+Right`, `Ctrl+Shift+Cmd+Left` | Choose more, or less, around the cursor |
| `Cmd+S`, `Cmd+Alt+F` | Save now; find and replace in the open note |
| `Cmd+;` | Add a property |
| `Cmd+Shift+;` | While writing: words for the unknown one at the cursor, or for the next one |
| `Cmd+Shift+V` | Next view of the open base |
| `Cmd+Alt+[`, `Cmd+Alt+]` | Fold or unfold the section; fold or unfold everything |
| `Cmd+Shift+Enter` | Only the note, without sidebar and tabs (`Escape` leaves) |
| `Cmd+Shift+S` | Star the note, or take the star away |
| `Cmd+N`, `F2`, `Delete` | New note, rename or move, delete (Delete only while not writing) |
| `Cmd+Shift+Y` | Versions of this note: compare, copy, restore |
| `Cmd+Shift+G` | Git panel: commit ticked files or insert a commit, or pull and push with its button |
| `F5` | Show a note as slides when it has `---` lines, else step by step; arrow keys go on and back, `S` shows the words for the speaker |
| `Cmd+Shift+M` | Turn all movement off or on |
| `Cmd+,` | Settings; there `Up` and `Down` choose, `Left`, `Right`, `Enter` and `Space` change |
| `Cmd+Shift+L`, `Cmd+Alt+Z`, `Cmd+Alt+0` | List look changes, undo the last look change, restore the default look |

The keys follow Obsidian's defaults on a Mac where both apps can do the same thing, and "Your own keys" in the palette changes them. The looks are in the settings and the command palette.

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
