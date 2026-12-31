import { App, expect, test } from './app.ts';

test('loads without console errors', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await expect(page.getByRole('application')).toBeVisible();
  for (const name of ['New note', 'Search', 'Graph', 'Reset']) await expect(app.tool(name)).toBeEnabled();
  await expect(page.getByText('Your edits stay in this browser.')).toBeVisible();
  await expect(page.getByRole('link', { name: 'Built on Bloodsidian by sakib3201' })).toHaveAttribute('href', 'https://github.com/sakib3201/bloodsidian');
  expect(app.errors).toEqual([]);
});

test('opens a note from the file tree', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await app.clickText('Release checklist');
  await expect(page).toHaveTitle(/^Release checklist –/);
  await app.shows(/^Release checklist$/m, { inNote: true });
  await expect.poll(() => app.text(true)).not.toContain('Loose thoughts go to');
  expect(app.errors).toEqual([]);
});

test('follows a wikilink', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await app.quickOpen('Retry policy');
  await app.clickText('Job queue', { inNote: true });
  await expect(page).toHaveTitle(/^Job queue/);
  await app.shows(/^Job queue$/m, { inNote: true });
  await page.keyboard.press('Alt+ArrowLeft');
  await expect(page).toHaveTitle(/^Retry policy/);
  expect(app.errors).toEqual([]);
});

test('quick open filters and opens by keyboard', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await page.keyboard.press('Control+o');
  await app.shows('Open a note');
  await page.keyboard.type('zzzz');
  await app.shows('No note has this name.');
  await page.keyboard.press('Escape');
  await app.hides('No note has this name.');
  await app.quickOpen('Why Postgres');
  await app.shows(/^Why Postgres$/m, { inNote: true });
  expect(app.errors).toEqual([]);
});

test('full-text search finds and opens a match', async ({ page }) => {
  const app = new App(page);
  await app.open();
  const { notes } = await app.held();
  const counts = notes.map(n => n.text.toLowerCase().split('at least once').length - 1).filter(n => n > 0);
  const total = counts.reduce((a, b) => a + b, 0);
  await app.tool('Search').click();
  await page.keyboard.type('zzzz');
  await app.shows('Nothing was found.');
  for (const _ of 'zzzz') await page.keyboard.press('Backspace');
  // In quotes the words must stand together, so the notes themselves say how many matches there are.
  await page.keyboard.type('"at least once"');
  await app.shows(`${total} matches in ${counts.length} notes.`);
  await page.keyboard.press('Enter');
  await app.hides(' matches in ');
  await expect(page).not.toHaveTitle(/^Home –/);
  await app.shows(/at least once/i, { inNote: true });
  expect(app.errors).toEqual([]);
});

test('graph shows every note and zooms', async ({ page }) => {
  const app = new App(page);
  await app.open();
  // Canvases and bases are not in the graph.
  const count = (await app.held()).notes.filter(n => n.path.endsWith('.md')).length;
  await app.tool('Graph').click();
  await app.shows(`${count} notes, `);
  await app.shows('Workers');
  // Two notes that Home, which is still drawn under the graph, does not name.
  const gap = async () => {
    const all = await app.drawn();
    const [a, b] = ['Workers', 'Leases'].map(t => all.find(d => d.text === t));
    return a && b ? Math.hypot(a.x + a.w / 2 - b.x - b.w / 2, a.y - b.y) : 0;
  };
  // The layout moves for a moment after it appears.
  let last = -1;
  await expect.poll(async () => { const now = await gap(); const still = now > 0 && Math.abs(now - last) < 0.5; last = now; return still; }).toBe(true);
  await page.keyboard.press('+');
  await expect.poll(gap).toBeGreaterThan(last * 1.15);
  await page.keyboard.press('Escape');
  await app.hides(`${count} notes, `);
  expect(app.errors).toEqual([]);
});

test('typing edits the note, is kept over a reload', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await app.quickOpen('Store');
  await page.keyboard.press('Control+e');
  await page.keyboard.type('zebra crossing ');
  await app.shows('zebra crossing', { inNote: true });
  await expect.poll(() => app.kept()).toContain('zebra crossing');
  await page.reload();
  await expect(page).toHaveTitle(/^Store/, { timeout: 20_000 });
  await app.shows('zebra crossing', { inNote: true });
  expect(app.errors).toEqual([]);
});

test('New note makes a note that is kept and can be found', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await app.tool('New note').click();
  await app.shows('Name');
  await page.keyboard.type('Quokka facts');
  await page.keyboard.press('Enter');
  await expect(page).toHaveTitle(/^Quokka facts –/);
  await page.keyboard.type('They live on Rottnest.');
  await app.shows('They live on Rottnest.', { inNote: true });
  await expect.poll(() => app.kept()).toContain('They live on Rottnest.');
  await page.reload();
  await expect(page).toHaveTitle(/^Quokka facts –/, { timeout: 20_000 });
  await app.quickOpen('Home');
  await app.quickOpen('Quokka facts');
  await app.shows('They live on Rottnest.', { inNote: true });
  expect(app.errors).toEqual([]);
});

