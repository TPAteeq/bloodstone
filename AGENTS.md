# Bloodstone: notes for agents

- This is a Mac port of Bloodsidian by sakib3201. The Blood packages are still called `bloodsidian` and `bloodsidian_mcp`, so that
  changes can be exchanged with it.
- **On a Mac:** `tools/package-mac.sh` builds the app. `app/system.blood` and `app/native/host_mac.m` hold what only the Mac does:
  the vault picker, copied pictures, and the program's own path. `tools/setup.sh` and `just build` are for Linux.
- **Commands:** `just setup`, `just run`, `just test`, `just check`. Plain `blood build` fails without the
  `BLOOD_CC` that the justfile sets.
  - `just shot out.png "Every block.md" [--size 1200x800]` draws a sample note to a picture without a window. Look at
    the picture after every visible change. Do not open windows or capture the screen.
  - `just open-all [VAULT]` opens every note without a window, times it, and proves that nothing changed.
  - `just scroll-measure` prints frame times for a long note. Run it after changing how rows are drawn.
  - `just bench VAULT [OTHER_PROGRAM]` times every operation and shows the memory after each, next to an older build if one is
    given. Run it after changing something that is used often. The other program needs `../assets` beside its folder: without
    fonts it looks faster and smaller than it is. A single run varies much; compare in turns.
  - `tools/search-speed.sh [OTHER_PROGRAM]` makes 6,000 notes and times the search with each operator. Run it after changing the search.
  - `just try-loop` runs the real window loop off screen on a copy of the sample vault. Run it after changing
    `app/main.blood`, watching or saving.
  - `just shot out.png "Garden plan.md" --edit --at "Beans" --show names` also draws the cursor and the boxes
    (`new`, `rename`, `retitle`, `delete`, `names`, `conflict`, `selection`). `--check --edit` times typing and saves nothing.
  - `just shot out.png "Home.md" --find beans` draws the search; `--show split|props|property|found` the rest of slice 4;
    `--show git|commits|run|output` the git panel and running code (nothing really runs).
  - `just torture [SECONDS]` lets the app and a script change the same notes, and fails if one word is lost.
  - `just light-graphics` builds a graphics library that uses less memory; `just setup` undoes it.
  - `just vendor NAME` copies a Blood package into `pkg/` (`psychoscript` comes from its own repository); `just vendor --verify` checks that none was changed.
  - `just try-agent` lets a pretended agent work in the off-screen app through `bin/bloodstone-mcp`. Run it after
    changing `lib/bridge`, `mcp/` or `app/agent.blood`.
- **Layout:** `lib/` holds small packages without a window (`theme`, `note`, `vault`, `rich`, `draw`, `index`, `base`, `dataview`, `canvas`,
  `state`, `save`, `export`, `script`, `bridge`, `diff_note`, `coderef`, `repo`, `runner`,
  `motion_steps`, `graphify`); `app/` holds the window; `mcp/` is the program agents start.
  Colours and sizes come from `lib/theme` only.
- **Small windows:** below `space.slim` (640) `State.is_slim` lays the sidebar over the note (`State.drawer`, `--show drawer`), makes rows
  44 high and shows one tab. Look at 390x780 as well after changing how something is laid out.
- **Pictures:** `lib/draw` turns a Mermaid block, a table with a `chart` block or a formula into a `Drawing`: a list of
  named shapes. `app/blocks/shapes.blood` alone paints it. Keep shape names stable: S8 animates by them. What cannot be
  drawn returns a `Trouble` with a line number, never a half picture. `--show large|told` draws an enlarged picture or a
  chart's numbers; `just open-all` counts what is drawn per kind.
  Mermaid: `sequence`, `gantt`, `states` (read) with `boxes` (state, class and table diagrams laid out by `flow`), and `tree` (mind maps, timelines).
  Names come from `Names.take` in `lib/draw/names.blood`, one per shape. Numbers of a reader are checked (`count_in`), and text is cut at letters only.
- **Notes in notes:** `app/embeds.blood`. `Pane.inner` is the shown note that has the cursor; its text is that note's own draft.
  `app/editor/aimed.blood` decides once which note a click or key is for, when it comes (`State.wish_here`, `State.wish`): never push a bare `Wish`,
  and never look for the note again later. A place that cannot be found for sure is refused with a line. What is drawn on a block and changes it (a box, a button) asks `State.ask_block`. Everything that reads or changes the text at the cursor asks `State.pen_place` (`app/pen_place.blood`) for the draft, the place and the note, and writes links for that
  note; `State.edit_shown` makes a change of several places there and refuses what the embed does not show. `State.path` and `open_draft` are only for what is about the tab: its name, star, versions, properties, export.
  What was previewed is compared by path and text before it is written. `app/meet_tests.blood` runs every command of the palette with the cursor in an embed; one that changes the open note needs a reason in `FOR_HOST`. `--show embed` puts the cursor in the first one.
- **Slides and the map:** `lib/note/slides.blood` says where slides end, `app/slides.blood` and `app/mind.blood` draw over the whole window.
  `note.talk_of` decides once, on each note's own blocks as they were read, and writes it in `Block.role`. Nothing that is put in later (an embed, an answer) makes or unmakes speech or a slide.
  What others may see is made from `Talk.watched`; while `Library.watching` is set, all that is shown inside (notes, cards of a canvas, `ad-` boxes) comes like that too, through `Library.inlaid` alone, and a remark without an end hides the rest. In doubt a whole block is speech, and the message after the export says so.
  `--show slides|slides-next|speech|mind|mind-folded|export-slides|save-mind`; the last two write a file, so set `BLOODSTONE_EXPORTS`.
