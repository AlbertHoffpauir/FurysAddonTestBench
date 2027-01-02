#!/usr/bin/env python3
"""testbench.py: test an Elder Scrolls Online addon without the game. One command, a plain answer.

    python3 testbench.py <addon folder> [more addon folders]

It logs in with the addon, uses every control on its settings pages, types its chat commands and clicks through
every window that comes up, and tells what went wrong. Nothing is changed in the addon's folder.

    --addons <folder>     where the libraries the addon needs are (default: the folder the addon is in, and the
                          game's own AddOns folder if this machine has one)
    --saved <folder>      a SavedVariables folder to start with (default: a fresh install)
    --lang <code>         en de fr es ru jp zh, or "all" (default: en)
    --only <steps>        login, settings, windows (default: all three)
    --optional            also load the optional libraries the addon names, where they are found
    --report <file.html>  where the report page goes (default: testbench-report.html in the current folder)
    --all                 also list what the bench itself could not follow
    --open                open the report page when the run is over

With no folder given it lists the addons in the game's AddOns folder and asks which one.

What a clean run means and what it does not: see the top of README.md for what a run proves.
"""
import argparse
import html
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.environ.get("ESOUI_SOURCE", os.path.expanduser("~/esoui/esoui"))
SOURCE_URL = "https://github.com/esoui/esoui"
LANGS = ["en", "de", "fr", "es", "ru", "jp", "zh"]
STEPS = {
    "login": (None, "Login", "the addon loads and the player logs in"),
    "settings": ("play/settings_click.lua", "Settings", "every control on every settings page is used once"),
    "windows": ("play/windows.lua", "Windows", "every chat command is typed and every window clicked through"),
}
# What a person who wrote the addon wants to hear about, in this order, and how it is said.
TOLD = [
    ("error", "ERROR", "a Lua error a player would see"),
    ("setup", "NOT LOADED", "an addon could not load"),
    ("fail", "ERRORS WHILE USED", "errors came up while this was used; they are listed above"),
    ("misuse", "REFUSED BY THE GAME", "the game would refuse or ignore this"),
    ("fit", "TEXT DOES NOT FIT", "a text is wider than its room"),
    ("over", "TEXT OVER TEXT", "a text lies over another text or over a button"),
    ("empty", "NOTHING TO READ", "a button or a drop-down choice shows no text"),
    ("look", "WORTH A LOOK", "for a person to judge"),
]
QUIET = ("engine", "game", "blind", "unknown", "madeup")    # the bench's own limits: counted, listed with --all


def say(text=""):
    print(text, flush=True)


def stop(text):
    say(text)
    raise SystemExit(2)


# ---------------------------------------------------------------- setting up
def get_source():
    """The game's own interface code. It is ZeniMax's, so it is fetched from its public home, never shipped here."""
    half = os.path.join(SOURCE, "not-complete.txt")
    if os.path.isdir(os.path.join(SOURCE, "esoui")) and not os.path.isfile(half):
        return
    say("Getting the game's interface code from %s (once, a few minutes) ..." % SOURCE_URL)
    os.makedirs(os.path.dirname(SOURCE), exist_ok=True)
    env = dict(os.environ, GIT_LFS_SKIP_SMUDGE="1")
    done = None
    if shutil.which("git") and not os.path.isdir(SOURCE):
        done = subprocess.run(["git", "clone", "--depth", "1", SOURCE_URL, SOURCE], env=env)
    if (done is None or done.returncode != 0) and not get_source_zip():
        stop("Could not get the game's interface code. Or download %s yourself and set ESOUI_SOURCE to its folder." % SOURCE_URL)


