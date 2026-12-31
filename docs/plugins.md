# Plugins

A plugin is a small JavaScript program that adds commands, a panel, or something that happens when a note is opened or saved.
It runs in a closed box inside Bloodstone: it has no files, no network, no other programs, and it can do only what you allowed it.

**Plugins for Obsidian do not run in Bloodstone.** They are written for the inside of Obsidian and for a web browser, and they
expect the whole computer: any of them can read every file you have and send it away, and Obsidian's own help says that it cannot
limit that. Bloodstone would have to give them the same power. A plugin has to be written for Bloodstone instead; most small ones are 10 to 50 lines.

## Use one

1. In the palette (`Cmd+P`): **Add a plugin from a folder**, and choose the folder with `manifest.json` and `main.js`. Five to try are in `examples/plugins/`.
2. Bloodstone copies these two files to `~/.config/bloodstone/plugins/ID/` and shows what the plugin may do. Nothing of it has run yet.
3. Press **Allow this and turn it on**. Enter alone never does that.

**Plugins** in the palette lists them all: on or off, what each may do, its last error, read again, show the folder, take out.
A plugin that is taken out goes to `~/.config/bloodstone/removed-plugins/`.

What you allow belongs to exactly this code and this manifest. When one letter of either changes, the plugin stops and asks again, and what is new is marked.
Plugins are never read from a vault, never downloaded and never updated by Bloodstone.

## Write one

A folder with two files. `manifest.json`:

```json
{
  "id": "word-count",
  "name": "Word count",
  "version": "1.0.0",
  "api": 1,
  "about": "Says how many words are in the open note.",
  "author": "You",
  "permissions": ["read-note", "commands"]
}
```

`main.js`:

```js
plugin.command('Count the words', () => {
  const note = app.note();
  app.say(note === null ? 'No note is open.' : note.text.split(/\s+/).filter(Boolean).length + ' words');
});
```

The palette then has **Plugin Word count: Count the words**. It can get a key of its own under **Your own keys**, and be a step of a macro.

| In the manifest | |
|---|---|
| `id` | 2 to 40 small letters, digits and single dashes. The name of the folder. |
| `name` | At most 40 letters, of one alphabet, and not a name of the app. |
| `version` | Yours, such as `1.0.0`. |
| `api` | The version of what is described here: `1`. |
| `permissions` | A list, which may be empty. |
| `about`, `author` | Shown to people. Nobody checks the author. |

### Permissions

| Name | Allows |
|---|---|
| `read-note` | `app.note()`, and the chosen words in `app.cursor()` |
| `read-notes` | `app.notes()`, `app.read()`, `app.search()`, `app.open()` |
| `change-note` | `app.edit()`, `app.insert()`, `app.setProperty()` |
| `change-notes` | `app.suggest()` |
| `commands` | `plugin.command()` |
| `panel` | `plugin.panel()` |
| `events` | `plugin.on()` |

None includes another one. Ask only for what you use: people read this list. What a plugin without the permission calls fails, and nothing of that run is done.

### What a plugin offers

Call these at the top of `main.js`, always with the same names.

- `plugin.command(name, work)`: a command in the palette. At most 30.
- `plugin.panel(title, draw)`: one panel. `draw` runs when it opens and again after every change in it.
- `plugin.on('open', work)` and `plugin.on('save', work)`: after a note was on show for a moment, and after it was saved. What a plugin wrote itself does not start `save` again.

### What it can ask and do

Every answer is plain data. Changing it changes nothing in the app.

| Call | |
|---|---|
| `app.note()` | The open note, or `null`. With what is not saved yet. |
| `app.cursor()` | `{from, to, text}`: the chosen part of the open note, or `null`. |
| `app.notes()` | All notes: `[{path, title}]`. |
| `app.read(path)` | A note like `app.note()`, or `null`. |
| `app.search(words)` | At most 200 notes with all the words: `[{path, title, line, text}]`. Accents and capitals do not count. |
| `app.edit(from, to, text)` | Replaces a part of the open note. |
| `app.insert(text)` | Replaces the chosen words, or writes at the cursor. |
| `app.setProperty(name, value)` | Text, a number, `true` or `false` in the open note. |
| `app.suggest(path, text)` | Suggests the whole new text of a note. It waits in **Changes by agents** (`Cmd+Shift+A`) until the user accepts it. |
| `app.open(path)` | Opens a note. Not in an event. |
| `app.say(...words)` | One line at the bottom of the window. |
| `app.today`, `app.version` | `'2027-01-31'`, and `1`. |