- **Stand-ins:** `app/blocks/given_blocks.blood` puts blocks in the place of `ad-` and `toc` code, in a group `Found` like a query's answer,
  so that they take no cursor; `Page.boxed` says where their tasks are written. `app/blocks/captions.blood` reads what stands behind the `|` of a picture.
- **Columns, rows of pictures, wide tables:** `app/blocks/strips.blood` lays rows of a strip beside each other: the first row (`Strip.head`) has the height of all, so ask `Reader.top_of`,
  `high_of` and `on_show`, never the list. `gallery.blood` groups pictures (`GroupKind.Beside`, `Cell`), `wide_tables.blood` slides tables. A new feature that maps points must go through `row_at`.
- **After the page is made:** definitions behind an empty line (`Page.join_definitions`) and numbers of formulas (`Note.number_formulas`, `Block.tag`, `Inline.shown`) need more than one paragraph, so they are worked out in
  `make_page`, never in `note.read`, which reads only what changed. What such a pass shows must not move letters: `Inline.shown` is drawn, the text stays.
- **Boxes that are no tasks:** `app/blocks/box_clicks.blood` ticks boxes in cells (`Style.box`) and in `ad-` code (`Page.boxed`); it looks at the file again and changes one byte.
  `app/seen.blood` keeps what was on show at a click: when the note says something else by then, the row, line or comment must stand once in both texts, or nothing is done.
  A row counts with its source (`Block.boxed`) and its marks, and only boxes that the reader draws are asked for, never raw lines. `Page.split` parts a page into slides in one pass.
  `Page.carry` there takes every list of places along when blocks are kept, moved or joined: a new list belongs in it, and nothing else may change `block` numbers.
- **Comments:** `lib/note/comments.blood` says which `%%remarks%%` are for people (`Block.said`) and tries a new one on a copy; `app/comments.blood` draws and changes them. `--show comments|comment|viewer|linkcards`.
- **Script blocks:** `lib/script` alone runs scripts, with Psychoscript, under limits, on a thread of its own. The prelude is
  one line, so that line numbers hold. Moving a control never changes the file; "Save as default" writes `//=` lines.
- **Plugins:** `docs/plugins.md` says what they can do and lists the ways to cheat. `lib/plugin/run.blood` runs one with Psychoscript and checks every wish against what the user allowed: never trust
  the prelude for that. `lib/plugin/home.blood` alone reads and writes `~/.config/bloodstone/plugins/`, `plugins.json` and `commands.json`; the code that runs is the text whose hash was compared.
  `real_folder` there turns an entry of the list into the folder to act on, and refuses links; nothing builds such a path itself. A file that is there and cannot be read is never written over. `Home.code` reads anew
  before and after each run whether the plugin is on. Every end of a run is a `PlugSaid.Ran` or `.Stopped`, as only these clear `busy`.
  `app/plug_run.blood` works on a thread of its own, `app/plug.blood` does what a plugin wants (all or nothing, one undo step, other notes through the inbox), and `app/plug_panel.blood` draws. A new
  function for plugins needs a permission in `run.blood`, a line in the docs and a test that it fails without. A change of what exists raises `API`. Never read a plugin from a vault. The samples in `examples/plugins/` are run by `samples_tests.blood`.
  `--show plugins|plugin|plugin-ask|plugin-panel|ownkeys|ownkey|macros|macro|press` draws made-up ones.
- **Own keys, macros, buttons:** `app/own_keys.blood` keeps them by `Command.lasting`, the name that stays the same whatever is open; when a command's name changes, add the old one there. A button in a note (`app/note_buttons.blood`)
  does only what `HARMLESS` lists without a question: no command that changes a file or starts something may stand there; a test runs each one. A macro's step says that it failed with `State.fail_step`, or changes nothing in `State.marks`: a new kind of step that writes belongs in `aim_of`.
- **Agents:** a request goes from `mcp/` over the socket in `lib/bridge` to `app/agent.blood`, which answers between frames.
  A change names the version it was made for, is one undo step, and gets a mark. Agents can never run code blocks.
- **Changes by agents:** `app/inbox.blood` lists them. In a note on screen a change is made at once and listed as `applied`; in any other note it
  waits (`waits`), and `State.decide_changes` makes it through `change_note` once the user accepts. `fit_change` finds its place in the note as it is now, or
  refuses. Taking one out needs certainty: the draft follows the agent's text (`Draft.spots`, also through undo and redo), and without that `fit_undo`
  takes only what is there once and never was there before. An agent may name only what `is_own_file` allows. The list is `inbox-NAME.json` in the app's
  state, never in the vault. All windows of a vault share it, so never write it whole: every change is an `InboxOp`, made to the file as it is now, with the turn taken
  (`app/turns.blood`), and kept until that worked. Before a note is touched the list says what comes (`Halfway`); once the copy of the app that
  wrote it is gone (`copy_runs`), another one compares the note (`look_halfway`) and asks the user when it tells nothing. No frame waits for the turn: it is tried again after `TURN_AGAIN_NS`. An agent hears `waits` only after that. `app/inbox_panel.blood` draws it with `draw_compared` of the versions panel. `--show inbox|inbox-empty`.
- **Quick capture:** `app/native/capture_mac.m` has the key for all apps (⌃⌥⌘N, `RegisterEventHotKey`, which needs no permission) and the small box, a
  panel that does not make the app active. It only hands lines over: `app/quick_capture.blood` keeps every line in `captured-NAME.json` until today's note is on disk with it
  (`tend_captured`), offers what is left at the next start, and tells by the number of equal lines whether one got there. Off by default,
  kept for each vault (`Saved.capture`), never on without a window. Nothing here can test the key itself: try it by hand after changing the native part.
