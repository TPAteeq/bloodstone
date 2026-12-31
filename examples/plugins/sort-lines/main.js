// Works on whole lines, from the first chosen one to the last. Everything else in the note stays.
const chosenLines = () => {
  const note = app.note();
  const at = app.cursor();
  if (note === null || at.from === at.to) { app.say('Choose some lines first.'); return null; }
  const from = note.text.lastIndexOf('\n', at.from - 1) + 1;
  // A selection that ends at the start of a line does not mean that line.
  const last = note.text[at.to - 1] === '\n' ? at.to - 1 : at.to;
  let to = note.text.indexOf('\n', last);
  if (to < 0) to = note.text.length;
  if (note.text[to - 1] === '\r') to -= 1;
  const old = note.text.slice(from, to);
  return { from, to, old, end: old.includes('\r\n') ? '\r\n' : '\n' };
};

const change = (work) => {
  const chosen = chosenLines();
  if (chosen === null) return;
  const next = work(chosen.old.split(chosen.end)).join(chosen.end);
  if (next === chosen.old) app.say('Nothing to change.');
  else app.edit(chosen.from, chosen.to, next);
};

// Numbers in names count as numbers: 2 comes before 10.
const key = (line) => line.toLowerCase().replace(/\d+/g, (n) => n.padStart(12, '0'));
const compare = (a, b) => (key(a) < key(b) ? -1 : key(a) > key(b) ? 1 : 0);

plugin.command('A to Z', () => change((lines) => lines.sort(compare)));
plugin.command('Z to A', () => change((lines) => lines.sort((a, b) => compare(b, a))));
plugin.command('Take out repeated lines', () => change((lines) => lines.filter((line, i) => line.trim() === '' || lines.indexOf(line) === i)));
