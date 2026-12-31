#!/usr/bin/env bash
# Builds the app for web pages, on macOS and Linux: stages app/ with web/in_browser.blood beside it, and adds Blood's own
# package for the browser, which pkg/ does not hold.
#   web/build.sh [FOLDER]   puts the page, app.wasm, the example notes and Blood's scripts there (default: web/dist)
# PAGE_ONLY=1 keeps the app.wasm that is there. WEB_OPT chooses the optimization (default z, for size). BLOOD_WASM_CC and BLOOD_WASM_LD choose clang and wasm-ld.
set -euo pipefail
[ $# -le 1 ] || { echo "usage: web/build.sh [FOLDER]" >&2; exit 2; }
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd); st="$root/.cache/web-stage"
out=${1:-"$root/web/dist"}
mkdir -p "$out" "$st"; out=$(cd "$out" && pwd)
export PATH="$HOME/.blood/bin:$PATH"

# The first of these that can be run.
first() { local p; for p in "$@"; do if [ -n "$p" ] && command -v "$p" >/dev/null; then command -v "$p"; return; fi; done; return 1; }
cc=$(first "${BLOOD_WASM_CC:-}" /opt/homebrew/opt/llvm/bin/clang /usr/local/opt/llvm/bin/clang clang) || { echo "build: no clang; set BLOOD_WASM_CC" >&2; exit 1; }
ld=$(first "${BLOOD_WASM_LD:-}" /opt/homebrew/opt/lld/bin/wasm-ld /usr/local/opt/lld/bin/wasm-ld wasm-ld) || { echo "build: no wasm-ld; set BLOOD_WASM_LD" >&2; exit 1; }
"$cc" --print-targets 2>/dev/null | grep -q wasm32 || { echo "build: $cc cannot build for wasm32 (Apple's cannot); install LLVM or set BLOOD_WASM_CC" >&2; exit 1; }
node=$(first "${NODE:-}" node "$HOME/.local/node25/bin/node") || { echo "build: no node; set NODE" >&2; exit 1; }

# Replaces text in a file, and stops when it is not there: after a change upstream, sed would quietly do nothing.
swap() {
    "$node" -e 'const fs = require("fs"), [file, from, to] = process.argv.slice(1), s = fs.readFileSync(file, "utf8");
if (s.split(from).length !== 2) { console.error(`build: expected once in ${file}: ${from}`); process.exit(1) }
fs.writeFileSync(file, s.replace(from, () => to))' "$@"
}

blood="$root/.cache/blood-v0.0.22"
[ -d "$blood/pkg/ui/web" ] || "$root/tools/vendor.sh" --verify
rsync -a --delete --exclude .blood --exclude /app/in_browser.blood "$root/app" "$root/lib" "$root/mcp" "$root/pkg" "$st/"
rsync -a "$blood/pkg/ui/web" "$st/pkg/ui/"
cp "$root/workspace.blood" "$st/workspace.blood"
swap "$st/workspace.blood" '"pkg/ui/tokens",' '"pkg/ui/tokens", "pkg/ui/web",'
swap "$st/app/package.blood" 'Dep { name: "ui.doc" },' 'Dep { name: "ui.doc" }, Dep { name: "ui.web" },'
swap "$st/app/package.blood" 'symbols: ["bloodstone_*"' 'symbols: ["open_surface", "close_surface", "step_surface", "edit_surface", "read_surface_*", "set_width", "open_vault", "settle", "news", "tell", "take_notes", "read_said", "take_clip", "bloodstone_*"'
cmp -s "$root/web/in_browser.blood" "$st/app/in_browser.blood" || cp "$root/web/in_browser.blood" "$st/app/in_browser.blood"

[ -n "${PAGE_ONLY:-}" ] && [ -f "$out/app.wasm" ] || (cd "$st" && BLOOD_CC="$cc" BLOOD_WASM_LD="$ld" blood build bloodsidian --emit cdylib --target wasm32-unknown-unknown --release --opt "${WEB_OPT:-z}" -o "$out/app.wasm")
cp "$blood/pkg/ui/web/js/"{abi,render,trap,window}.js "$out/"
# The page also calls what web/in_browser.blood exports beside Blood's own functions.
swap "$out/window.js" $'\n    close() {\n' $'\n    ask(fn) { return guard(() => fn(e, handle, alloc)) },\n    close() {\n'
cp "$root/web/page/"* "$out/"
mkdir -p "$out/fonts"; cp "$root/assets/fonts/"*.{ttf,otf} "$root/assets/fonts/"*-LICENSE.txt "$out/fonts/"
"$node" "$root/web/notes.mjs" "$root/docs/demo-vault" "$out/notes.json"
cp "$root/LICENSE" "$out/LICENSE.txt"
cp "$blood/LICENSE" "$out/BLOOD-LICENSE.txt" 2>/dev/null || cp "$root/pkg/LICENSE" "$out/BLOOD-LICENSE.txt"
echo "app.wasm: $(($(wc -c < "$out/app.wasm"))) bytes, $(($(gzip -9c "$out/app.wasm" | wc -c))) compressed"