def get_source_zip():
    """Without git: the same code as one zip from the same public home. True when it is in place.
    Files are written straight into their place (a virus scanner that still reads the fresh files makes Windows
    refuse to rename their folder); the note not-complete.txt marks a download that did not end."""
    import urllib.request, urllib.error, zipfile, tempfile
    half = os.path.join(SOURCE, "not-complete.txt")
    try:
        with tempfile.TemporaryFile() as held:
            try:
                with urllib.request.urlopen(SOURCE_URL + "/archive/refs/heads/live.zip", timeout=120) as got:
                    shutil.copyfileobj(got, held)
            except (urllib.error.URLError, TimeoutError, ConnectionError) as why:
                say("The download did not work: %s. Check the connection and start again." % why)
                return False
            os.makedirs(SOURCE, exist_ok=True)
            with open(half, "w") as f:
                f.write("The download into this folder did not end. The next run starts it again.\n")
            with zipfile.ZipFile(held) as z:
                commit = z.comment.decode("ascii", "replace").strip()
                for info in z.infolist():
                    name = info.filename.split("/", 1)[-1]          # the zip's top folder is named after the branch
                    if info.is_dir() or not (name.startswith("esoui/") or name == "ESOUIDocumentation.txt") or ".." in name:
                        continue
                    to = os.path.join(SOURCE, *name.split("/"))
                    os.makedirs(os.path.dirname(to), exist_ok=True)
                    with z.open(info) as a, open(to, "wb") as b:
                        shutil.copyfileobj(a, b)
        with open(os.path.join(SOURCE, "commit.txt"), "w") as f:
            f.write(commit[:7] + "\n")
        os.remove(half)
    except (OSError, zipfile.BadZipFile) as why:
        say("The download came, but it could not be unpacked into %s: %s" % (SOURCE, why))
        say("If a virus scanner or another program holds that folder, wait a minute and start again. "
            "Or move this folder to a place you may write to.")
        return False
    return os.path.isdir(os.path.join(SOURCE, "esoui"))


def get_lua():
    own = os.path.join(HERE, "bin", "lua.exe" if os.name == "nt" else "lua")
    if os.path.isfile(own):
        return
    say("Building the Lua the bench runs on (once) ...")
    done = subprocess.run([sys.executable, os.path.join(HERE, "bin", "build.py")], capture_output=True, text=True)
    if not os.path.isfile(own):
        stop("Could not build it. It needs a C compiler (gcc or clang; on Windows MinGW-w64), or use the release package.\n"
             + done.stdout[-600:] + done.stderr[-600:])


def game_addons_folders():
    """The game's AddOns folders on this machine, if any (Windows, macOS, Linux with Steam)."""
    home = os.path.expanduser("~")
    roots = [os.path.join(home, "Documents", "Elder Scrolls Online"), os.path.join(home, "OneDrive", "Documents", "Elder Scrolls Online"),
             os.path.join(home, ".steam", "steam", "steamapps", "compatdata", "306130", "pfx", "drive_c", "users", "steamuser",
                          "Documents", "Elder Scrolls Online")]
    if os.name == "nt":          # Documents may have been moved to another drive: Windows knows where
        try:
            import winreg
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders") as key:
                moved = os.path.join(os.path.expandvars(winreg.QueryValueEx(key, "Personal")[0]), "Elder Scrolls Online")
            if moved not in roots:
                roots.insert(0, moved)
        except OSError:
            pass
    return [p for r in roots for p in (os.path.join(r, "live", "AddOns"), os.path.join(r, "pts", "AddOns")) if os.path.isdir(p)]


def manifest(folder):
    name = os.path.basename(folder.rstrip("/\\"))
    for ext in (".addon", ".txt"):
        path = os.path.join(folder, name + ext)
        if os.path.isfile(path):
            return path
    return None


def head_of(folder):
    head = {}
    for line in open(manifest(folder), encoding="utf-8-sig", errors="replace").read().replace("\r", "").split("\n"):
        m = re.match(r"##\s*(\w+):\s*(.*)", line.strip())
        if m:
            head.setdefault(m[1], m[2].strip())
    return head


def known_addons(search):
    """name -> folder, for every addon in the search folders and the ones packed inside them (the game looks 3 deep)."""
    found = {}

    def look(folder, depth):
        try:
            entries = sorted(os.listdir(folder))
        except OSError:
            return
        for entry in entries:
            path = os.path.join(folder, entry)
            if os.path.isdir(path) and not entry.startswith("."):
                if manifest(path):
                    found.setdefault(entry, path)
                if depth < 3:
                    look(path, depth + 1)
    for folder in search:
        look(folder, 1)
    return found


