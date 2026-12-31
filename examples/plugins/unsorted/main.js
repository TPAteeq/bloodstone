// Other notes are never changed at once: each suggestion waits in "Changes by agents" until you accept it.
const without = () => app.notes().map((n) => app.read(n.path)).filter((n) => n !== null && n.tags.length === 0 && n.text.trim() !== '');

plugin.panel('Notes without tags', () => {
  const all = without();
  if (all.length === 0) return text('Every note has a tag.');
  text(all.length + (all.length === 1 ? ' note has no tag.' : ' notes have no tag.'));
  table([['Note', 'Links'], ...all.slice(0, 100).map((n) => [n.path, n.links.length])]);
});

plugin.command('Suggest the tag #unsorted', () => {
  const all = without().slice(0, 50);
  for (const n of all) {
    const eol = n.text.includes('\r\n') ? '\r\n' : '\n';
    app.suggest(n.path, n.text + (n.text.endsWith('\n') ? '' : eol) + eol + '#unsorted' + eol);
  }
  app.say(all.length === 0 ? 'Every note has a tag.' : 'Suggested for ' + all.length + ' notes.');
});
