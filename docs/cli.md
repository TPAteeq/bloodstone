# The command line

The program inside the app also works in the Terminal and in scripts, without a window. **Use Bloodstone in the Terminal: copy the
command** in the palette copies a line that makes `bloodstone` known there:

```sh
sudo mkdir -p /usr/local/bin && sudo ln -s '/Applications/Bloodstone.app/Contents/MacOS/bloodstone' /usr/local/bin/bloodstone
```

| Command | What it does |
|---|---|
| `bloodstone search WORDS` | Notes and lines with these words. The signs of the search box work: `tag:#boat`, `path:Work`, `"two words"`, `-not` |
| `bloodstone read NOTE` | Prints a note as it is |
| `bloodstone open NOTE` | Shows it in the app. `"NOTE#Heading"` goes to a heading |
| `bloodstone new NOTE [TEXT]` | Makes a note. One that exists is never changed |
| `bloodstone append NOTE TEXT` | Adds a line to the end |
| `bloodstone today [TEXT]` | Prints today's note, or adds a line to it, and makes it if there is none |
| `bloodstone tasks` | Open tasks of all notes. `--done` for finished ones, `--all` for both |
| `bloodstone links NOTE` | Where the note leads (`to`, `missing`) and which notes lead to it (`from`) |
| `bloodstone tags` | All tags with the number of notes |

`NOTE` is a name, as in a link, or a path in the vault.

| Option | |
|---|---|
| `--vault NAME` | A vault you opened before, by its name, or any folder with a `/` in it |
| `--json` | Prints JSON |
| `--text TEXT` | The text to write. `-` reads it from the input |
| `--limit N` | At most N notes for `search`. It never shows more than 60 notes, and four lines of each |

Without `--vault` it is the vault around the folder you are in, then the one in `BLOODSTONE_VAULT`, then the one that was open last.

The program ends with 0 when it worked, 1 when nothing was found, 2 when it did not understand, and 3 when it failed.

```sh
bloodstone today "- [ ] call the harbour"
pbpaste | bloodstone append Inbox -
bloodstone tasks --json | jq -r '.[] | select(.due != "") | .text'
```

While the app has the vault open, it writes for the command line, so nothing that you are typing is lost, and Undo works. The command
ends well only when the text is on the disk. If not, it says why and ends with 3. When the app does not have the vault open, the
program writes the note itself, in the same careful way, and keeps the old text among the versions. To open a folder that has the
name of a command, write `./search`.