def with_dependencies(folders, search, optional):
    """The folders to load: the ones asked for and everything they need. Also the names nobody has."""
    known = known_addons(search)
    for f in folders:
        known[os.path.basename(f.rstrip("/\\"))] = f
    asked = {os.path.basename(f.rstrip("/\\")) for f in folders}
    missing = {}

    def deps(name):
        head = head_of(known[name])
        for key, needed in (("DependsOn", True), ("PCDependsOn", True), ("OptionalDependsOn", False), ("PCOptionalDependsOn", False)):
            for dep in head.get(key, "").split():
                yield re.split(r"[<>=]", dep)[0], needed

    # Who is loaded: what is asked for, everything that needs, and with --optional the optional addons the asked ones
    # name themselves. Not the optional ones of those in turn: that would pull in half the AddOns folder.
    chosen = set()

    def choose(name, wanted_by, must):
        if name in chosen:
            return
        if name not in known:
            if must:
                missing.setdefault(name, wanted_by)
            return
        chosen.add(name)
        for dep, needed in deps(name):
            if needed or (optional and name in asked):
                choose(dep, name, needed)
    for name in sorted(asked):
        choose(name, None, True)

    # In which order: as the game does, an addon after everything it names that is loaded too, optional or not.
    out, seen = [], set()

    def visit(name):
        if name in seen or name not in chosen:
            return
        seen.add(name)
        for dep, _ in deps(name):
            visit(dep)
        out.append(known[name])
    for f in folders:
        visit(os.path.basename(f.rstrip("/\\")))
    for name in sorted(chosen):
        visit(name)
    return out, missing


# ---------------------------------------------------------------- running
def run_step(game, folders, lang, script, saved, work, minutes=5):
    out = os.path.join(work, "report-%s-%s.lua" % (lang, os.path.basename(script or "login")))
    more = {"script": os.path.join(HERE, script)} if script else {}
    more["cautious"] = True     # see madeUp in engine/base.lua
    if saved:
        more["saved"] = saved
    plan = game.plan(folders, lang, out, **more)
    try:
        run = subprocess.run([game.LUA, game.boot(), plan], capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=minutes * 60)
    except subprocess.TimeoutExpired:
        # One step that never ends must not hold up the steps after it.
        return None, ("Stopped after %g minute%s without an end. Either the addon loops here for ever (the game would freeze), "
                      "or it is doing more than the bench can do in that time: --minutes gives it longer." % (minutes, "" if minutes == 1 else "s"))
    if not os.path.isfile(out):
        return None, (run.stdout[-1500:] + run.stderr[-1500:]).strip()
    lines = subprocess.run([game.LUA, os.path.join(HERE, "play", "report_lines.lua"), out], capture_output=True, text=True,
                           encoding="utf-8", errors="replace")
    findings, passed, failed = [], 0, 0
    for line in lines.stdout.split("\n"):
        cells = [c.replace("\\n", "\n").replace("\\t", "\t").replace("\\\\", "\\") for c in line.split("\t")]
        if cells[0] == "#":
            passed, failed = int(cells[1]), int(cells[2])
        elif len(cells) >= 7:
            findings.append(dict(kind=cells[0], n=int(cells[1] or 1), addon=cells[2], file=cells[3], line=cells[4], text=cells[5], trace=cells[6],
                                 via=[x for x in (cells[7] if len(cells) > 7 else "").split(",") if x]))
    for f in findings:
        # The step's own script broke off part way: what it did not get to is not "clean".
        if f["kind"] == "engine" and f["text"].startswith("the bench's own script stopped"):
            return None, "The step broke off part way, so nothing can be said about what came after.\n" + f["text"] + "\n" + f["trace"]
    return dict(findings=findings, passed=passed, failed=failed), None


def did(f):
    """The journeys' own summary of what they did: told as a plain line, it is not a finding."""
    return f["kind"] == "look" and (f["text"].startswith("Used: ") or " chat commands typed, " in f["text"])