- **Spelling:** `app/spelling.blood` and `app/native/spell_mac.m`. NSSpellChecker is asked on the main thread only, and checks in the background (`requestCheckingOfString`); its answer comes on a
  thread of its own and waits behind a lock. Only paragraphs on show are asked for, 350 ms after the last key, and what was said is kept by their text (`Spelling.known`), so the length of a note costs nothing:
  `--check --edit` times typing with and without it. `words_to_check` puts spaces over what is no language and keeps all places. While a paragraph is written in, `carried` keeps the marks of its
  unchanged part. Places are only true for the text they were found in, and the number of a text begins anew after another program's change: `stands` compares the word before anything is offered or changed.
  The list is the one for names (`Offer.Spelling`). `--show spelling|suggest` with `--edit --at` asks the real dictionaries; tests use `FakeSpell`.
- **Code in notes:** `docs/diff-block.md` has the formats. `lib/diff_note` reads patches and gives lines stable names for S8;
  `lib/coderef` finds live code; both are drawn by `app/blocks/diff.blood`. `lib/repo` alone starts `git`. Only `sync.blood` in it reaches a remote, after a click: never forced, and a conflict leaves everything as it was. It works with the ids of commits it has checked, never with the name of a branch: others may move that in between (`race_tests.blood`). Two lines are joined with `merge-tree` and `commit-tree`, apart from the files. `take.blood` takes the result in with `read-tree -m -u` and then `update-ref`, which read no settings for merges: never use `merge`, `reset` or `checkout`, and no kind of force for a push. `refs/bloodstone/unfinished` stands while files change; while it does and the files are not clean, nothing is committed by itself or sent. Every write of a ref has `--no-deref`, and `look` asks `is_own_ref` first, as a ref may lead to a branch. What a broken pull wrote is taken aside by `save.Notes.take_aside` before it is compared, never written over or deleted. `SWITCHED_OFF` in `repo.blood` says for each call which settings of a repository could change it, and `unfit` and `filtered` refuse the rest: a new call of git belongs there. It goes to an address, never to the name of a remote, and git hears that address through its environment only, as it may hold a password (`far` makes a new random name for each run, so that no setting can be made for it). It is not started in a vault
  before the user has said that the repository is theirs (`State.ask_git`, `More.git_mine`): a repository can name programs that git starts.
- **Running code:** only `lib/runner` starts it, only through `State.want_run` after a click, and it asks once per note and
  again for every new text. `tools/write-places.sh` fails if `lib/bridge`, `lib/script`, `mcp/` or `app/agent.blood` can reach it.
- **Movement:** state changes at once and only the picture follows; `app/player.blood` holds all of it. `lib/motion_steps` is
  the clock for steps, `lib/draw/tween.blood` what lies between two pictures. `Pictures.still` turns everything off.
  Panels fade with `State.risen`, never with `fade_enter`: Blood gives no keyboard to what is not visible yet.
  `--show playing|played|steps` draws a moment of it; `app/motion_tests.blood` presses keys during every movement.
- **When it draws:** `app/pace.blood` holds pictures back to one for each refresh while much moves, or they wait in a line and everything runs
  behind the fingers. Letters and clicks never wait. Without a window nothing is held back, so try a change of it in a real one, on two displays.
- **Graphify:** `lib/graphify` alone starts the `graphify` program, on a thread of its own, when the graph opens and 2.5 s after notes
  changed. It writes to `~/.local/state/bloodstone/graphify/`, never into the vault, and gets no keys. It is never fetched. A map in the
  vault (`graphify-out/graph.json`) with ideas or supposed links is read instead. `app/graph_map.blood` adds the map to the app's own links and
  never takes one away; `app/graph_ask.blood` asks, `app/graph_side.blood` draws what stands beside the graph, `lib/theme/groups.blood` has
  the colours. `--show graphify|headings|community|dot|no-graphify` runs it at once; `graph` and `near` use only the app's links. A web page has none.
- **Graph:** `lib/index/links.blood` finds the links, `lib/draw/graph_layout.blood` places the notes on a thread of its own, always
  the same way, and `app/graph.blood` draws them. `--show graph|near` draws it; `just open-all` times it.
- **Tabs and files:** `app/sheets.blood` says by a file's ending what a tab shows; `lib/vault` lists such files as `EntryKind.File`.
  The graph sees notes only; search and the links to a note see canvases too. A new kind of file is added in both, and its ending in `save.WRITTEN`.
- **Canvas:** `lib/canvas` reads JSON Canvas and gives every change as byte edits, so unknown fields and their order stay. A canvas is a
  `Draft` like a note; `app/canvas/desk.blood` holds what is on show, `hand.blood` what the pointer does, `writing.blood` the text of a
  card. That text is a draft of its own (`Draft.card`), is put into the canvas by `keep_cards` at once, and is never saved itself.
  `app/canvas/clicks.blood` follows links and ticks tasks in cards, and keeps the text of all canvases (`State.shelf`) for the search and the links to a note.
  `--show canvas|card|group|line|write|far|badcanvas` draws it. Cards are laid out with `Theme.scaled`, so nothing is stretched.
- **Drawings:** `lib/sketch` reads Excalidraw files (`holder` finds the drawing in a note, `packed` is LZ-String), turns elements into
  triangles, and gives changes as byte edits (`change`). `app/sketch/scene.blood` reads them on the thread for pictures, `desk.blood` moves
  the view, `hand.blood` changes a drawing through its `Draft`, after reading the result again. `--show near|far|link` and `--check` cover it.
  What is read only in part is marked `partly` and never changed; a change edits single numbers, and `random_tests` checks that all other
  bytes stay. One element makes a limited number of triangles (`MOST_MADE`), and one frame a limited area of them (`MOST_BOXES`).
