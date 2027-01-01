// The list stands between two remarks, which are not shown. Without them it is put in at the cursor.
const START = '<!-- contents -->';
const END = '<!-- /contents -->';

plugin.command('Put in or renew the list of headings', () => {
  const note = app.note();
  if (note === null) return app.say('Open a note first.');
  const eol = note.text.includes('\r\n') ? '\r\n' : '\n';
  const lines = note.text.split('\n');
  const found = [];
  // Where the two remarks stand. Those in an example, which is code, or in a quote are not ours.
  const marks = [];
  let fence = '';
  let empty = true;
  let code = false;
  // The lines at the top are properties.
  const top3 = lines[0].trimEnd() === '---' ? lines.findIndex((l, n) => n > 0 && l.trimEnd() === '---') : -1;
  let place = 0;
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trimEnd();
    const start = place;
    place += lines[i].length + 1;
    if (i <= top3) continue;
    // Four spaces after an empty line make code as well.
    const far = /^( {4}|\t)/.test(line);
    if (fence === '' && line !== '') code = far && (empty || code);
    empty = line === '';
    const mark = line.match(/^\s*(?:(?:[-*+]|\d+[.)])\s+)*(```+|~~~+)(.*)$/);
    if (fence !== '') {
      if (mark && mark[2] === '' && mark[1].startsWith(fence)) fence = '';
      continue;
    }
    if (mark && !(mark[1][0] === '`' && mark[2].includes('`'))) {
      fence = mark[1];
      continue;
    }
    if (code || /^\s*>/.test(line)) continue;
    const heading = line.match(/^(#{1,6})\s+(.+?)\s*#*$/);
    if (heading) found.push({ level: heading[1].length, name: heading[2] });
    const plain = line.replace(/(`+)[^`]+\1/g, (c) => ' '.repeat(c.length));
    for (const what of [START, END]) {
      for (let at = plain.indexOf(what); at >= 0; at = plain.indexOf(what, at + 1)) marks.push({ what, at: start + at });
    }
  }
  if (found.length === 0) return app.say('This note has no headings.');
  const top = Math.min(...found.map((h) => h.level));
  // These signs would end a link, so they become spaces, as they do in Obsidian.
  const link = (name) => '[[#' + name.replace(/[[\]|#^]/g, ' ').replace(/\s+/g, ' ').trim() + ']]';
  const list = [START, ...found.map((h) => '  '.repeat(h.level - top) + '- ' + link(h.name)), END].join(eol);
  marks.sort((a, b) => a.at - b.at);
  // The first end, and the start right before it. Another start further up has lost its end, and what follows that stays.
  const last = marks.findIndex((m, n) => n > 0 && m.what === END && marks[n - 1].what === START);
  const from = last > 0 ? marks[last - 1].at : marks.some((m) => m.what === START) ? 0 : -1;
  const to = last > 0 ? marks[last].at : -1;
  if (from >= 0 && to >= 0) {
    if (note.text.slice(from, to + END.length) === list) app.say('The list is up to date.');
    else app.edit(from, to + END.length, list);
  } else if (from >= 0) app.say('The end of the list is missing: ' + END);
  else {
    // What is chosen stays, and so does the line with the cursor: the list goes below it.
    const last = app.cursor().to;
    if (last === 0 || note.text[last - 1] === '\n') return app.edit(last, last, list + eol);
    const end = last + note.text.slice(last).split('\n')[0].replace(/\r$/, '').length;
    app.edit(end, end, eol + eol + list);
  }
});