def limit(f, result):
    """A journey counted errors, and none of them is an addon's: the bench's own gaps got in the way of that step."""
    counted = f["kind"] == "fail" and (" errors while " in f["text"] or " errors when typed" in f["text"])
    return counted and not any(x["kind"] == "error" and not others(x) for x in result["findings"])


TESTED, LOADED = [], []     # folder names: the addons asked for, and everything loaded
NEEDS = {}                  # folder name: every addon it names in its manifest, and what those name in turn


def needs(folders):
    """Fills NEEDS from the manifests of everything loaded."""
    named = {}
    for folder in folders:
        head = head_of(folder)
        named[os.path.basename(folder)] = {re.split(r"[<>=]", dep)[0] for key in ("DependsOn", "PCDependsOn", "OptionalDependsOn", "PCOptionalDependsOn")
                                           for dep in head.get(key, "").split()}
    for name in named:
        reach, todo = set(), list(named[name])
        while todo:
            dep = todo.pop()
            if dep not in reach:
                reach.add(dep)
                todo.extend(named.get(dep, ()))
        NEEDS[name] = reach


def caller(f):
    """The tested addon that a finding in a library counts for: the line ran because that addon called it.

    Only down the line of what an addon names in its manifest. A library that calls back into an addon which then
    fails is the other way round, and stays that addon's."""
    if not f["addon"] or f["addon"] in TESTED:
        return None
    return next((v for v in f["via"] if v in TESTED and f["addon"] in NEEDS.get(v, ())), None)


def others(f):
    """True when a finding belongs to an addon that was only loaded along, not to one that is tested."""
    if f["addon"]:
        return f["addon"] not in TESTED and not caller(f)
    text = f["text"].lower()
    hit = max((n for n in LOADED if n.lower() in text), key=len, default=None)
    return hit is not None and hit not in TESTED


TOO_BIG = re.compile(r"does not compile: .*(has more than \d+ (local variables|upvalues)|too complex|too many syntax levels|overflow)")


def too_big(result):
    """The text of a finding that says a file is beyond what Lua 5.1 can hold, or None."""
    for f in (result or {}).get("findings", []):
        if TOO_BIG.search(f["text"]):
            return f["text"].strip()
    return None


def where(f):
    spot = f["file"] + (":" + f["line"] if f["line"] else "") if f["file"] else f["addon"]
    by = caller(f)
    if by:      # inside a library, on a call from the tested addon
        spot = "in %s%s, called by %s" % (f["addon"], ", " + spot if f["file"] else "", by)
    return " (%s)" % spot if spot else ""


def tell(results, show_all):
    """Prints what was found. Returns how many things need the author."""
    bad = 0
    for lang, key, result, crash in results:
        _, title, what = STEPS[key]
        label = "%s%s" % (title, "" if lang == "en" else " [%s]" % lang)
        if crash is not None:
            bad += 1
            if crash.startswith("Stopped after "):
                say("%-14s DID NOT FINISH. %s" % (label, crash))
            else:
                say("%-14s THE BENCH STOPPED. This is the bench's fault, not the addon's:\n%s" % (label, crash))
            continue
        every = [(k, t, f) for k, t, _ in TOLD for f in result["findings"] if f["kind"] == k and not did(f) and not limit(f, result)]
        told = [x for x in every if not others(x[2])]
        along = [x for x in every if others(x[2])]
        serious = [x for x in told if x[0] != "look"]
        bad += len(serious)
        madeup = [f for f in result["findings"] if f["kind"] == "madeup" and not others(f)]
        partly = madeup or any(limit(f, result) and not others(f) for f in result["findings"])
        say("%-14s %s" % (label, "%d to look at" % len(told) if told else ("partly tested, nothing found" if partly else "clean: " + what)))
        for _, tag, f in told:
            times = " x%d" % f["n"] if f["n"] > 1 else ""
            say("    %s%s%s: %s" % (tag, times, where(f), f["text"].strip().replace("\n", "\n        ")[:900]))
        if along:
            names = sorted({f["addon"] or "another addon" for _, _, f in along})
            say("    Not counted: %d thing%s in addons that were only loaded along (%s). The report page lists them." % (
                len(along), "" if len(along) == 1 else "s", ", ".join(names)))
        for f in result["findings"]:
            if did(f):
                say("    Did: " + f["text"].replace(" Left alone: .", "").strip())
            if limit(f, result) and not others(f):
                say("    NOT FULLY TESTED: the bench does not know enough of the game for this part (%s). Not the addon's fault." % f["text"].split(":")[0])
        for f in madeup:
            say("    NOT FULLY TESTED%s: %s\n        Not the addon's fault: what follows that line was not tested." % (where(f), f["text"].strip()[:500]))
        quiet = [f for f in result["findings"] if f["kind"] in QUIET and f not in madeup]
        if show_all:
            for f in quiet:
                say("    (bench) %s: %s" % (f["kind"], f["text"].strip()[:300]))
    return bad