- **The look:** `lib/theme/settings.blood` names every setting that may change and refuses what could not be read or used; add new
  colours and sizes there as well. `app/look.blood` wears, undoes and lists changes; `lib/state/look_file.blood` alone writes
  `~/.config/bloodstone/look.json`. Runs without a window touch it only when `XDG_CONFIG_HOME` is set. `--show look` draws the list.
  `lib/theme/kept.blood` changes the text of that file: never write it anew, or comments and settings of a newer version are lost.
- **Settings panel:** `app/settings.blood` (`State.setting_rows`) lists rows and has no settings of its own: a change goes through `change_look` or sends the
  message that the palette sends. Obsidian's own are only told. A damaged look.json is never written over. `--show settings|settings-end`.
- **Code or words:** `lib/note/stretch.blood` (`stretches`) alone says what in a note is code, with the parser that `read` uses. Links, tags, tasks and
  `closed_parts` ask it; never look for fences anywhere else. `stretch_tests` compares it with `read` on random notes.
  It hides private remarks with `veil.blood`, as `read` does: tags and tasks in one do not count, and links in one do, so that a
  rename keeps them.
- **Links and tags:** `lib/index/around.blood` finds what links to a note, what only names it, and all tags; `app/around.blood` draws them in
  the panel beside the note, `app/peek.blood` the card at a link, `app/grow.blood` makes missing notes. `--show links|tags|peek` draws them.
- **Looks:** Blood is the default (`Colors` in `lib/theme/theme.blood`); `lib/theme/looks.blood` has the others as changes of it, all listed in `LOOKS`; a test there works out their contrast. `app/daylight.blood` follows
  the Mac, asks `Daylight` once a second, and changes colours only when its answer changed. `--show light|dark|sepia|contrast`,
  or `--show light-graph` and the like, draws one. `color.blue` is the accent, whatever its colour is.
- **Commands:** `app/commands.blood` lists what the palette offers (`--show commands`). Add a new key there as well.
- **Memory and rest:** `app/memory.blood` makes the C library give large pieces back, and forgets the text of all notes a minute
  after the last search. The window loop waits 250 ms at a time once nothing was drawn for two seconds. `index.Doc` keeps
  a note once, in small letters without accents; `Doc.text()` puts back what was changed.
- **Search operators:** `lib/index/ask.blood` reads what was typed, `answer.blood` finds it, and `pattern.blood` says how large a regular expression may be, also
  for queries. Plain words still go the short way through `Books.best`. `app/search_signs.blood` answers in slices of 10 ms and draws the list of operators.
- **Same letters:** `lib/index/letters.blood` says which letters count as the same. The search uses `plain`, which drops accents; whatever changes
  text or names a note uses `CASE`, which only joins the two ways of writing a letter. Places in a plain text are not those of the note: `Walk` turns
  one into the other. `letters_table.blood` comes from Unicode's list.
- **Keys in panels:** a panel that covers the window holds back all other keys, so call `draw_keys` inside each panel.
  Only one panel is open at a time (`State.close_panels`), and a question (`State.ask`) lies over all of them and gets every key.
  A new panel or shortcut belongs in `app/panel_keys_tests.blood`, which presses all keys over all panels.
- **In the browser:** `web/build.sh FOLDER` builds the app as WebAssembly for the demo in `../bloodsidian-web`, which calls it from
  `demo/build.sh`. `web/in_browser.blood` keeps the notes in memory behind `vault.Files` and `save.Notes`, and does between
  frames what threads do on Linux. `State.in_page` leaves out git and running code. When the window loop in `app/main.blood`
  gets a new duty, see whether `web_ready` needs it too, build it, and run `node tools/demo.mjs` in the website.
- **Test notes:** `testdata/vault/`, described in `testdata/README.md`. Never copy text from a real vault.
- **Blood is pinned to 0.0.25**, the packages in `pkg/` to 0.0.22, and changes quickly. Use `blood guide`, `blood guide ui` and `blood map --sig`
  rather than memory.
- **Never edit `pkg/`.** It is an unmodified copy of Blood's packages.
- **Writing:** the file's text is the only truth. Every change replaces one range of bytes in a `Draft`
  (`app/editor/draft.blood`); never rebuild a note from its blocks. Without `--edit` the app only reads. Try `--edit` on a copy: `just try-edit`.
- **Private remarks and Obsidian's own signs:** `lib/note/veil.blood` hides `%% %%` and `<!-- -->` before Markdown is read. `read(src, strict: true)`
  is for what others see: an unclosed remark hides the rest of the note (`Note.cut`). `lib/note/held.blood` takes note links, formulas and
  escaped signs out of a paragraph and puts them back.
- **What is shown at the cursor:** `lib/note/live.blood` gives the block being written as it reads, with only the touched signs open, and a place in the
  file for each letter; `app/editor/live.blood` says which blocks stay raw (`is_special`). `app/editor/live_tests.blood` fails when a click moves a row.
  `lib/note/moving.blood` moves items and paragraphs and reads the result again, `lib/note/grid.blood` cuts a table into cells and changes its rows and columns.
  `app/editor/tables.blood` has Tab, Enter and the palette for tables, and `cells.blood` guards the bars, which cannot be seen while a cell is written in.
  `app/editor/guard.blood` tries every op that writes in a drawn table on a copy, reads the table there, and writes the same edits into the document as one step only when no other cell changed. A new op that writes belongs in `meant_by`.
  `app/editor/chosen_bar.blood` is the bar over chosen words; `--at WORD --show chosen` draws it.
  `app/editor/compose.blood` turns the Mac's input method on for notes and has the Ctrl keys.
  Letters of the keyboard are `.Commit`, and `State.keys` says whether they belong to letters that were put in a note already
  (`Draft.late`): never guess that from the text or the time. All clicks of a frame are measured before its first op (`State.aim_all`).
  `app/editor/model_tests.blood` writes at random and compares with plain text.
