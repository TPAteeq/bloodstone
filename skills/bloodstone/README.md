# Agents in Bloodstone

Agents run in your own terminal. They reach the open app through `bin/bloodstone-mcp`, a small program that `just build`
makes. The app must be open, and with `--edit` when the agent should change notes (until then, only on a copy: `just try-edit`).

With the Mac app in Applications, use the program inside it:

    claude mcp add bloodstone -- /Applications/Bloodstone.app/Contents/MacOS/bloodstone-mcp

With a build of your own, replace `/path/to/bloodstone` below with the folder of this repository.

## Claude Code

    claude mcp add bloodstone -- /path/to/bloodstone/bin/bloodstone-mcp
    mkdir -p ~/.claude/skills && ln -s /path/to/bloodstone/skills/bloodstone ~/.claude/skills/bloodstone

## OpenCode

    opencode mcp add --global bloodstone -- /path/to/bloodstone/bin/bloodstone-mcp
    mkdir -p ~/.config/opencode/skills && ln -s /path/to/bloodstone/skills/bloodstone ~/.config/opencode/skills/bloodstone

## Try it

Open a note, select a list of numbers, and say in the terminal: "Turn what I selected into a chart with a slider."
A thin line in the accent colour marks what an agent wrote, until you change that part. `Cmd+Z` (`Ctrl+Z` on Linux) takes it back.

## What agents cannot do

Run code blocks, make, delete or rename notes, or read anything outside the vault. A change of a note that is not on your screen
waits in the list of changes by agents (`Cmd+Shift+A`) until you accept it. Their scripts
run without files and network, for one second at most. Only programs of your own user can open the socket,
`~/Library/Application Support/Bloodstone/bloodstone.sock` on a Mac, `$XDG_RUNTIME_DIR/bloodstone.sock` on Linux.