def page(path, names, results):
    rows = []
    for lang, key, result, crash in results:
        _, title, what = STEPS[key]
        if crash is not None:
            why = "Did not finish." if crash.startswith("Stopped after ") else "The bench stopped. This is the bench's fault, not the addon's."
            rows.append("<h2>%s [%s]</h2><p class=bad>%s</p><pre>%s</pre>" % (title, lang, why, html.escape(crash)))
            continue
        every = [(t, d, f) for k, t, d in TOLD for f in result["findings"] if f["kind"] == k and not did(f) and not limit(f, result)]
        told = [x for x in every if not others(x[2])]
        along = [x for x in every if others(x[2])]
        rows.append("<h2>%s [%s] <span class=%s>%s</span></h2><p class=what>%s</p>" % (
            title, lang, "bad" if told else "good", "%d to look at" % len(told) if told else "clean", html.escape(what)))
        for tag, meaning, f in told:
            trace = "<details><summary>where it happened</summary><pre>%s</pre></details>" % html.escape(f["trace"]) if f["trace"] else ""
            rows.append("<div class=f><b>%s</b>%s <i>%s</i><span class=w>%s</span><p>%s</p>%s</div>" % (
                tag, " &times;%d" % f["n"] if f["n"] > 1 else "", html.escape(meaning), html.escape(where(f)), html.escape(f["text"]), trace))
        if along:
            rows.append("<details class=o><summary>Not counted: %d thing%s in other addons that were loaded along with it</summary>"
                        "<p class=what>These are not in the addon you tested. They are here in case one of them gets in its way.</p>" % (
                            len(along), "" if len(along) == 1 else "s"))
            for tag, meaning, f in along:
                rows.append("<div class='f g'><b>%s</b>%s <i>%s</i><span class=w>%s</span><p>%s</p></div>" % (
                    tag, " &times;%d" % f["n"] if f["n"] > 1 else "", html.escape(meaning), html.escape(where(f)), html.escape(f["text"])))
            rows.append("</details>")
        for f in result["findings"]:
            if did(f):
                rows.append("<p class=what>Did: %s</p>" % html.escape(f["text"].replace(" Left alone: .", "").strip()))
            if limit(f, result) and not others(f):
                rows.append("<p class=what>Not fully tested: the bench does not know enough of the game for this part (%s). Not the addon's fault.</p>" % html.escape(f["text"].split(":")[0]))
        quiet = sum(f["n"] for f in result["findings"] if f["kind"] in QUIET)
        if quiet:
            rows.append("<p class=what>The bench itself could not follow %d things in this step (run with --all to list them).</p>" % quiet)
    with open(path, "w", encoding="utf-8") as f:
        f.write("""<!DOCTYPE html><meta charset="utf-8"><title>Addon Test Bench report</title>
<style>body{font:15px/1.5 system-ui,sans-serif;max-width:60em;margin:2em auto;padding:0 1em;color:#222}
h1{font-size:1.5em}h2{font-size:1.15em;margin-top:2em;border-top:1px solid #ccc;padding-top:.8em}
.good{color:#1a7f37}.bad{color:#b42318}.what{color:#666}.f{border-left:3px solid #b42318;padding:.2em .8em;margin:.8em 0}
.f.g{border-color:#999}.o{margin:1em 0}.o summary{cursor:pointer;color:#666}
.f i{color:#666;margin-left:.5em}.w{color:#666;margin-left:.5em}pre{background:#f4f4f4;padding:.6em;overflow:auto;font-size:.85em}
@media(prefers-color-scheme:dark){body{background:#161616;color:#ddd}pre{background:#222}h2{border-color:#444}}</style>
<h1>Addon Test Bench report</h1><p>Tested: %s</p>
<p class=what>A clean step means the addon's own code ran without an error on the game's own interface code, with no game
running. It does not replace a test in the game: what the game's engine itself does is stood in for.</p>%s""" % (
            html.escape(", ".join(names)), "\n".join(rows)))


