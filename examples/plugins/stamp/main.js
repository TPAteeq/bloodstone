// Only notes that have the property already are changed, so nobody finds it in notes where it is not wanted.
plugin.on('save', () => {
  const note = app.note();
  if (note === null || !('updated' in note.properties)) return;
  if (note.properties.updated !== app.today) app.setProperty('updated', app.today);
});