test('Reset asks first, then brings the example notes back', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await page.keyboard.press('Control+e');
  await page.keyboard.type('walrus parade ');
  await expect.poll(() => app.kept()).toContain('walrus parade');
  page.once('dialog', d => d.dismiss());
  await app.tool('Reset').click();
  await app.shows('walrus parade', { inNote: true });
  page.once('dialog', d => d.accept());
  await app.tool('Reset').click();
  await app.hides('walrus parade');
  await expect(page).toHaveTitle(/^Home –/);
  await app.shows('Loose thoughts go to', { inNote: true });
  await page.reload();
  await expect(app.tool('Graph')).toBeEnabled({ timeout: 20_000 });
  await app.shows('Loose thoughts go to', { inNote: true });
  await app.hides('walrus parade');
  expect(await app.kept()).not.toContain('walrus parade');
  expect(app.errors).toEqual([]);
});

test('copies and pastes through the clipboard', async ({ page, context }) => {
  await context.grantPermissions(['clipboard-read', 'clipboard-write']);
  const app = new App(page);
  await app.open();
  await app.quickOpen('Ideas');
  await page.keyboard.press('Control+e');
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.press('ControlOrMeta+c');
  await expect.poll(() => page.evaluate(() => navigator.clipboard.readText())).toMatch(/^# Ideas\n/);
  await page.evaluate(() => navigator.clipboard.writeText('héron ✓'));
  await page.keyboard.press('ControlOrMeta+v');
  await app.shows('héron ✓', { inNote: true });
  expect(app.errors).toEqual([]);
});

test('screen readers get the text on screen and working controls', async ({ page }) => {
  const app = new App(page);
  await app.open();
  const reading = page.getByRole('region', { name: 'Text on screen' });
  await expect(reading).toContainText('Loose thoughts go to Ideas.');
  await page.getByRole('group', { name: 'In the app' }).getByRole('button', { name: 'Release checklist', exact: true }).dispatchEvent('click');
  await expect(page).toHaveTitle(/^Release checklist –/);
  await expect(reading).not.toContainText('Loose thoughts go to Ideas.');
  expect(app.errors).toEqual([]);
});

test('Tab leaves the app when nothing is edited', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await app.canvas.focus();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('link', { name: /^Built on Bloodsidian/ })).toBeFocused();
  expect(app.errors).toEqual([]);
});

// Alt with a letter is the browser's, and Option writes signs on a Mac, so the page is told which system it runs on.
for (const [system, typed] of [['Win32', false], ['MacIntel', true]] as const) {
  test(`Alt with a letter ${typed ? 'writes' : 'writes nothing'} on ${system}`, async ({ page }) => {
    await page.addInitScript(p => {
      Object.defineProperty(navigator, 'platform', { get: () => p });
      Object.defineProperty(navigator, 'userAgentData', { get: () => undefined });
    }, system);
    const app = new App(page);
    await app.open();
    await page.keyboard.press('Control+e');
    for (const key of ['d', '1', 'f']) await page.keyboard.press(`Alt+${key}`);
    await page.keyboard.type('zebra ');
    await expect.poll(() => app.kept()).toContain(typed ? 'd1fzebra' : 'zebra');
    if (!typed) expect(await app.kept()).not.toMatch(/[d1f]zebra/);
    // AltGr writes a sign everywhere.
    await page.evaluate(() => document.querySelector('canvas')!.dispatchEvent(new KeyboardEvent('keydown', { key: '€', altKey: true, ctrlKey: true, modifierAltGraph: true, bubbles: true, cancelable: true })));
    await expect.poll(() => app.kept()).toContain('zebra €');
    expect(app.errors).toEqual([]);
  });
}

test('Ctrl with a click opens a link in a new tab', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await page.keyboard.down('ControlOrMeta');
  await app.clickText('Job queue', { inNote: true });
  await page.keyboard.up('ControlOrMeta');
  await expect(page).toHaveTitle(/^Job queue –/);
  // Home still has its tab, above the note.
  expect((await app.drawn()).some(d => d.text === 'Home' && d.y < 45 && d.x > 290)).toBe(true);
  expect(app.errors).toEqual([]);
});

test('Ctrl with the wheel zooms a canvas, and the page elsewhere', async ({ page }) => {
  const app = new App(page);
  await app.open();
  const taken = () => page.evaluate(() => {
    const c = document.querySelector('canvas')!, box = c.getBoundingClientRect();
    return !c.dispatchEvent(new WheelEvent('wheel', { deltaY: -120, ctrlKey: true, clientX: box.x + 700, clientY: box.y + 300, bubbles: true, cancelable: true }));
  });
  expect(await taken()).toBe(false);
  await app.quickOpen('How a job runs');
  const percent = async () => Number((await app.drawn()).map(d => /^(\d+)%$/.exec(d.text)?.[1]).find(Boolean) ?? 0);
  await expect.poll(percent).toBeGreaterThan(0);
  const before = await percent();
  expect(await taken()).toBe(true);
  await expect.poll(percent).toBeGreaterThan(before);
  expect(app.errors).toEqual([]);
});

// The other tests read drawing calls. This one proves that they end up as pixels.
test('first screen looks as before @visual', async ({ page }) => {
  const app = new App(page);
  await app.open();
  await expect(app.canvas).toHaveScreenshot('first-screen.png');
});
