import { App, expect, test } from './app.ts';
import { newsFrom, vaultOf } from '../../web/page/tabs.js';

const kept = (app: App, path: string) => app.page.evaluate(p => {
  const v = JSON.parse(localStorage.getItem('bloodstone-notes') ?? '{}') as { notes?: { path: string; text: string }[] };
  return v.notes?.find(n => n.path === p)?.text ?? null;
}, path);

test('two tabs do not overwrite each other', async ({ context }) => {
  const a = new App(await context.newPage()), b = new App(await context.newPage());
  await a.open();
  await b.open();
  await a.page.bringToFront();
  await a.page.keyboard.press('Control+e');
  await a.page.keyboard.type('ONE ');
  await expect.poll(() => kept(a, 'Home.md')).toContain('ONE');
  // The other tab shows it without a reload.
  await b.shows('ONE', { inNote: true });
  await b.page.bringToFront();
  await b.quickOpen('Ideas');
  await b.page.keyboard.press('Control+e');
  await b.page.keyboard.type('TWO ');
  await expect.poll(() => kept(b, 'Ideas.md')).toContain('TWO');
  expect(await kept(b, 'Home.md')).toContain('ONE');
  // And back, with a new note.
  await a.page.bringToFront();
  await a.tool('New note').click();
  await a.page.keyboard.type('Quokka facts');
  await a.page.keyboard.press('Enter');
  await expect.poll(() => kept(a, 'Quokka facts.md')).not.toBeNull();
  await b.page.bringToFront();
  await b.quickOpen('Quokka facts');
  for (const app of [a, b]) {
    await app.page.reload();
    await expect(app.tool('Graph')).toBeEnabled({ timeout: 20_000 });
    expect(await kept(app, 'Home.md')).toContain('ONE');
    expect(await kept(app, 'Ideas.md')).toContain('TWO');
    expect(app.errors).toEqual([]);
  }
});

test('a note that two tabs write at the same time keeps both texts', async ({ context }) => {
  const a = new App(await context.newPage()), b = new App(await context.newPage());
  await a.open();
  await b.open();
  for (const app of [a, b]) await app.page.keyboard.press('Control+e');
  await b.page.keyboard.type('MINE ');
  await a.page.keyboard.type('THEIRS ');
  // Either the app asks, or the second text has a note of its own. That depends on who saves first.
  const all = async () => `${await a.text()}\n${await b.text()}\n${await a.kept()}`;
  await expect.poll(all).toMatch(/Use the other|\(other tab\)/);
  expect(await all()).toContain('MINE');
  expect(await all()).toContain('THEIRS');
});

test('what is not saved yet is never replaced without asking', async ({ page }) => {
  const app = new App(page);
  await app.open();
  const { notes } = await app.held();
  const theirs = JSON.stringify({ notes: notes.map(n => n.path === 'Home.md' ? { ...n, text: `THEIRS ${n.text}` } : n) });
  await page.keyboard.press('Control+e');
  await page.keyboard.type('MINE ');
  await page.evaluate(text => {
    localStorage.setItem('bloodstone-notes', text);
    dispatchEvent(new StorageEvent('storage', { key: 'bloodstone-notes', newValue: text }));
  }, theirs);
  await app.shows('Use the other');
  await app.shows('MINE');
  await app.shows('THEIRS');
  expect(await kept(app, 'Home.md')).toMatch(/^THEIRS/);
  await page.keyboard.press('Control+1');
  await expect.poll(() => kept(app, 'Home.md')).toMatch(/^MINE/);
  expect(app.errors).toEqual([]);
});

test('a reset in one tab reaches the other', async ({ context }) => {
  const a = new App(await context.newPage()), b = new App(await context.newPage());
  await a.open();
  await b.open();
  await a.page.keyboard.press('Control+e');
  await a.page.keyboard.type('walrus parade ');
  await b.shows('walrus parade', { inNote: true });
  a.page.once('dialog', d => d.accept());
  await a.tool('Reset').click();
  await b.hides('walrus parade');
  await b.quickOpen('Ideas');
  await b.page.keyboard.press('Control+e');
  await b.page.keyboard.type('later ');
  await expect.poll(() => kept(b, 'Ideas.md')).toContain('later');
  expect(await kept(b, 'Home.md')).not.toContain('walrus');
  expect(b.errors).toEqual([]);
});

test('what another tab kept is put together with what this one has', () => {
  const v = (notes: Record<string, string>, folders: string[] = []) => vaultOf({ notes: Object.entries(notes).map(([path, text]) => ({ path, text })), folders });
  const base = v({ 'A.md': 'a', 'B.md': 'b', 'C.md': 'c' }, ['old', 'gone']);
  expect(newsFrom(base, base, base)).toEqual({ news: null, mixed: false });
  // Ours stay, theirs come, in notes and in folders.
  expect(newsFrom(base, v({ 'A.md': 'a1', 'B.md': 'b', 'N.md': 'n' }, ['old', 'mine']), v({ 'A.md': 'a', 'B.md': 'b2', 'C.md': 'c' }, ['old', 'gone', 'new'])))
    .toEqual({ news: { notes: [{ path: 'B.md', text: 'b2' }], gone: [], folders: ['old', 'new', 'mine'] }, mixed: false });
  expect(newsFrom(base, base, v({ 'A.md': 'a', 'B.md': 'b' }, ['old', 'gone'])).news).toMatchObject({ notes: [], gone: ['C.md'] });
  // Both wrote the same note: both texts stay, under names that are free.
  expect(newsFrom(base, v({ 'A.md': 'x', 'A (other tab).md': '1' }, ['old', 'gone']), v({ 'A.md': 'y', 'B.md': 'b', 'C.md': 'c' }, ['old', 'gone'])))
    .toMatchObject({ news: { notes: [{ path: 'A (other tab 2).md', text: 'y' }], gone: [] }, mixed: true });
  // Written here and thrown away there stays; thrown away here and written there comes back.
  expect(newsFrom(base, v({ 'A.md': 'x', 'C.md': 'c' }), v({ 'B.md': 'b9', 'C.md': 'c' })).news).toMatchObject({ notes: [{ path: 'B.md', text: 'b9' }], gone: [] });
});
