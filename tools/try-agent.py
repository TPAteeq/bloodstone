#!/usr/bin/env python3
"""Runs the app off screen on a copy of the sample vault, and works in it through bin/bloodstone-mcp as an agent would."""
import fcntl, json, os, pathlib, shutil, socket, stat, subprocess, sys, tempfile, time

root = pathlib.Path(__file__).resolve().parent.parent
tmp = pathlib.Path(tempfile.mkdtemp(prefix="bloodsidian-agent-"))
vault = tmp / "vault"
shutil.copytree(root / "testdata/vault", vault)
# Files an agent must not reach by name, on the real disk, which does not tell capital from small letters.
(vault / "Gr\u00fc\u00dfe.md").write_text("Hello\n")
for hidden in [".obsidian", ".git", ".trash", ".hidden"]:
    (vault / hidden).mkdir(exist_ok=True)
    (vault / hidden / "x.md").write_text("Hello\n")
(tmp / "outside.md").write_text("Hello\n")
(vault / "Out.md").symlink_to(tmp / "outside.md")
(vault / "In.md").symlink_to(vault / "Watering log.md")
(vault / "Way").symlink_to(vault / "Seeds")
before = {p: p.read_bytes() for p in vault.rglob("*") if p.is_file()}
sock = tmp / "bloodstone.sock"
env = dict(os.environ, XDG_STATE_HOME=str(tmp / "state"), XDG_CONFIG_HOME=str(tmp / "config"), XDG_RUNTIME_DIR=str(tmp), BLOODSTONE_SOCKET=str(sock))


def start(seconds, env=env):
    return subprocess.Popen([root / "bin/bloodstone", vault, "--edit", "--note", "Garden plan.md", "--off-screen", str(seconds)], env=env)


def wait_for_socket():
    for _ in range(200):
        if sock.exists():
            return
        time.sleep(0.05)


