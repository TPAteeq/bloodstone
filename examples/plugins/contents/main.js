// The list stands between two remarks, which are not shown. Without them it is put in at the cursor.
const START = '<!-- contents -->';
const END = '<!-- /contents -->';

plugin.command('Put in or renew the list of headings', () => {
  const note = app.note();
  if (note === null) return app.say('Open a note first.');
  const eol = note.text.includes('\r\n') ? '\r\n' : '\n';
  const lines = note.text.split(/\r?\n/);
  const found = [];
  let fence = '';
  // The lines at the top are properties, not headings.
  let i = lines[0] === '---' ? lines.indexOf('---', 1) + 1 : 0;
  for (; i < lines.length; i++) {
    const mark = lines[i].match(/^\s*(```+|~~~+)/);
    if (mark && fence === '') fence = mark[1];
    else if (mark && mark[1].startsWith(fence)) fence = '';
    const heading = fence === '' && !mark ? lines[i].match(/^(#{1,6})\s+(.+?)\s*#*$/) : null;
    if (heading) found.push({ level: heading[1].length, name: heading[2] });
  }
  if (found.length === 0) return app.say('This note has no headings.');
  const top = Math.min(...found.map((h) => h.level));
  // These signs would end a link, so they become spaces, as they do in Obsidian.
  const link = (name) => '[[#' + name.replace(/[[\]|#^]/g, ' ').replace(/\s+/g, ' ').trim() + ']]';
  const list = [START, ...found.map((h) => '  '.repeat(h.level - top) + '- ' + link(h.name)), END].join(eol);
  const from = note.text.indexOf(START);
  const to = note.text.indexOf(END, from);
  if (from >= 0 && to >= 0) {
    if (note.text.slice(from, to + END.length) === list) app.say('The list is up to date.');
    else app.edit(from, to + END.length, list);
  } else if (from >= 0) app.say('The end of the list is missing: ' + END);
  else app.insert(list + eol);
});