- **Folders:** `app/folders.blood` (`State.tidying`) has the tree's menu, dragging and questions; `lib/save/save.blood` alone moves folders
  or puts them in the trash, never through a link. `index.Move.folder` keeps the links. `--show newfolder|deletefolder|treemenu` draws them.
  `Outcome.Unsure` means moved, but not confirmed by the disk: ask `is_done()` after a move.
  `app/chosen.blood` (`State.tidying.several`) chooses several and moves them one by one through `rename_note`, from frame to frame; `Renamed.several` takes all back,
  the last one first. `--show several|deleteall|moveall|notmoved`. `State.as_on_disk` gives folders the disk's spelling.
- **Finding one's way:** `app/way.blood` joins the sidebar, names and tabs to the shared files: one message, `Msg.Way`, one field, `State.way`, and `lib/state/way.blood` for what is kept.
  `app/order.blood` has the order by hand; `lib/vault/arranged.blood` reads and changes its file `.bloodstone-sidebar` line by line, so what a newer version wrote stays, and `lib/save/sidebar.blood` alone writes it: windows take turns by a lock on the vault's folder, other programs are noticed as with notes. Names with outer spaces stand in quotes there, as in JSON. It is the one hidden file that `lib/vault/watch.blood` tells of.
  `app/faces.blood` reads titles, icons and first words in slices, and only while something shows them (`wants_glances`); ask `State.name_of` for a name in a list, never `file_title`. `app/glyphs.blood` has the icons as lines.
  `app/folder_notes.blood` opens folder notes and `[[Folder/]]`, `app/side_views.blood` draws the views, `app/crumbs.blood` the trail (it makes `space.tabs` higher, so places stay true), `app/desks.blood` pins and workspaces.
  `app/trash_bin.blood` shows `.trash`, and `lib/save/trash.blood` alone takes things out of it or deletes them. Each needs the mark (`Notes.mark`) of what the user looked at; `Notes.throw` tells the new name. `app/search_ways.blood` answers `created:`, `modified:`, `links-to:` and `linked-from:` (`lib/index/ask_more.blood`).
  `--show titles|faces|sorting|siblings|tagview|listview|recentview|trash|workspace` draws them.
- **Two sides:** `State.pane` is always the side with the keyboard, `State.other` the second one. To work on the other one,
  call `s.flip()`, do it, and flip back. Drafts are shared by both sides; what is typed is an `Op` for one side.
- **Who may write:** `lib/save/save.blood`, with `disk.blood` beside it, alone changes notes. It compares, swaps and checks, and never replaces a
  version it has not seen. On disks that cannot swap (ExFAT, FAT, HFS+) `take_place` in
  `lib/save/disk.blood` renames the new file over the note right after a last look, so there is nothing to repair at the next start.
  Known and accepted there: text is lost when another program puts a new file in the note's place in that moment or pauses in the middle of writing into it, and on ExFAT a new
  name can replace a file that another program makes in the same moment. Set `BLOODSTONE_TEST_DISK` to a folder on such a disk and run `disks_tests.blood`. `lib/state/saved.blood` writes only the app's state in `~/.local/state/bloodstone/`, and
  `app/browser.blood` alone may start a program. The app reads the vault only through `vault.Files`, and what an agent names through `vault.read_note` or `read_inside`, which look again at where the file was after reading it: a link may have been put there. `just check` fails
  on anything else. Run `just torture` after changing drafts, saving or watching.
- **Names and links:** `lib/index/moves.blood` decides which links must change after a move, `app/rename.blood` changes them, through
  the draft of a note that is open or through `lib/save`, and takes them back. `just torture` renames as well. For headings, `lib/index/headings.blood` decides: a link
  changes when one of its names meant the heading, and every new link is looked up again in the note as it will be. `app/headings.blood` gives the plan to `app/sweep.blood`.
- **Properties:** `lib/note/props.blood` changes only what it can write back safely; everything else is `Raw`. `lists.blood` reads tags and
  aliases from such lists too, with their places, and `escapes.blood` has the signs behind a backslash. Compare names of properties with
  `note.is_tags` or `note.is_called`, never by letters.
