# Links from other programs

Raycast, Alfred, Shortcuts, a bookmark or another note can open a place in Bloodstone with a `bloodstone://` link. The names are the
same as in Obsidian's own links. In links inside your notes, `obsidian://open?…` works as well, and opens the note here.

| Link | What it does |
|---|---|
| `bloodstone://open?vault=Notes&file=Projects%2FBoat` | Opens a note, by its path or its name |
| `…&heading=Sails` or `file=Boat%23Sails` | Goes to a heading |
| `…&block=ab12` | Goes to the paragraph with `^ab12` |
| `bloodstone://search?vault=Notes&query=boat` | Searches in all notes |
| `bloodstone://today?vault=Notes` | Opens today's note |
| `bloodstone://new?vault=Notes&name=Idea&content=Text` | Makes a note in the folder for new notes; `file=` instead of `name=` takes a whole path |
| `bloodstone://append?vault=Notes&file=Boat&content=Text` | Adds text to the end of a note |
| `bloodstone://append?vault=Notes&daily=1&content=Text` | Adds text to today's note |
| `bloodstone://clip?vault=Notes&title=…&url=…&text=…` | Saves a web page, see below |

Write special letters as `%20` and the like, as every program for links does. **Copy link to this note** in the palette makes such a link for you.

What a link can and cannot do:

- `vault` is the name of the vault's folder. Only vaults that you opened in Bloodstone before can be opened. Without `vault` it is the open one.
- A web page can call these links too. So whatever writes is shown first, with the place and the text, and you say yes or no.
  Return does not answer: click, or press ⌘Return. In the settings, *Links that write* can be set to *Allow* for a vault.
- A long text can be scrolled in the question, and the question says how long it is. Yes counts only after its end was on show.
- A link never writes over a note. A name that is taken gets a number. Undo takes back what was written.
- `obsidian://` links from other programs still go to Obsidian.

## Save a web page

1. In the palette, choose **Copy the bookmarklet that saves web pages here**.
2. In your browser, make a new bookmark, give it a name such as *Save to notes*, and paste into the field for the address.
3. On any page, select what you want to keep, or nothing, and click the bookmark.

The new note goes into the folder `Clippings`, with the properties of Obsidian's Web Clipper: `title`, `source`, `author`, `published`,
`created`, `description` and `tags`. The selected text comes as a quote, without pictures.

A link has room for about 20,000 bytes of written text, less for letters like é or 猫. Longer text is cut, and both the question and the
note say so. A few sites forbid bookmarklets; there nothing happens.