def pick():
    """No folder was given: list the addons in the game's AddOns folder and ask which one."""
    found = []
    for root in game_addons_folders():
        found += [os.path.join(root, n) for n in sorted(os.listdir(root), key=str.lower)
                  if os.path.isdir(os.path.join(root, n)) and manifest(os.path.join(root, n))]
    if not found:
        stop("Give the addon's folder: testbench.py <addon folder>. (No AddOns folder of the game was found on this machine.)")
    shown = found
    while True:
        if len(shown) <= 30:
            for i, f in enumerate(shown, 1):
                say("%4d  %s" % (i, os.path.basename(f)))
            ask = "Which one? Type its number, or part of a name, then Enter: "
        else:
            ask = "%d addons are installed. Type part of your addon's name, then Enter (or * to list them all): " % len(shown)
        try:
            answer = input(ask).strip()
        except EOFError:
            answer = ""
        if not answer:
            stop("No addon was picked.")
        if answer == "*":
            for i, f in enumerate(shown, 1):
                say("%4d  %s" % (i, os.path.basename(f)))
            ask = "Which one? Type its number, or part of a name, then Enter: "
            try:
                answer = input(ask).strip()
            except EOFError:
                answer = ""
            if not answer:
                stop("No addon was picked.")
        if answer.isdigit() and 1 <= int(answer) <= len(shown):
            return shown[int(answer) - 1]
        exact = [f for f in found if os.path.basename(f).lower() == answer.lower()]
        if exact:
            return exact[0]
        match = [f for f in found if answer.lower() in os.path.basename(f).lower()]
        if len(match) == 1:
            return match[0]
        if not match:
            say("No installed addon has %r in its name." % answer)
            shown = found
        else:
            shown = match