- **Order of names:** `index.name_key`, made once for each name, for the tree and for bases.
- **Changes in many notes:** `app/sweep.blood` plans, does and takes back every one of them (replacing, tags, properties, merging, a line for
  today's note), and `app/sweep_panel.blood` draws the preview. `State.change_note` changes a note only while it says what it said when the
  change was planned. `State.may_go_back` keeps the way back; `index.carry` keeps what was typed since. `lib/index/swaps.blood` and
  `lib/note/tags.blood` find the places. `--show replace|tagnames|tag|key` draws it.
- **The vault itself:** `app/vault_tools.blood` has the order of the tree, today's lines, unique notes and merging; `app/unused.blood` finds
  files that nothing uses. When it is not sure, a file counts as used. `--show unused|throw|capture|merge` draws them.
- **Bases:** `lib/base` reads `.base` files and works out their tables without a window; what it does not know becomes one message, never a
  wrong table. `app/bases/` holds the rest: `sheet.blood` reads the notes and lays the lines out, `draw.blood` draws, `act.blood` clicks and changes
  cells through the note's draft. `order:` and `sort:` of a view are changed by `lib/base/change.blood`: it rewrites
  their lines, reads the result again, and refuses when anything else differs. `columns.blood` asks for it, through a `Draft` of the base. `--show columns`.
  `app/losses_tests.blood` does everything to many odd boards and bases and looks for lost words, comments and bytes. Add new changes there.
  `--show cards|list|groups|sorted|cell|board|moving` with
  `--note "Seeds/Seeds.base"` draws one; `just open-all` times every view.
- **Boards of bases:** `app/bases/kanban.blood` lays out, drags and draws a `type: kanban` view; `lib/base/board.blood` finds the numbers for an order by hand and says which
  property holds it (`View.by_hand`: the first one in `sort:`, by its name, as Obsidian has no key for it). A drop is a `KanMove`: all notes are compared and read again first, then
  all change or none, as one `BaseStep`. Undo does the same: a step holds the way back itself (`Followed`), as drafts go away, and `State.hear_returned` says what came back when a
  save fails between two notes. `one_each` in `run_moves` makes sure that each note is written once, from one text. A board that is cut across has at most `base.MOST_LANES` lanes, and beyond that says why (`Table.stop`). `lib/note/put.blood` writes the value, and lists from their values (`put_items`), never through a typed line. `columnWidth` is only known from real vaults; the other keys are in Obsidian's help.
- **Changing a base without YAML:** `lib/base/filters.blood` (filters, off ones as `# off:`), `setting.blood` (one key of a view, a new view) and `fresh.blood` (what a new note needs to pass) change a text and read it again, like
  `change.blood`. In the app `sift.blood` is the list of filters, `setup.blood` the palette's part, `fresh.blood` new notes. All go through `ColumnWish.more` and so have the same undo. `lib/base/nested.blood` reads `a.b`.
  `--show filters|filter-offers|swimlanes`, with `--edit`.
- **Calendars of bases:** `app/bases/month.blood` lays out, drags and draws `type: calendar`; a drop is a `KanMove`, and `note.put_day` changes only the letters of the day. With a zone only the day here has to be right (`KanWrite.days`). `--show calendar|week|day-moving`.
- **Panels of `app/data.blood`:** filters and flashcards share one message (`.Data`), one place in `State` and one box. Add a `DataPanel` there instead of new lines in `state.blood`.
- **Flashcards:** `lib/note/cards.blood` reads cards and days in the way of the plugin Spaced Repetition and writes one comment; `app/cards.blood` asks them. Entries it does not know stay letter by letter. It looks for signs only in the `covered` text, where code is hidden as `stretches` finds it; equal cards are told apart by their number (`Dealt.nth`). `--show decks|flashcard|answer` with `--note Flashcards.md --edit`.
- **Related notes:** `lib/index/kin.blood` reads all notes in slices and keeps nothing; `app/kin.blood` runs it while the links are on show. After notes changed it starts again, at most every two seconds, and the old answer stays until the new one is there.
- **Plan of the day:** `lib/note/dayplan.blood` reads and writes the times of a line, `app/dayplan.blood` draws the column (a tab of the panel beside the note) and drags. All changes go through `State.change_line`. `--show day|day-drag`.
- **Timer:** `app/timer.blood`; `lib/note/spent.blood` writes `[spent:: 25m]` in front of the signs of the plugin Tasks. The running one is `Saved.timer`. It keeps its line as `note.Kept` (`lib/note/keep.blood`): `Draft.held` follows it through every edit, a set of edits in one go, and after any other change it is found surely or not at all. A line that was seen to go comes back only with undo or redo (`Kept.places`, by the number of steps) or with the clip that was cut. Find the line and write in the same text: no second `fresh_draft` between. A drag in the day asks `note.same_spot`. Time without a sure task goes to `Saved.spare`. Never look for the nearest equal line there. `--show timer|timer-over`.
- **Trackers:** `lib/draw/tracker.blood` reads the block and draws it, `app/queries/tracked.blood` looks the days up. The block goes the way of a query, and its answer is a `tracked-days` block with the numbers, which is drawn like a chart. Shapes of days are called `day 2026-12-16`.
- **What the graph shows:** `app/graph_pick.blood` has the filter, colours, tags, moved dots and the slider. The filter and the slider only hide dots (`Graph.shown`), so nothing is placed again. `State.dress_chart` puts colours in the place of groups and adds tags. Kept in `Saved.graph`. `--show graph-filter|graph-tags|graph-time`.
- **Order on a canvas:** `lib/canvas/arrange.blood` lines up, spreads and folds, `app/canvas/arrange.blood` has the keys. Ask `Desk.own_area` and `Desk.is_hidden` for places, never `board.nodes[n].at` alone. Whatever moves or adds a card calls `State.move_cards`, which opens folded groups and refuses places that cannot be read again. `app/canvas/preview.blood` makes the picture of a canvas in a note (a `canvas-view` block).
- **Order of painting:** what a part paints after a child part does not show. Paint first, then add buttons.
- **Time zones:** a time in a base is what the clocks here showed. `World.zones` (`lib/base/zones.blood`, filled by `State.tell_time`) turns UTC into that for the time itself; never add
  today's shift to a time of another day. The table ends in 2060 and goes on by the rule of its last 28 years; it is made anew when `/etc/localtime` leads elsewhere. `vault.Files.Real` alone knows when a file was made (`lib/vault/native`).
- **Bases in exported pages:** a strict page asks for a base like for a query (`put_base`, `State.base_answer`), so it is made of what the notes say to others.
- **Queries:** `lib/dataview` reads `dataview` and `tasks` blocks and answers them in slices, with the values and dates of `lib/base`; what it does
  not know is named, never guessed. Its answers are ordinary note blocks. `app/queries/run.blood` reads the notes together with bases and works
  between frames, `page.blood` puts the answers in the place of the code (`GroupKind.Found`, `Page.asks`, `Library.answers`). A tick in an answer
  goes through `app/tasks.blood` (`TasksAct.TurnAt`). Every loop in the evaluator pays from `Spot.left`; `random_tests.blood` checks that with
  random queries. `ways.blood` reads the settings of both plugins. Try `--note Queries.md`.
- **Obsidian's settings:** `lib/vault/settings.blood` reads `.obsidian/`, and nothing writes there. `lib/note/template.blood` knows the
  date signs, and `note.unknown_sign` names one it cannot fill in: never make a note with such a name. `State.open_diary` makes daily and weekly notes.
  `lib/vault/excluded.blood` reads "Excluded files"; `State.aside.out` has the paths and
  `aside.slow` the patterns given up for their work. New lists of notes for people use it; sweeps, backlinks and renames must not.
  `State.week_start` is where weeks begin on the screen; `note.named_week` gives the week that a row's note is named after, which only the format decides.
- **Copied pictures:** `Clip` in `app/browser.blood` starts `wl-paste` on a thread of its own, until Blood can do it (its issue 171).
- **Text in pictures:** `lib/eyes` alone starts the reader: this same program with `--read-pictures` (`app/native/reading_mac.m`), which shuts itself in a sandbox, loads
  Vision or PDFKit only there, and ends when nothing is left to read. `app/sight.blood` asks for it at the first search and puts what it finds below the notes. Files come only
  through `vault.read_picture`, and only `vault.for_outside` says what another program may open.
- **AVIF and pictures that are too large:** `app/shrink.blood` asks the same reader (kind `s`, `Eyes.shrink`) for a picture no longer than the screen needs, when `decode` cannot read it or says
  "it is too large". The thread that decodes pictures has a reader of its own, which ends after 3 seconds of rest. Parts of drawings (`load_scene`) do not go there.
- **PDFs:** `lib/eyes/pages.blood` asks the same reader for pages, words and outlines (`app/native/pages_mac.m`), and `hand_over.blood` never waits for a process that stopped reading. `app/pdf/papers.blood` holds
  what was read and asks for one thing at a time, `view.blood` is the tab, `in_note.blood` a page in a note, `quotes.blood` quotes to and from notes (`lib/index/quotes.blood` reads them). `--show pdf-find|pdf-contents|pdf-chosen|pdf-close`.
- **Words from outside** (a PDF, the calendar, the Services menu) go into a note only through `note.as_plain_words` (`lib/note/outside_words.blood`), and `note.as_said` reads them back.
- **Notes as PDFs:** `lib/export/press.blood` starts this program with `--make-pdf` (`app/native/paper_mac.m`), which prints the exported page with WebKit, without scripts and without a network. `app/press.blood` is the panel
  (`--show pdf-save`; `pdf-made` writes a file, so set `BLOODSTONE_EXPORTS` first).
- **Sound:** `app/sound/sound.blood`, played by this program with `--play-sound` (`lib/eyes/sound.blood`, `app/native/sound_mac.m`) in a sandbox. Files are judged by `vault.for_outside`. Every command and answer has the number of the sound it is for, and late ones are dropped (`Score`). `--show sound`. Tests answer by hand and play nothing.
- **What only a Mac has:** `app/mac/mac.blood`. Questions go out as JSON in `s.mac.asks`, answers come back to `State.hear_mac`; `app/native/day_mac.m` has the calendar, Reminders and notifications, `desk_mac.m` Services, the Finder, the dictionary and the voice.
  Only `may_ask` may open a window of macOS, and only right after a switch was turned on. Tests look at `asks` and never call macOS. Times of tasks are read by `lib/note/bells.blood`; what rang is on a list that all windows of a vault share (`app/turns.blood`), saved only after macOS was given the notification (`Ringer`), so a window that ends in between makes it ring twice and never not at all. `--show events` has made-up events. The texts that macOS shows are in `packaging/Info.plist`.
- **Spotlight:** `app/spotlight.blood` and `app/native/spotlight_mac.m`, off by default and only inside an app bundle. `spotlight-NAME.json` in the app's state says what was handed over.
  All running copies share it: take `spot_lock` and read it anew before every change, and never forget notes before `clear` worked. After turning it off every start clears again (`owed`) until it is turned on, as late uploads cannot be seen.
  Try it only with a scratch vault, a bundle identifier of its own and `--off-screen`, and turn it off afterwards. To look, a program must be signed with the same identifier.
- **Tasks, month, boards:** `lib/note/tasks.blood` and `lib/note/board.blood` read them and return the smallest `Patch`es; `app/tasks.blood`,
  `app/calendar.blood` and `app/board.blood` show them and change notes only through a `Draft`. `State.run_days` does their work before a
  frame, and `State.days.today` is the day. `--show tasks|tasksdone|calendar|dragging|card|addcard`; a board needs only `--note "Summer board.md"`.
  `lib/note/repeat.blood` makes the next one of a repeating task, or nothing when it is not sure; `lib/note/lanes.blood` and `app/lanes.blood` change lanes;
  `lib/note/task_set.blood` and `app/task_edit.blood` set days and priorities (`--show pickday|newtask`).
- **Help with writing:** `app/more.blood` joins the small features to the shared files: one message, `Msg.More`, and one field, `State.more`.
  `app/folds.blood` folds sections and lists (kept in the app's state, never in the note), `app/editor/offers.blood` is the menu after `/`, `#`
  and `[[`, `app/editor/parts.blood` the headings and blocks after `[[Note#`, `app/aliases.blood` the other names of notes for that list and quick open, `app/stars.blood` the stars and Obsidian's bookmarks, `app/counts.blood` the word count, `app/extract.blood` moves text to a new note.
  `lib/note/footnote.blood` numbers footnotes, and `app/feet.blood` puts them at the end of a page that is only read: there the blocks are not in the order of the file, so find one with `note_block_at`. `--show folded|folds|slash|hashtags|templates|stars|focus|extract` draws them.
- **Writing faster:** `app/editor/assist.blood` joins these helpers: one message (`MoreAct.Assist`), one op (`Op.Write`), one field (`More.assist`), and `assist_rows` makes the
  settings and the palette. Rules without a window are in `lib/note`: `templater`, `snippets`, `day_words`, `emoji`, `from_html`, `lines`, `carry`, `tints`, `tidy`. HTML from the clipboard is
  untrusted and only read (`HTML_MOST`, `HTML_DEEP`); it is asked for only when a paste waits. The list for words (`Offer.Word`) has nothing chosen until Down, so it never takes Enter or Tab.
  `lib/note/tidy.blood` reads the result of each rule again and leaves the rule out when a word or a block differs. `Draft.zoom` hides rows only in the reader; the text stays whole.
  Words from outside go through `words_from_outside` once, after they are joined: half a sign looks harmless. What is held or offered over time
  carries its path, its side and `Draft.version()` (`doc.rev()` starts again when a file is read again), and `State.let_go` ends it.
- **Vim keys:** `app/editor/vim.blood` knows only a text, a cursor and a key, and its table in `vim_tests.blood` comes from Vim's documentation: add a row there first.
  The large table with numbers was made by Vim 9.1 itself (`/usr/bin/vim -u NONE`, `:normal`), which is the way to settle a doubt.
  `vim_keys.blood` turns its answers into guarded ops. Keys become commands in `vim_op`, when their turn comes, never when they are heard: several can wait for one frame.
  `takes_letters` is false in normal mode, which lets the input method rest. All typed in insert mode gets one undo step at `VimDo.Typed`, but only steps with `Trail.by_hand`: what an agent, a plugin or a timer wrote meanwhile stays its own.
  `--show fresh-template|template-asks|days|emoji|words|zoom|levels|handle|colors|tidy|dim|goal|vim` draws all of this, with `--edit --at`.
- **Versions:** `lib/save/versions.blood` lists what `lib/save` kept and says what is let go (`to_drop`), by the number in a name, never by the clock; `repo.past` and `repo.text_at` only read git.
  `app/versions.blood` asks both on a thread of its own and restores through the draft; `app/versions_panel.blood` draws. Call
  `State.keep_outgoing` before another program's text replaces a draft's. `--show versions|versions-beside|deleted` draws them (set `XDG_STATE_HOME`).
- **Exported pages:** what a note says gets into a tag only through `attr`, `id_of` and `linked_to` in `lib/export/svg.blood`; `app/hostile_page_tests.blood` reads every tag of a page made of bad names.
  `lib/export` makes one web page of a note, and its `outbox.blood` alone writes it (and the picture of a map), always as a new file, in `~/Downloads`
  or the folder in `BLOODSTONE_EXPORTS`. `--show export` writes one, so set that variable first.
- **Other programs:** `app/reach/` has a file for each: `links.blood` (`lib/reach` reads links and web clips), `cli.blood`, `ask.blood` with `ask_run.blood`, `sync.blood`,
  `imports.blood` (`lib/imports` only turns texts into a plan) and `cites.blood` (`lib/cite`). `reach.blood` joins their messages (`Msg.More`, `.Reach`) and state (`State.more.reach`), and `tell.blood` draws the box they ask with (`Tell`): a yes there counts only when `State.tell_read()` says that every row was on show, in a picture that got to the display (`tell_was_shown`). What may change while the box is open belongs in `tell_key`, so that it is shown again, and the note for a source is `Told.text` itself. Without room for a whole row (`Told.cramped`) yes never counts. An answer never goes into a note without that box (`put.blood`): do not guess whether its page showed all of it.
  Whatever comes from outside is shown before it is written. Never run the real `claude` or `codex` in a test: `ask_tests.blood` has a pretended one, and nothing may be passed that skips permissions.
  Each question has a socket of its own (`bridge.own_way`: a new folder with a random name, and a word that bloodstone-mcp has to send with every request; without it nothing is asked), so the app knows what comes from it: `State.answer_asked` lets it use only `ASK_TOOLS`, and all its changes wait.
  Files from elsewhere (`lib/imports`, `lib/cite`) may be made to do harm: every reader has limits, and `mean_tests.blood` cuts, repeats and shuffles them. A limit that is passed is an error with its line, never a gap. `steps_tests.blood` counts the steps of the processor: work may only grow with the length.
  Imports write through `save.Notes.create` and `attachment`, some with each frame. `Page.finish` ends a page that is only read: footnotes, then references.
  `--show link|clip|ask|ask-first|ask-put|push|import|import-first|cite|references` draws them.
- **Find in the note:** `app/find_here.blood`. `--show here|newprop` draws the bar and the box for a new property.
- **Blood traps met here:** `v.on_input` belongs after the node it is for, and its `e.x`, `e.y` start at that node's
  corner. A text box with room for two lines draws from the top left, so use `mark_at` or `mark_to` for one line.
  What is painted after a child node does not show, so paint first and add clickable nodes last.
