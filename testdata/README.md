# Sample vault

Invented notes for tests. Nothing here comes from a real vault. Keep the exact bytes: some files are wrong on purpose.

| File | Checks |
|---|---|
| `Home.md` | links of every kind, a missing link, an embed |
| `Garden plan.md` | heading links, block id, nested numbered list |
| `Watering log.md` | tables, alignment, a link with `|` in a cell |
| `Quote of the week.md` | nested quote |
| `Chores.md` | tasks with the signs of the Tasks plugin, with fields, in a quote, and one in code that is none |
| `Summer board.md` | a board as the Kanban plugin writes it: a limit, a lane for what is done, an empty one, an archive |
| `Diary/` | daily notes and a weekly one, for the calendar |
| `Properties.md` | text, a date, yes and no, lists and a nested property with a comment |
| `Every block.md` | every standard Markdown block |
| `Callouts.md` | callout types, folding, nesting |
| `Embeds.md` | embedded notes, sections, images, sizes |
| `Embeds itself.md` | must stop at one level |
| `Embed loop A.md` | two notes that embed each other, with B |
| `Footnotes.md` | footnotes named and in place, called twice, in a table, one that is missing |
| `Code.md` | Go, PHP, Blood, unknown language, diff, nested and unclosed fences |
| `Diagrams.md` | flowcharts, pie, bars and lines, a quadrant chart, and two diagrams that cannot be drawn |
| `Charts.md` | charts from the table above them, a missing value, a column that does not exist |
| `Math.md` | formulas in text, in a table and on their own, next to prices; two that are not finished |
| `Frontmatter only.md` | no body |
| `Frontmatter broken.md` | never closed |
| `Frontmatter odd.md` | comments and quoting to preserve |
| `Not frontmatter.md` | a rule that is not frontmatter |
| `Empty.md` | zero bytes |
| `Only blank lines.md` | nothing to show |
| `No final newline.md` | must stay without one |
| `Windows line endings.md` | CR LF must be kept |
| `Byte order mark.md` | BOM must be kept and not shown |
| `Scripts.md` | script blocks: every control, an endless loop, a mistake, one in a list |
| `Code changes.md` | changes in one column, side by side, in steps, with two files, in a list, and an empty one |
| `Live code.md` | code from a file: the same, changed, moved, without a copy, missing, outside the vault |
| `Runnable code.md` | blocks that can run, one without an end, one with an error, one that cannot run |
| `Steps.md` | shown step by step; a flowchart, a change and a drawing that play |
| `Side by side.md` | columns, pictures in a row, a wide table with boxes, definitions, comments, numbered formulas, a link alone on its line, tasks in an `ad-` box |
| `Garden board.canvas` | groups, every kind of card, lines with words and colours, written as Obsidian writes it |
| `Canvas from another app.canvas` | unknown fields and kinds, a node without a place, a missing note |
| `Damaged.canvas` | cut off; must be refused and left alone |
| `Emoji 🌱 in name.md` | joined emoji, also in the file name |
| `Other scripts.md` | must not crash |
| `Very long line.md` | 3,000 words in one line, then 5,000 letters without a space |
| `Deep nesting.md` | 30 list levels, 40 quote levels |
| `name with  two spaces & (symbols) #1.md` | odd file name |
| `Not valid text.md` | bytes that are not UTF-8 |
| `Projects/` | two notes named `Notes`; one folder in lower case; `Season review.md` names notes without links and has nested tags |
| `attachments/` | a real PNG and a broken one, a label that no note uses, and code for `Live code.md` |
| `Seeds/` | twelve notes with properties and pictures, and `Seeds.base`: a table with formulas and sums, cards, groups, a list, a board |
| `Bases.md` | one view of that base, a `base` block, and a block with a function that does not exist |
| `.hidden note.md, .obsidian/` | must not be listed; `.obsidian/` holds settings for folders and templates |
| `Queries.md` | `dataview`, `tasks` and `query` blocks, answers between words, one in a list, and four that cannot be shown |
| `Templates/` | what new, daily and weekly notes start from |
| `not a note.txt` | must not be listed |

`tools/make-big-note.sh FILE [BLOCKS]` writes a long note, 2,000 blocks by default.
