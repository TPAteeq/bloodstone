#!/usr/bin/env bash
# Fails if our code changes files or starts programs anywhere but in the places made for it. Tests may write, to memory.
# lib/save/save.blood and disk.blood beside it change notes, lib/state/saved.blood writes the app's own state, outside the vault, lib/state/look_file.blood
# writes the one file with the look, lib/save/sidebar.blood the one small file with the order of the sidebar, lib/save/trash.blood takes things out of the vault's .trash, lib/export/outbox.blood puts new web pages in the folder for downloads and never replaces a file, and
# app/browser.blood starts the web browser and wl-paste, and lib/bridge/bridge.blood makes and takes away its own socket. lib/repo starts
# git, lib/graphify the program that maps the vault, lib/eyes this program once more to read pictures, lib/export/press the same to make a PDF, and lib/runner the code blocks that the user clicked.
# lib/eyes/hand_over ends such a second process when it no longer listens. lib/vault/files opens a file only to read how it begins.
# lib/plugin/home.blood copies plugins into the app's folder for settings and keeps there what the user allowed, and own keys and macros.
# Opening a file in the way that only reads (ReadNonBlockNoFollow) is no writing.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
pattern='\.(write[a-z_]*|remove[a-z_]*|rename[a-z_]*|exchange|truncate|open|open_os|open_mode_os|copy_file[a-z_]*|make_dir[a-z_]*|create_dir[a-z_]*|symlink|link_os|set_times[a-z_]*|temp_[a-z_]*)\('
writes="(Fs|std\.sys|std\.os)$pattern"
starts='std\.sys\.(Process\.|Command|command\(|spawn|run_|exec)'
found=$(
    grep -rnE "$writes" app lib mcp --include='*.blood' --exclude='*_tests.blood' | grep -vE 'Fs\.open\([a-z_"/]+, \.ReadNonBlockNoFollow\)' | grep -vE '^lib/(plugin/home|state/saved|state/look_file|save/save|save/disk|save/sidebar|save/trash|export/outbox|bridge/bridge)\.blood:' | grep -vE '^lib/vault/files\.blood:[0-9]+: +let fd = std\.sys\.Fs\.open\(path, \.Read\)\?$' || true
    grep -rnE "$starts" app lib mcp --include='*.blood' --exclude='*_tests.blood' | grep -v -E '^(app/browser|lib/repo/repo|lib/runner/runner|lib/graphify/graphify|lib/eyes/eyes|lib/eyes/hand_over|lib/export/press)\.blood:' || true
)
if [ -n "$found" ]; then
    echo "$found" >&2
    echo "write-places: the lines above could change files" >&2
    exit 1
fi
# Agents, script blocks and plugins must have no way to git, to Graphify or to running code.
reach=$(
    grep -rnE '\b(runner|repo|graphify|eyes)\b' lib/bridge lib/script lib/plugin mcp --include='*.blood' || true
    grep -nE '\b(runner|repo|graphify|eyes)\.|\.Run\b|run_jobs|want_run|agree_to_run|start_run|agreed|act_on_git|git\.jobs|GitJob|map_jobs|ask_for_map|update\(' app/agent.blood app/inbox.blood app/inbox_panel.blood app/blocks/script.blood app/plug_run.blood || true
)
if [ -n "$reach" ]; then
    echo "$reach" >&2
    echo "write-places: agents, scripts and plugins must not reach what runs code or git" >&2
    exit 1
fi
echo "ok: only lib/save writes notes"
