import { App, expect, test } from './app.ts';
import { newsFrom, Shared, SPREAD_MS, vaultOf } from '../../web/page/tabs.js';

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

/** What a browser does with `localStorage` when each tab has a process of its own: a tab sees its own writes at once, and those of others later. */
class Slow {
  readonly real = new Map<string, string>();
  readonly views = new Map<string, Map<string, string>>();
  /** Writes on their way to the browser, and news on their way to the tabs. */
  readonly out: [string, string, string | null][] = [];
  readonly back = new Map<string, [string, string, string | null][]>();
  open(tab: string) {
    this.views.set(tab, new Map(this.real));
    this.back.set(tab, []);
    const put = (key: string, text: string | null) => { set(this.views.get(tab)!, key, text); this.out.push([tab, key, text]); };
    return { get: (k: string) => this.views.get(tab)!.get(k) ?? null, set: (k: string, t: string) => put(k, t), drop: (k: string) => put(k, null), keys: () => [...this.views.get(tab)!.keys()] };
  }
  arrive() {
    const next = this.out.shift();
    if (!next) return;
    const [from, key, text] = next;
    set(this.real, key, text);
    for (const list of this.back.values()) list.push(next);
  }
  hear(tab: string) {
    const next = this.back.get(tab)?.shift();
    if (!next || next[0] === tab) return;
    // Until its own write came back, this tab keeps what it wrote.
    const own = ([t, k]: [string, string, string | null]) => t === tab && k === next[1];
    if (!this.out.some(own) && !this.back.get(tab)!.some(own)) set(this.views.get(tab)!, next[1], next[2]);
  }
}
const set = (m: Map<string, string>, key: string, text: string | null) => { if (text === null) m.delete(key); else m.set(key, text); };

test('no word is lost when tabs write at the same time, see it late, and are closed', () => {
  for (let round = 0; round < 300; round++) {
    let dice = round * 7919 + 1, now = 0, words = 0, tabs = 0;
    const roll = (n: number) => { dice = (dice * 1103515245 + 12345) % 2147483648; return Math.floor(dice / 65536) % n; };
    const slow = new Slow(), examples = ['A.md', 'B.md', 'C.md'].map(path => ({ path, text: path }));
    type Notes = { path: string; text: string }[];
    const start = () => {
      const name = `t${tabs++}`, notes = new Map<string, string>();
      const shared = new Shared(slow.open(name), 'k', name, examples, {
        vault: () => ({ notes: [...notes].map(([path, text]) => ({ path, text })), folders: [] }),
        take: (news: { notes: Notes; gone: string[] }) => { news.gone.forEach(p => notes.delete(p)); news.notes.forEach(n => notes.set(n.path, n.text)); },
      }, () => now);
      for (const n of (shared.open()?.notes ?? examples) as Notes) notes.set(n.path, n.text);
      return { name, shared, notes, owes: false };
    };
    let open = [start(), start()];
    const all = () => { while (slow.out.length) slow.arrive(); for (const p of open) while (slow.back.get(p.name)!.length) slow.hear(p.name); };
    for (let i = 0; i < 60; i++) {
      // Whatever is on its way arrives before SPREAD_MS is over.
      now += roll(20);
      const t = open[roll(open.length)];
      const what = roll(12);
      if (what < 4) {
        const path = [...t.notes.keys()][roll(t.notes.size)];
        t.notes.set(path, `${t.notes.get(path)} w${words++}.`);
        // The page writes the step down first and waits for its turn.
        t.shared.note(true);
        t.owes = true;
      } else if (what < 6) { if (t.owes) { t.shared.agree(true); t.owes = false; } }
      else if (what < 8) slow.arrive();
      else if (what < 10) { slow.hear(t.name); if (t.shared.look()) t.owes = true; }
      else if (what === 10) { all(); now += SPREAD_MS + 1; t.shared.tidy(); }
      else {
        open = open.filter(o => o !== t);
        slow.views.delete(t.name); slow.back.delete(t.name);
        if (!open.length || (open.length < 3 && roll(2))) open.push(start());
      }
    }
    for (let n = 0; n < 12; n++) {
      all();
      now += SPREAD_MS + 1;
      for (const o of open) { o.shared.tidy(); all(); }
    }
    const text = (JSON.parse(slow.real.get('k') ?? '{"notes":[]}').notes as Notes).map(n => n.text).join(' ');
    for (let w = 0; w < words; w++) expect(text, `round ${round}`).toContain(`w${w}.`);
    // All tabs agree in the end, and nothing is left lying about.
    for (const o of open) expect(Object.fromEntries(o.notes)).toEqual(Object.fromEntries(open[0].notes));
    expect([...slow.real.keys()].filter(k => k !== 'k')).toEqual([]);
  }
});

test('two pages that save at the same moment lose nothing', async ({ context }) => {
  test.setTimeout(120_000);
  const a = new App(await context.newPage()), b = new App(await context.newPage());
  const lag = () => {
    // Another process sees the common text a little late.
    const get = Storage.prototype.getItem;
    let old: string | null = null, at = -1e9;
    Storage.prototype.getItem = function (key) {
      if (key !== 'bloodstone-notes') return get.call(this, key);
      if (performance.now() - at > 400) { old = get.call(this, key); at = performance.now(); }
      return old;
    };
  };
  for (const app of [a, b]) { await app.page.addInitScript(lag); await app.open(); }
  await b.quickOpen('Ideas');
  for (const app of [a, b]) await app.page.keyboard.press('Control+e');
  const rounds = 20;
  for (let i = 0; i < rounds; i++) {
    await Promise.all([a.page.keyboard.type(`one${i}. `), b.page.keyboard.type(`two${i}. `)]);
    // The app saves a moment after the last key, in both at nearly the same time.
    await a.page.waitForTimeout(1200);
  }
  await b.page.keyboard.type('atlast. ');
  // Closed before the usual pause is over.
  await b.page.close({ runBeforeUnload: true });
  await a.page.waitForTimeout(3000);
  await a.page.reload();
  await expect(a.tool('Graph')).toBeEnabled({ timeout: 20_000 });
  const all = await a.kept();
  for (let i = 0; i < rounds; i++) { expect(all).toContain(`one${i}.`); expect(all).toContain(`two${i}.`); }
  await expect.poll(async () => (await kept(a, 'Ideas.md')) ?? '').toContain('atlast.');
  expect(all).not.toContain('(other tab)');
  expect(a.errors).toEqual([]);
});