app = start(24)
mcp = subprocess.Popen([root / "bin/bloodstone-mcp"], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
META = {"io.modelcontextprotocol/clientInfo": {"name": "trial", "version": "1"}, "io.modelcontextprotocol/protocolVersion": "2026-07-28", "io.modelcontextprotocol/clientCapabilities": {}}
count = 0


def send(method, params=None, modern=True):
    global count
    count += 1
    params = dict(params or {})
    if modern:
        params["_meta"] = META
    mcp.stdin.write(json.dumps({"jsonrpc": "2.0", "id": count, "method": method, "params": params}) + "\n")
    mcp.stdin.flush()
    got = json.loads(mcp.stdout.readline())
    assert got["id"] == count, got
    return got


def tool(name, **args):
    got = send("tools/call", {"name": name, "arguments": args})["result"]
    assert got["resultType"] == "complete"
    return got["content"][0]["text"], got["isError"]


def try_word():
    """What the app starts itself has to say the word it was given, with every request."""
    way = tmp / "way"
    way.mkdir()
    door = socket.socket(socket.AF_UNIX)
    door.bind(str(way / "bloodstone.sock"))
    door.listen(1)
    door.settimeout(10)
    asked = {"jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": {"name": "read_note", "arguments": {"word": "mine"}}}
    for given, wants in [({"BLOODSTONE_WORD": "w0rd"}, "w0rd"), ({}, None)]:
        p = subprocess.Popen([root / "bin/bloodstone-mcp"], env=dict(env, XDG_RUNTIME_DIR=str(way), **given), stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        p.stdin.write(json.dumps(asked) + "\n")
        p.stdin.flush()
        guest, _ = door.accept()
        line = json.loads(guest.makefile().readline())
        guest.sendall(b'{"id":1,"result":{}}\n')
        guest.close()
        assert line.get("word") == wants and line["params"] == {"word": "mine"}, line
        assert not json.loads(p.stdout.readline())["result"]["isError"]
        p.stdin.close()
        p.wait(5)
    door.close()


try:
    try_word()
    wait_for_socket()
    assert stat.S_IMODE(sock.stat().st_mode) == 0o600, "others can open the socket"
    # Both kinds of clients find the tools.
    assert send("server/discover")["result"]["supportedVersions"] == ["2026-07-28"]
    assert send("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}}, False)["result"]["protocolVersion"] == "2025-06-18"
    mcp.stdin.write('{"jsonrpc":"2.0","method":"notifications/initialized"}\n')
    names = [t["name"] for t in send("tools/list")["result"]["tools"]]
    assert names == [t["name"] for t in send("tools/list", None, False)["result"]["tools"]] and "insert_block" in names, names
    assert send("resources/list")["error"]["code"] == -32601

    script = 'const y = slider("Years", {min: 1, max: 30, value: 10})\ntext("Total", 100 * y)'
    said, bad = tool("check_script", script=script)
    assert not bad and "Total 1000" in said, said
    assert tool("check_script", script="while (true) {}")[1]
    assert tool("check_script", script='require("fs")')[1]

    said, bad = tool("get_context")
    here = json.loads(said)
    assert not bad and here["note"] == "Garden plan.md" and here["may_edit"], said
    said, bad = tool("insert_block", text=f"```psycho\n{script}\n```", version=here["version"])
    assert not bad, said
    said, bad = tool("insert_block", text="Again", version=here["version"])
    assert bad and "slider" in said, "an old version was accepted"
    assert tool("read_note", path="../state")[1] and tool("open_note", path="Nothing.md")[1]
    # A change of a note that is not open waits in the list, and the note stays as it is.
    log = json.loads(tool("read_note", path="Watering log.md")[0])
    said, bad = tool("insert_block", path="Watering log.md", text="- An agent was here", version="1")
    assert bad and "not the version" in said, said
    said, bad = tool("insert_block", path="Watering log.md", text="- An agent was here", version=log["version"])
    waits = json.loads(said)
    assert not bad and waits["state"] == "waits" and "Nothing is written yet" in waits["told"], said
    assert json.loads(tool("read_note", path="Watering log.md")[0]) == log
    changes = {c["change"]: c for c in json.loads(tool("list_changes")[0])["changes"]}
    assert changes[waits["change"]]["state"] == "waits" and changes[waits["change"]]["who"] == "trial", changes
    assert [c["path"] for c in changes.values() if c["state"] == "applied"] == ["Garden plan.md"], changes
    # Hidden files, links and other spellings are no notes here.
    for path in [".obsidian/x.md", ".git/x.md", ".trash/x.md", ".hidden/x.md", "Out.md", "In.md", "Way/Tomato.md", "watering log.md", "WATERING LOG.MD", "seeds/Tomato.md", "Gru\u0308\u00dfe.md", "GR\u00dcSSE.md", "Seeds/../Watering log.md", str(vault / "Watering log.md"), "../outside.md"]:
        text, broken = tool("read_note", path=path)
        version = "1" if broken else json.loads(text)["version"]
        said, bad = tool("insert_block", path=path, text="x", version=version)
        assert bad and "no note" in said, (path, said)
    # While another copy of the app has the list, and while it cannot be saved, nothing waits.
    folder = tmp / "state/bloodstone"
    inbox = next(folder.glob("inbox-*.json"))
    with open(folder / (inbox.stem.removeprefix("inbox-") + ".lock")) as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        said, bad = tool("insert_block", path="Watering log.md", text="- Busy", version=log["version"])
        assert bad and "busy" in said, said
    os.chmod(folder, 0o500)
    said, bad = tool("insert_block", path="Watering log.md", text="- No place", version=log["version"])
    os.chmod(folder, 0o700)
    assert bad and "Nothing was done" in said, said
    assert [c["state"] for c in json.loads(tool("list_changes")[0])["changes"]] == ["waits", "applied"]
    # The look: read it, change it, and be refused what cannot be used.
    said, bad = tool("get_look")
    assert said.startswith("{"), (said[:300], bad)
    names = {t["name"]: t for t in json.loads(said)["settings"]}
    assert not bad and names["layout.sidebar_width"]["now"] == "292" and names["color.heading"]["kind"] == "colour", said
    said, bad = tool("change_look", changes={"color.heading": "#ffb38a", "layout.sidebar_width": 230})
    assert not bad and "230" in said, said
    said, bad = tool("change_look", changes={"color.text": "#222222"})
    assert bad and "hard to see" in said, said
    assert tool("change_look", changes={"layout.hide": "sidebar"})[1] and tool("change_look", changes={})[1]
    look = tmp / "config/bloodstone/look.json"
    for _ in range(100):
        if look.exists():
            break
        time.sleep(0.05)
    assert json.loads(look.read_text()) == {"color.heading": "#ffb38a", "layout.sidebar_width": 230}, look.read_text()
    # A change in an editor counts too, and shows up for the agent.
    look.write_text('{"size.body": 22}')
    for _ in range(60):
        if json.loads(tool("get_look")[0])["changes"][-1]["who"] == "The file":
            break
        time.sleep(0.05)
    seen = {t["name"]: t["now"] for t in json.loads(tool("get_look")[0])["settings"]}
    assert seen["size.body"] == "22" and seen["color.heading"] == "#f8eeef", seen
    history = json.loads((tmp / "state/bloodstone/look-history.json").read_text())
    assert history["steps"][0]["who"] == "trial", history
    # The app saves by itself, and nothing else changed.
    want = f"```psycho\n{script}\n```"
    for _ in range(100):
        if want in (vault / "Garden plan.md").read_text():
            break
        time.sleep(0.05)
    changed = [p.name for p, old in before.items() if p.read_bytes() != old]
    assert changed == ["Garden plan.md"], changed
    assert (vault / "Garden plan.md").read_bytes().startswith(before[vault / "Garden plan.md"].rstrip())
    # A client that says nothing, or too much, does not hold up the others for long.
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(str(sock))
        said, bad = tool("get_context")
        assert not bad, said
    app.wait(40)
    assert app.returncode == 0 and not sock.exists()
    assert "not open" in tool("get_context")[0]
    # What waits is still there after a restart, and the agent hears what the user decided.
    app = start(8)
    wait_for_socket()
    assert {c["change"]: c["state"] for c in json.loads(tool("list_changes")[0])["changes"]}[waits["change"]] == "waits"
    kept = json.loads(inbox.read_text())
    for c in kept["all"]:
        if c["id"] == waits["change"]:
            c["how"] = "rejected"  # as another window of this vault writes it
    inbox.write_text(json.dumps(kept))
    assert {c["change"]: c["state"] for c in json.loads(tool("list_changes")[0])["changes"]}[waits["change"]] == "rejected"
    app.wait(40)
    # Two copies of the app with the same vault, and an agent in each at the same time: no proposal is lost.
    second = dict(env, BLOODSTONE_SOCKET=str(tmp / "second.sock"))
    apps = [start(10), start(10, second)]
    wait_for_socket()
    while not (tmp / "second.sock").exists():
        time.sleep(0.05)
    asked = []
    for who, where in [("one", env), ("two", second)]:
        text = "".join(json.dumps({"jsonrpc": "2.0", "id": n, "method": "tools/call", "params": {"_meta": META, "name": "insert_block", "arguments": {"path": "Watering log.md", "text": f"- {who} {n}", "version": log["version"]}}}) + "\n" for n in range(1, 16))
        p = subprocess.Popen([root / "bin/bloodstone-mcp"], env=where, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        p.stdin.write(text)
        p.stdin.flush()
        asked.append(p)
    numbers = []
    for p in asked:
        for _ in range(15):
            got = json.loads(p.stdout.readline())["result"]
            assert not got["isError"], got
            numbers.append(json.loads(got["content"][0]["text"])["change"])
        p.stdin.close()
        p.wait(5)
    listed = {c["id"]: c for c in json.loads(inbox.read_text())["all"]}
    assert len(set(numbers)) == 30 and all(listed[n]["how"] == "waits" for n in numbers), numbers
    assert {listed[n]["text"].strip() for n in numbers} == {f"- {who} {n}" for who in ("one", "two") for n in range(1, 16)}
    for a in apps:
        a.wait(20)
    assert [p.name for p, old in before.items() if p.read_bytes() != old] == ["Garden plan.md"]
    assert {p for p in vault.rglob("*") if p.is_file()} == set(before), "something was put into the vault"
    print("ok: an agent found the open note, tested a script and wrote it into the note; its change of another note waited")
finally:
    (tmp / "state/bloodstone").exists() and os.chmod(tmp / "state/bloodstone", 0o700)
    for a in [app] + globals().get("apps", []):
        a.poll() is None and a.kill()
    mcp.stdin.close()
    mcp.wait(5)
    shutil.rmtree(tmp)
