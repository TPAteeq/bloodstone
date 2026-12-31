// A panel with the words of the open note. It changes nothing.
const wordsOf = (text) => (text.match(/[\p{L}\p{N}]+(?:['’-][\p{L}\p{N}]+)*/gu) || []).length;

plugin.panel('Word goal', () => {
  const goal = slider('Goal', { min: 100, max: 5000, step: 100, value: 1000, unit: ' words' });
  const note = app.note();
  if (note === null) return text('Open a note first.');

  // The part above the first heading counts as well.
  const parts = [{ name: 'Start', words: 0 }];
  let code = false;
  for (const line of note.text.replace(/^---\r?\n[\s\S]*?\n---\r?\n/, '').split(/\r?\n/)) {
    if (/^\s*(```|~~~)/.test(line)) code = !code;
    const heading = code ? null : line.match(/^#{1,6}\s+(.+)$/);
    if (heading) parts.push({ name: heading[1], words: 0 });
    parts[parts.length - 1].words += wordsOf(line);
  }
  const all = parts.reduce((sum, part) => sum + part.words, 0);
  text(all >= goal ? all + ' words: the goal is reached.' : all + ' words, ' + (goal - all) + ' to go.');
  const shown = parts.filter((part) => part.words > 0).slice(0, 30);
  if (shown.length > 1) chart({ type: 'bar', title: 'Words by heading', sideways: true, x: shown.map((p) => p.name), y: shown.map((p) => p.words) });
});