A note is `{path, title, text, properties, tags, links, tasks}`. `properties` is an object, `tags` and `links` are lists of names, and `tasks` is `[{line, done, text, due}]` with `due` such as `'2027-01-31'` or `null`.

Good to know:

- **Places** (`from`, `to`) are those of JavaScript strings, so `note.text.indexOf('x')` can be used as it is. All places are those of the note as `app.note()` gave it, also after an earlier `app.edit`. Two edits may not touch the same words.
- **All or nothing.** What a run wants is done at its end, as one step that one Undo takes back. When it fails, nothing is done. When you typed meanwhile, nothing is done either, and the user is told to run it again.
- **Keep the ends of lines.** Notes from Windows have `\r\n`.
- **Nothing is remembered** from one run to the next. Keep what must stay in a property of the note.
- There is no `setTimeout`, `fetch`, `require`, `import` or `document`, and nothing waits: `async` work never comes back.

### Panels

`draw` puts parts below each other, the same as in `psycho` blocks:

```js
plugin.panel('Tasks', () => {
  const all = toggle('Also done ones', false);
  const note = app.note();
  if (note === null) return text('Open a note first.');
  const tasks = note.tasks.filter((t) => all || !t.done);
  text(tasks.length + ' tasks');
  if (tasks.length > 0) table([['Task', 'Due'], ...tasks.map((t) => [t.text, t.due ?? ''])]);
  if (button('Write the number down')) app.setProperty('tasks', tasks.length);
});
```

- `slider(name, {min, max, step, value, unit})`, `number(name, {…})`, `choice(name, options, first)`, `toggle(name, first)` give what is set now.
- `button(name)` gives a number other than 0 only in the run right after it was pressed. Only in that run may a panel change, open or say something.
- `text(...)`, `table(rows)` with the names of the columns first, `chart({type, title, x, y})` with `bar`, `line`, `area`, `points` or `pie`, `shapes({width, height, shapes})`.

A panel shows what is in the note when it is drawn, and needs the permission `change-note` as well for the last line here.

### Limits

A command may take 5 seconds, a panel 2, an event 1. `main.js` may have 256 KB, a run 24 MB of memory, an answer 4 MB, 1,000 changes and 100 suggestions.
A plugin that fails or takes too long is stopped and named, and after three failures in a row it is off until you turn it on again. Clocks are looked at between steps, so a single
huge step, such as a number with millions of digits, can take up to about ten seconds longer. The window does not wait for it.

## What a bad plugin could try

Each line has a test, in `lib/plugin/*_tests.blood`, `app/plug_tests.blood` or `app/plug_safe_tests.blood`.

| Trick | What stops it |
|---|---|
| Read files, use the network, start programs, load modules | None of these exist in the box |
| Call the inner functions, replace `JSON.stringify` or `push`, change `Object.prototype`, make up the whole answer | The prelude is only a comfort. The host checks each question, and each wish in the answer again, against what you allowed |
| Change the code after you allowed it, also between the check and the run | The code that runs is the text whose SHA-256 was compared |
| Run on after it was turned off, here or in another window | The list on disk is read again right before each run and after it; what a run gave after that is not done |
| Stand behind a link, or have a name that looks like that of another folder | The folders of the app are never followed through a link, and an entry is known by its true name only |
| Ask for more in a new version | It asks again and marks what is new |
| Hide in the question: signs nobody sees, text that runs backwards, very long names | Such names are refused; other words are cleaned and cut |
| Look like the app or another plugin (`B1oodstone`, Cyrillic `е`) | Names of two alphabets and names of the app are refused. Every command and message starts with **Plugin** and the name |
| `../` in an id, links in its folder, very large files or numbers | An id has only letters, digits and dashes; links are not followed; sizes are limited |
| Say the same key twice in the manifest, so that people and program read different things | Refused |
| Endless loops, slow patterns, endless text, too much memory | Stopped, named, and off after three times |
| Change a note while you write, or another note without telling | The version it saw must still be there; other notes only get suggestions |
| Suggest a file outside the vault, or a link that leads out | Only notes in the vault's list, and never through a link |
| Write for ever by reacting to its own changes | What it wrote starts no event |
| Open notes or press its own buttons without you | Refused in events, and in panels without a press |
| Come along with a vault from a stranger | Plugins are never read from a vault, and the app's folder may not lie in one |

What nobody can stop: a plugin that may read your notes can show you wrong numbers, and one that may change the open note can write nonsense there. Undo takes it back, and **Versions of this note** has the older text.