def main():
    for stream in (sys.stdout, sys.stderr):      # a Windows console that cannot show a letter must not stop the run
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    p = argparse.ArgumentParser(description="Test an Elder Scrolls Online addon without the game.", add_help=True)
    p.add_argument("folders", nargs="*", help="the addon's folder (the one that holds its .txt or .addon manifest)")
    p.add_argument("--addons", action="append", default=[])
    p.add_argument("--saved")
    p.add_argument("--lang", default="en")
    p.add_argument("--only", default="login,settings,windows")
    p.add_argument("--optional", action="store_true")
    p.add_argument("--report", default="testbench-report.html")
    p.add_argument("--all", action="store_true")
    p.add_argument("--minutes", type=float, default=5, help="how long one step may run before the bench stops it")
    p.add_argument("--open", action="store_true", help="open the report page when the run is over")
    a = p.parse_args()
    if not a.folders:
        a.folders = [pick()]

    folders = [os.path.abspath(f) for f in a.folders]
    for f in folders:
        if not os.path.isdir(f):
            stop("There is no folder %s" % f)
        if not manifest(f):
            name = os.path.basename(f)
            stop("%s has no manifest. An addon's folder holds a file named %s.txt (or .addon); give that folder." % (f, name))
    langs = LANGS if a.lang == "all" else a.lang.split(",")
    for lang in langs:
        if lang not in LANGS:
            stop("--lang %s: the game's languages are %s" % (lang, " ".join(LANGS)))
    steps = a.only.split(",")
    for s in steps:
        if s not in STEPS:
            stop("--only %s: the steps are %s" % (s, " ".join(STEPS)))
    if os.environ.get("BENCH_LIBS"):
        a.addons.append(os.environ["BENCH_LIBS"])
    search = [os.path.abspath(x) for x in a.addons] + sorted({os.path.dirname(f) for f in folders}) + game_addons_folders()
    load, missing = with_dependencies(folders, search, a.optional)
    if missing:
        say("These are needed and were not found:")
        for name, by in sorted(missing.items()):
            say("    %s (needed by %s)" % (name, by))
        stop("Put them next to the addon, or name the folder that holds them with --addons <folder>.\nLooked in: " + ", ".join(search))

    get_source()
    get_lua()
    sys.path.insert(0, HERE)
    import game
    names = [os.path.basename(f) for f in folders]
    TESTED[:] = names
    LOADED[:] = [os.path.basename(f) for f in load]
    needs(load)
    say("Testing %s" % ", ".join(names))
    with_them = [os.path.basename(f) for f in load if f not in folders]
    if with_them:
        say("Loaded with: %s" % ", ".join(with_them))
    for folder in load:
        _, _, lost = game.addon_files(folder, langs[0])
        if lost:
            mine = folder in folders
            say("%s %s: its manifest names %d file%s that %s not there: %s%s" % (
                "FILES MISSING," if mine else "NOTE", os.path.basename(folder), len(lost), "" if len(lost) == 1 else "s",
                "is" if len(lost) == 1 else "are", ", ".join(lost[:6]), " ..." if len(lost) > 6 else ""))
            say("    The game skips such files without a word%s." % (
                ": fine for test files left out of a release, a mistake for anything else" if mine
                else ". If errors below start in %s, check this copy of it first" % os.path.basename(folder)))
    say("")
    work = tempfile.mkdtemp(prefix="testbench-")
    results = []
    for lang in langs:
        for key in steps:
            if key == "settings" and not any(os.path.basename(f) == "LibAddonMenu-2.0" for f in load):
                if lang == langs[0]:
                    say("%-14s skipped: no settings page to test (LibAddonMenu is not among what was loaded)" % "Settings")
                continue
            result, crash = run_step(game, load, lang, STEPS[key][0], a.saved, work, a.minutes)
            big = too_big(result)
            if big:
                # The game's Lua holds bigger files than Lua 5.1 can (measured: 1000 locals in one function load there).
                # A file the bench cannot load leaves holes everywhere after it, so nothing found then is the addon's.
                say("NOT TESTED: a file is larger than the bench's Lua can hold. The game loads it. Not the addon's fault.")
                say("    " + big[:300])
                say("")
                say("RESULT: not tested (the bench's limit).")
                return 0
            if result and key != "login" and "login" in steps:      # told once, under Login
                result["findings"] = [f for f in result["findings"] if " writes into the chat window at login" not in f["text"]]
            results.append((lang, key, result, crash))
            tell(results[-1:], a.all)
    bad = sum(1 for _, _, r, c in results if c is not None) + sum(
        1 for _, _, r, c in results if r for f in r["findings"] if f["kind"] in ("error", "setup", "fail", "misuse", "fit", "over", "empty") and not limit(f, r) and not others(f))
    quiet = sum(f["n"] for _, _, r, _ in results if r for f in r["findings"] if f["kind"] in QUIET)
    page(a.report, names, results)
    say("")
    say("RESULT: %s" % ("nothing found." if bad == 0 else "%d thing%s to fix or look at." % (bad, "" if bad == 1 else "s")))
    if quiet:
        say("The bench itself could not follow %d things (its limits, not the addon's faults; --all lists them)." % quiet)
    say("Report page: %s" % os.path.abspath(a.report))
    if a.open:
        import webbrowser
        webbrowser.open("file:///" + os.path.abspath(a.report).replace(os.sep, "/").lstrip("/"))
    say("A clean run is not a test in the game: see the top of README.md for what a run proves.")
    raise SystemExit(1 if bad else 0)


if __name__ == "__main__":
    main()
