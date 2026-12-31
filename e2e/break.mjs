// node break.mjs: writes broken/, a copy of the tests in which each has one wrong expectation (the last: an app without text).
// Then `playwright test -c broken.config.ts` must fail every test.
import { cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
mkdirSync('broken', { recursive: true });
cpSync('tests/app.ts', 'broken/app.ts');
let s = readFileSync('tests/app.spec.ts', 'utf8');
for (const [from, to] of [
  ['toEqual([])', "toEqual(['x'])"],
  ['toHaveTitle(/^Release checklist –/)', 'toHaveTitle(/^Ideas –/)'],
  ['toHaveTitle(/^Job queue/)', 'toHaveTitle(/^Leases/)'],
  ["shows('No note has this name.')", "shows('No note has that name.')"],
  ['${total} matches', '${total + 1} matches'],
  ['shows(`${count} notes', 'shows(`${count + 1} notes'],
  ["toContain('zebra crossing')", "toContain('zebra crossings')"],
  ["shows('They live on Rottnest.'", "shows('They live on Mars.'"],
  ["shows('héron ✓'", "shows('heron ✓'"],
  ['d => d.accept()', 'd => d.dismiss()'],
  ["reading).toContainText('Loose thoughts go to Ideas.')", "reading).toContainText('Loose thoughts go to Mars.')"],
  ["{ name: /^Built on Bloodsidian/ })).toBeFocused", "{ name: /^Built on Bloodsidian/ })).not.toBeFocused"],
  ["typed ? 'd1fzebra' : 'zebra'", "typed ? 'd1zebra' : 'fzebra'"],
  ["d.text === 'Home' && d.y < 45", "d.text === 'Home' && d.y < 0"],
  ['taken()).toBe(true)', 'taken()).toBe(false)'],
  ['  await expect(app.canvas).toHaveScreenshot', `  await page.evaluate(() => { CanvasRenderingContext2D.prototype.fillText = () => {}; });
  await page.setViewportSize({ width: 1281, height: 800 });
  await page.waitForTimeout(200); // or the app sees no change of size and paints nothing
  await page.setViewportSize({ width: 1280, height: 800 });
  await expect(app.canvas).toHaveScreenshot`],
]) {
  if (!s.includes(from)) throw Error(`not in the tests: ${from}`);
  s = s.replace(from, () => to);
}
writeFileSync('broken/app.spec.ts', s);
