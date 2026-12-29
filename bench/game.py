"""game.py: turns the game's public interface code and an addon's window files into tables the bench's engine can read.

The game's own code (https://github.com/esoui/esoui, by ZeniMax) is NOT kept here: it is cloned once per machine and
the converted files stay in the cache folder. Nothing of it may be published with our addons.
"""
import hashlib, os, re, subprocess, sys, tempfile, xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.environ.get("BENCH_CACHE") or os.path.join(tempfile.gettempdir(), "fury-bench")
SOURCE = os.environ.get("ESOUI_SOURCE", os.path.expanduser("~/esoui/esoui"))
SOURCE_URL = "https://github.com/esoui/esoui"

# The parts of the interface an addon can reach, in the order the game loads them (## DependsOn).
PARTS = ("fontstrings", "fontdefs", "ingamelocalization", "libraries", "common", "publicallingames",
         "pregameandingame", "appandingame", "ingame")
LANGUAGES = ("en", "de", "fr", "es", "ru", "jp", "zh")   # as in the names of the addons' language files

# Real values of the constants where the value itself matters (saved data, filters, texts by number). The documentation
# lists names only; these are the values the game prints with /script d(NAME), as used in the addons' notes and SVs.
# The last line is from the documentation's "Globals" list: plain numbers, no family to count through. PROBE: from
# addon authors' memory (three alliances, five pins in a lock, skills in slots 3 to 7 and the ultimate in 8).
VALUES = {}
for line in """
TOP 1|LEFT 2|TOPLEFT 3|BOTTOM 4|BOTTOMLEFT 6|RIGHT 8|TOPRIGHT 9|BOTTOMRIGHT 12|CENTER 128
TEXT_ALIGN_LEFT 0|TEXT_ALIGN_CENTER 1|TEXT_ALIGN_RIGHT 2|TEXT_ALIGN_TOP 0|TEXT_ALIGN_BOTTOM 2
TEXT_WRAP_MODE_TRUNCATE 0|TEXT_WRAP_MODE_ELLIPSIS 1
CT_INVALID_TYPE -1|CT_CONTROL 0|CT_LABEL 1|CT_DEBUGTEXT 2|CT_TEXTURE 3|CT_TOPLEVELCONTROL 4|CT_ROOT_WINDOW 5
CT_TEXTBUFFER 6|CT_BUTTON 7|CT_STATUSBAR 8|CT_EDITBOX 9|CT_COOLDOWN 10|CT_TOOLTIP 11|CT_SCROLL 12|CT_SLIDER 13
CT_BACKDROP 14|CT_MAPDISPLAY 15|CT_COLORSELECT 16|CT_LINE 17|CT_COMPASS 18|CT_TEXTURECOMPOSITE 19|CT_POLYGON 20
CT_VECTOR 21|CT_CANVAS 22
DL_BACKGROUND 0|DL_CONTROLS 1|DL_TEXT 2|DL_OVERLAY 3|DT_LOW 0|DT_MEDIUM 1|DT_HIGH 2|DT_PARENT -1
BSTATE_NORMAL 0|BSTATE_PRESSED 1|BSTATE_DISABLED 2|BSTATE_DISABLED_PRESSED 3
MOUSE_BUTTON_INDEX_LEFT 1|MOUSE_BUTTON_INDEX_RIGHT 2|MOUSE_BUTTON_INDEX_MIDDLE 3
ANCHOR_CONSTRAINS_XY 0|ANCHOR_CONSTRAINS_X 1|ANCHOR_CONSTRAINS_Y 2
BAG_WORN 0|BAG_BACKPACK 1|BAG_BANK 2|BAG_GUILDBANK 3|BAG_BUYBACK 4|BAG_VIRTUAL 5|BAG_SUBSCRIBER_BANK 6
BAG_HOUSE_BANK_ONE 7|BAG_HOUSE_BANK_TWO 8|BAG_HOUSE_BANK_THREE 9|BAG_HOUSE_BANK_FOUR 10|BAG_HOUSE_BANK_FIVE 11
BAG_HOUSE_BANK_SIX 12|BAG_HOUSE_BANK_SEVEN 13|BAG_HOUSE_BANK_EIGHT 14|BAG_HOUSE_BANK_NINE 15|BAG_HOUSE_BANK_TEN 16
BAG_COMPANION_WORN 17|BAG_FURNITURE_VAULT 18
EQUIP_SLOT_NONE -1|EQUIP_SLOT_HEAD 0|EQUIP_SLOT_NECK 1|EQUIP_SLOT_CHEST 2|EQUIP_SLOT_SHOULDERS 3|EQUIP_SLOT_MAIN_HAND 4
EQUIP_SLOT_OFF_HAND 5|EQUIP_SLOT_WAIST 6|EQUIP_SLOT_WRIST 7|EQUIP_SLOT_LEGS 8|EQUIP_SLOT_FEET 9|EQUIP_SLOT_COSTUME 10
EQUIP_SLOT_RING1 11|EQUIP_SLOT_RING2 12|EQUIP_SLOT_POISON 13|EQUIP_SLOT_BACKUP_POISON 14|EQUIP_SLOT_RANGED 15
EQUIP_SLOT_HAND 16|EQUIP_SLOT_CLASS1 17|EQUIP_SLOT_CLASS2 18|EQUIP_SLOT_CLASS3 19|EQUIP_SLOT_BACKUP_MAIN 20|EQUIP_SLOT_BACKUP_OFF 21
CURT_NONE 0|CURT_MONEY 1|CURT_ALLIANCE_POINTS 2|CURT_TELVAR_STONES 3|CURT_WRIT_VOUCHERS 4|CURT_CHAOTIC_CREATIA 5
CURT_CROWN_GEMS 6|CURT_CROWNS 7|CURT_STYLE_STONES 8|CURT_EVENT_TICKETS 9|CURT_UNDAUNTED_KEYS 10
CURRENCY_LOCATION_CHARACTER 0|CURRENCY_LOCATION_BANK 1|CURRENCY_LOCATION_GUILD_BANK 2|CURRENCY_LOCATION_ACCOUNT 3
ITEM_FUNCTIONAL_QUALITY_TRASH 0|ITEM_FUNCTIONAL_QUALITY_NORMAL 1|ITEM_FUNCTIONAL_QUALITY_MAGIC 2
ITEM_FUNCTIONAL_QUALITY_ARCANE 3|ITEM_FUNCTIONAL_QUALITY_ARTIFACT 4|ITEM_FUNCTIONAL_QUALITY_LEGENDARY 5
ITEM_DISPLAY_QUALITY_TRASH 0|ITEM_DISPLAY_QUALITY_NORMAL 1|ITEM_DISPLAY_QUALITY_MAGIC 2|ITEM_DISPLAY_QUALITY_ARCANE 3
ITEM_DISPLAY_QUALITY_ARTIFACT 4|ITEM_DISPLAY_QUALITY_LEGENDARY 5|ITEM_DISPLAY_QUALITY_MYTHIC_OVERRIDE 6
LINK_STYLE_DEFAULT 0|LINK_STYLE_BRACKETS 1
LFG_ROLE_INVALID 0|LFG_ROLE_DPS 1|LFG_ROLE_TANK 2|LFG_ROLE_HEAL 4
HOTBAR_CATEGORY_PRIMARY 0|HOTBAR_CATEGORY_BACKUP 1|HOTBAR_CATEGORY_OVERLOAD 2|HOTBAR_CATEGORY_WEREWOLF 8
PLAYER_STATUS_ONLINE 1|PLAYER_STATUS_AWAY 2|PLAYER_STATUS_DO_NOT_DISTURB 3|PLAYER_STATUS_OFFLINE 4
BUFF_EFFECT_TYPE_NOT_AN_EFFECT 0|BUFF_EFFECT_TYPE_BUFF 1|BUFF_EFFECT_TYPE_DEBUFF 2
EFFECT_RESULT_GAINED 1|EFFECT_RESULT_FADED 2|EFFECT_RESULT_UPDATED 3|EFFECT_RESULT_FULL_REFRESH 4|EFFECT_RESULT_TRANSFER 5
COMBAT_UNIT_TYPE_NONE 0|COMBAT_UNIT_TYPE_PLAYER 1|COMBAT_UNIT_TYPE_PLAYER_PET 2|COMBAT_UNIT_TYPE_GROUP 3
COMBAT_UNIT_TYPE_TARGET_DUMMY 4|COMBAT_UNIT_TYPE_OTHER 5
COMBAT_MECHANIC_FLAGS_MAGICKA 1|COMBAT_MECHANIC_FLAGS_WEREWOLF 2|COMBAT_MECHANIC_FLAGS_STAMINA 4
COMBAT_MECHANIC_FLAGS_ULTIMATE 8|COMBAT_MECHANIC_FLAGS_MOUNT_STAMINA 16|COMBAT_MECHANIC_FLAGS_HEALTH 32
ACTION_RESULT_DAMAGE 1|ACTION_RESULT_CRITICAL_DAMAGE 2|ACTION_RESULT_HEAL 16|ACTION_RESULT_CRITICAL_HEAL 32
ACTION_RESULT_POWER_ENERGIZE 128|ACTION_RESULT_BLOCKED_DAMAGE 2151|ACTION_RESULT_DODGED 2140|ACTION_RESULT_BEGIN 2200
ACTION_RESULT_INTERRUPT 2230|ACTION_RESULT_EFFECT_GAINED 2240|ACTION_RESULT_EFFECT_GAINED_DURATION 2245
ACTION_RESULT_EFFECT_FADED 2250|ACTION_RESULT_DIED 2260|ACTION_RESULT_DIED_XP 2262|ACTION_RESULT_DAMAGE_SHIELDED 2460
ACTION_RESULT_DOT_TICK 1073741825|ACTION_RESULT_DOT_TICK_CRITICAL 1073741826|ACTION_RESULT_HOT_TICK 1073741840
ACTION_RESULT_HOT_TICK_CRITICAL 1073741856
SET_ITEM_COLLECTION_NONE 0
NUM_ALLIANCES 3|NUM_LOCKPICK_CHAMBERS 5|ACTION_BAR_FIRST_NORMAL_SLOT_INDEX 2|ACTION_BAR_ULTIMATE_SLOT_INDEX 7|TRADE_NUM_SLOTS 5|ACTION_BAR_SLOTS_PER_PAGE 6
""".strip().split("\n"):
    for pair in line.split("|"):
        name, value = pair.split()
        VALUES[name] = int(value)


def slashes(path):
    """Paths go to the engine with forward slashes: Lua on Windows takes them, and the engine cuts paths at them."""
    return path.replace("\\", "/") if os.name == "nt" and path else path


def lua(s):
    return '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"').replace("\r", "").replace("\n", "\\n")


def find(path):
    """The game's lists do not care about capital letters, Linux does."""
    if os.path.exists(path):
        return path
    if os.name == "nt":     # Windows does not care about capital letters either: not there is not there
        return None
    base, parts = "/", path.strip("/").split("/")
    for p in parts:
        try:
            got = next((e for e in os.listdir(base) if e.lower() == p.lower()), None)
        except OSError:
            return None
        if not got:
            return None
        base = os.path.join(base, got)
    return base


# ---------------------------------------------------------------- window files
def element(e):
    attrs = ",".join("[%s]=%s" % (lua(k), lua(v)) for k, v in e.attrib.items())
    kids = ",".join(element(c) for c in e if isinstance(c.tag, str))
    text = (e.text or "").strip()
    return "{%s,{%s},{%s}%s}" % (lua(e.tag), attrs, kids, "," + lua(text) if text else "")


def window_file(path):
    """(Lua text, problem) of one .xml file."""
    s = open(path, encoding="utf-8-sig", errors="replace").read()
    s = re.sub(r"<GuiXml[^>]*>", "<GuiXml>", s, count=1)
    try:
        root = ET.fromstring(s.encode("utf-8"))
    except ET.ParseError as problem:
        return "return {}", str(problem)
    return "return %s" % element(root), None


# ---------------------------------------------------------------- lists of files
def file_list(folder, name=None):
    """What a manifest loads, in order, and its ## lines."""
    name = name or os.path.basename(folder.rstrip("/"))
    path = next((p for p in (os.path.join(folder, name + e) for e in (".addon", ".txt")) if os.path.isfile(p)), None)
    if not path:
        raise FileNotFoundError("no manifest in " + folder)
    files, head = [], {}
    for line in open(path, encoding="utf-8-sig", errors="replace").read().replace("\r", "").split("\n"):
        line = line.strip()
        m = re.match(r"##\s*(\w+):\s*(.*)", line)
        if m:
            head.setdefault(m[1], m[2].strip())
        elif line and line[0] not in ";#":
            # MEASURED (Dec 27, PC): the game's console voice chat is listed in its manifest but not loaded on a PC
            # (ZO_VoiceChat_Manager is nil there). PROBE: that this holds for every "Console" folder; the console
            # scenes file needs the voice chat, so it cannot load either.
            # Addons do the same: 11 of 109 installed addons list a console/ folder next to a PC/ one, some with two
            # whole copies of one file and no test of their own, and run clean in the game on a PC.
            if "console" in [part.lower() for part in line.replace("\\", "/").split("/")[:-1]]:
                continue
            files.append(line.replace("\\", "/"))
    return files, head


def expand(entry, lang):
    official = "jp" if lang == "ja" else lang
    entry = re.sub(r"\s*\[Platform.*\]$", "", entry)
    return (entry.replace("$(languageDirectory)", "esoui").replace("$(officialLanguage)", official)
            .replace("$(language)", lang).replace("$(APIVersion)", "101052"))


def convert(files, out):
    """Writes the window files among `files` as Lua; returns the list the engine loads: (kind, shown name, real path)."""
    todo = []
    os.makedirs(out, exist_ok=True)
    for shown, path in files:
        if path.lower().endswith(".lua"):   # a file named tab.Lua loads like tab.lua
            todo.append(("lua", shown, path))
        elif path.lower().endswith(".xml"):
            key = hashlib.md5((path + str(os.stat(path).st_mtime_ns)).encode()).hexdigest()[:16]
            to = os.path.join(out, key + ".lua")
            problem = None
            if not os.path.exists(to):
                text, problem = window_file(path)
                with open(to + ".%d" % os.getpid(), "w", encoding="utf-8") as f:
                    f.write(text)
                os.replace(to + ".%d" % os.getpid(), to)
            todo.append(("xml", shown, to))
            if problem:
                todo.append(("bad", shown + ": " + problem, ""))
    return todo


# ---------------------------------------------------------------- the documentation: functions, constants, events, methods
def kinds(s):
    out = []
    for m in re.finditer(r"(?:\*([^*]+)\*|(\[[^\]]+\]:nilable))\s*_([A-Za-z0-9_]+)_", s):
        t = m[1] or m[2]
        e = re.match(r"\[([^|\]]+)\|", t)
        out.append((("E:" + e[1]) if e else t.split(":")[0].strip()) + ("?" if ":nilable" in t else ""))
    return out


def words(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())


def by_text(enum, names, texts):
    """Values read from the game's texts: ITEMTYPE_FOOD is 4 because SI_ITEMTYPE4 is "Food"."""
    rows = texts.get(re.sub(r"[^A-Z]", "", enum.upper()), {})
    prefix = os.path.commonprefix(names)
    prefix = prefix[:prefix.rfind("_") + 1]
    seen, got = {}, {}
    for number, text in rows.items():
        seen.setdefault(words(text), []).append(number)
    for n in names:
        hits = seen.get(words(n[len(prefix):]), [])
        if len(hits) == 1:
            got[n] = hits[0]
    return got


def asserted():
    """Values the game's own code states: `assert(20 == BAG_MAX_VALUE)`, `internalassert(REWARD_TYPE_MAX_VALUE == 18, ...)`.
    The game would stop on such a line if the value were another, so it is evidence, not a guess. A name that two
    lines give two values is left out."""
    got, twice = {}, set()
    for _, p in game_files("en"):
        if not p.endswith(".lua"):
            continue
        text = open(p, encoding="utf-8", errors="replace").read()
        for a, b in re.findall(r"assert\(\s*([A-Z][A-Z0-9_]+|-?\d+)\s*==\s*([A-Z][A-Z0-9_]+|-?\d+)\s*[,)]", text):
            name, value = (a, b) if b.lstrip("-").isdigit() else (b, a)
            if not value.lstrip("-").isdigit() or name.lstrip("-").isdigit():
                continue
            if got.setdefault(name, int(value)) != int(value):
                twice.add(name)
    return {n: v for n, v in got.items() if n not in twice}


def documentation():
    """data for the engine, made once from the game's documentation."""
    lines = open(os.path.join(SOURCE, "ESOUIDocumentation.txt"), encoding="utf-8", errors="replace").read().split("\n")
    texts = {}
    strings = open(os.path.join(SOURCE, "esoui/ingamelocalization/localizegeneratedstrings.lua"), encoding="utf-8").read()
    for text, name, number in re.findall(r'^\s*"(.*)", -- SI_([A-Z_]+?)(\d+)\s*$', strings, re.M):
        texts.setdefault(name.replace("_", ""), {})[int(number)] = text
    section = sub = last = None
    api, methods, parents, events, enums, access = {}, {}, {}, {}, {}, {}
    handlers, layout = {}, {}
    for l in lines:
        if l.startswith("h2. "):
            section, last = l[4:].strip(), None
            continue
        if l.startswith(("h3. ", "h5. ")):
            sub, last = l[4:].strip(), None
            continue
        if section == "Object API" and "[" in l and not l.startswith("*"):
            for child in re.findall(r"\[(\w+)\|", l):
                parents[child] = sub
        if section == "UI XML Layout":
            m = re.match(r"^\* ScriptArguments: local (.*) = \.\.\.", l)
            if m:
                handlers[sub] = m[1]
            m = re.match(r"^\* \[(Child|Inherits): (\w+)\|", l)
            if m and sub:
                layout.setdefault(sub, []).append(m[2])
            continue
        m = re.match(r"^\* ([A-Za-z_]\w*)(.*)$", l)
        if m:
            name, rest = m.groups()
            if section == "Global Variables":
                enums.setdefault(sub, []).append(name)
            elif section in ("Game API", "VM Functions"):
                last = api[name] = {"a": kinds(re.sub(r"\*(private|protected)\*", "", rest)), "r": []}
                g = re.search(r"\*(private|protected)\*", rest)
                if g:
                    access[name] = g[1]
            elif section == "Object API":
                last = methods.setdefault(sub, {})[name] = {"a": kinds(re.sub(r"\*(private|protected[\w-]*)\*", "", rest)), "r": []}
            elif section == "Events":
                events[name] = kinds(rest)
            continue
        m = re.match(r"^\*\* _Returns:_ (.*)$", l)
        if m and last is not None:
            last["r"] = kinds(m[1])
    const = {}
    for enum, names in enums.items():
        known = {n: VALUES[n] for n in names if n in VALUES}
        for n, v in by_text(enum, names, texts).items():
            known.setdefault(n, v)
        ends = [n for n in names if re.search(r"_(ITERATION_BEGIN|MIN_VALUE|ITERATION_END|MAX_VALUE)$", n)]
        used, free = set(known.values()), 1
        for n in names:
            if n in known or n in ends:
                continue
            if re.search(r"_(NONE|INVALID)$", n) and 0 not in used:
                known[n] = 0
            else:
                while free in used:
                    free += 1
                known[n] = free
            used.add(known[n])
        for n in ends:
            real = [v for k, v in known.items() if k not in ends] or [0]
            if n.endswith("_ITERATION_BEGIN"):
                real = [v for k, v in known.items() if k not in ends and not re.search(r"_(NONE|INVALID)$", k)] or real
            known[n] = min(v for v in real) if re.search(r"(BEGIN|MIN_VALUE)$", n) else max(real)
        const.update(known)
        enums[enum] = sorted({v for k, v in known.items()})
    for n, v in VALUES.items():      # known values of names the documentation leaves out
        const.setdefault(n, v)
    const.update(asserted())         # what the game's own code states wins over every guess above
    return api, methods, parents, events, enums, const, access, handlers, layout


def write_documentation(path):
    api, methods, parents, events, enums, const, access, handlers, layout = documentation()
    arr = lambda a: "{%s}" % ",".join(lua(x) for x in a)
    part_file = "%s.%d.part" % (path, os.getpid())     # two runs at once each write their own
    with open(part_file, "w", encoding="utf-8") as f:
        f.write("local D={api={},methods={},parents={},events={},enums={},const={},access={},handlers={},layout={}}\n")

        def part(items, line, size=1500):
            items = sorted(items)
            for i in range(0, len(items), size):
                f.write("(function()\n%send)();\n" % "".join(line(*x) for x in items[i:i + size]))
        part(api.items(), lambda k, v: "D.api[%s]={a=%s,r=%s}\n" % (lua(k), arr(v["a"]), arr(v["r"])), 800)
        part(events.items(), lambda k, v: "D.events[%s]=%s\n" % (lua(k), arr(v)))
        part(const.items(), lambda k, v: "D.const[%s]=%d\n" % (lua(k), v))
        part(enums.items(), lambda k, v: "D.enums[%s]={%s}\n" % (lua(k), ",".join(map(str, v))))
        part(parents.items(), lambda k, v: "D.parents[%s]=%s\n" % (lua(k), lua(v)))
        part(handlers.items(), lambda k, v: "D.handlers[%s]=%s\n" % (lua(k), lua(v)))
        part(layout.items(), lambda k, v: "D.layout[%s]=%s\n" % (lua(k), arr(v)))
        part(access.items(), lambda k, v: "D.access[%s]=%s\n" % (lua(k), lua(v)))
        for kind, list_ in sorted(methods.items()):
            f.write("D.methods[%s]={}\n" % lua(kind))
            part(list_.items(), lambda k, v: "D.methods[%s][%s]={a=%s,r=%s}\n" % (lua(kind), lua(k), arr(v["a"]), arr(v["r"])), 800)
        # names the game's own code gives a value to: when one is nil, the engine lost it, not an addon
        names = set()
        for _, p in game_files("en"):
            if p.endswith(".lua"):
                names.update(re.findall(r"^\s*([A-Z][A-Z0-9_]{3,}) = ", open(p, encoding="utf-8", errors="replace").read(), re.M))
        f.write("D.gameNames={}\n")
        part([(n,) for n in names], lambda k: "D.gameNames[%s]=true\n" % lua(k))
        # every name in capitals the game's own files mention at all: a number of that name measured in the real game
        # is the game's; any other one was made by an addon that ran there, and must not exist before that addon loads
        words = set()
        for _, p in game_files("en"):
            if p.endswith((".lua", ".xml")):
                words.update(re.findall(r"\b[A-Z][A-Z0-9_]{3,}\b", open(p, encoding="utf-8", errors="replace").read()))
        # game functions the game's own code calls and neither its documentation nor its Lua has (the documentation
        # is a patch behind now and then): the real game has each of them
        called, made = set(), set()
        for _, p in game_files("en"):
            if p.endswith(".lua"):
                text = open(p, encoding="utf-8", errors="replace").read()
                called.update(re.findall(r"(?<![.:\w])((?:Get|Is|Has|Can|Does|Are|Should|Set|Request|Convert)[A-Z][A-Za-z0-9]+)\s*\(", text))
                made.update(re.findall(r"\b([A-Za-z_][A-Za-z0-9_]*)\s*=", text))
                made.update(re.findall(r"function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", text))
        f.write("D.gameCalls={}\n")
        part([(n,) for n in called - made - set(api)], lambda k: "D.gameCalls[%s]=true\n" % lua(k))
        f.write("D.gameWords={}\n")
        part([(n,) for n in words], lambda k: "D.gameWords[%s]=true\n" % lua(k))
        # names the game's own code uses as a table key ([NAME] = ...): nil there would be an error at once, so in the
        # real game each of them has a value, documented or not
        keys, local_ = set(), set()
        for _, p in game_files("en"):
            if p.endswith(".lua"):
                text = open(p, encoding="utf-8", errors="replace").read()
                keys.update(re.findall(r"\[([A-Z][A-Z0-9_]{3,})\]\s*=[^=]", text))
                local_.update(re.findall(r"\blocal\s+([A-Z][A-Z0-9_]{3,})\b", text))
        f.write("D.keyNames={}\n")
        part([(n,) for n in keys - names - local_ - set(const)], lambda k: "D.keyNames[#D.keyNames+1]=%s\n" % lua(k))
        # names the game's own window files give where a number belongs (maxInputCharacters="GIFT_NOTE_MAX_LENGTH") and
        # that neither the documentation nor the game's Lua defines: the real game has a value for each
        numbers = {}
        for _, p in game_files("en"):
            if p.endswith(".xml"):
                text = open(p, encoding="utf-8", errors="replace").read()
                for attr, n in re.findall(r'\b(maxInputCharacters|offsetX|offsetY|x|y|minX|minY|maxX|maxY|width|height)="([A-Z][A-Z0-9_]{3,})"', text):
                    if n not in const and n not in names and not n.startswith("ZO_"):
                        numbers[n] = attr
        f.write("D.xmlNames={}\n")
        part(numbers.items(), lambda k, v: "D.xmlNames[%s]=%s\n" % (lua(k), lua(v)))
        f.write("return D\n")
    os.replace(part_file, path)


# ---------------------------------------------------------------- all of it
def source():
    """The game's code on this machine; the commit it stands at."""
    if not os.path.isdir(os.path.join(SOURCE, "esoui")):
        raise SystemExit("The game's interface code is not on this machine. Get it once with:\n  GIT_LFS_SKIP_SMUDGE=1 "
                         "git clone --depth 1 %s %s" % (SOURCE_URL, SOURCE))
    note = os.path.join(SOURCE, "commit.txt")           # written when the code came as a zip, without git
    if os.path.isfile(note):
        return open(note).read().strip()
    try:
        return subprocess.run(["git", "-C", SOURCE, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    except FileNotFoundError:
        return "unknown"


def game_files(lang):
    out = []
    for part in PARTS:
        folder = os.path.join(SOURCE, "esoui", part)
        if part == "fontstrings":   # the game picks one of three by language
            kind = {"jp": "japanese", "zh": "simplifiedchinese"}.get(lang, "western")
            entries = ["EsoUI/FontStrings/%s/defaultfontstrings_%s.xml" % (kind, kind)]
        else:
            entries, _ = file_list(folder, part)
        for e in entries:
            shown = expand(e, lang)
            if shown.endswith(".str"):
                continue
            path = find(os.path.join(SOURCE, shown))
            if path:
                out.append((shown, path))
    return out


def same_file(folder, shown):
    """The path of a manifest's file. Windows, where the game runs, takes Lang/EN.lua for lang/en.lua, so the bench does too."""
    path = os.path.join(folder, shown)
    if os.path.isfile(path):
        return path
    at = folder
    for part in shown.split("/"):
        names = os.listdir(at) if os.path.isdir(at) else []
        hit = next((n for n in names if n.lower() == part.lower()), None)
        if hit is None:
            return path
        at = os.path.join(at, hit)
    return at


def addon_files(folder, lang):
    entries, head = file_list(folder)
    name, out, missing = os.path.basename(folder.rstrip("/")), [], []
    for e in entries:
        shown = expand(e, lang)
        path = same_file(folder, shown)
        if os.path.isfile(path):
            out.append((name + "/" + shown, path))
        elif "$(" not in e:
            missing.append(shown)   # a language file that does not exist is fine, as in the game
    return out, head, missing


def prepare(folders, lang):
    """The load list for the engine: the game, then the addons in order."""
    mark = source()
    data = os.path.join(CACHE, mark)
    os.makedirs(data, exist_ok=True)
    with open(os.path.abspath(__file__), "rb") as f:
        docs = os.path.join(data, "docs-%s.lua" % hashlib.md5(f.read()).hexdigest()[:8])
    if not os.path.exists(docs):
        write_documentation(docs)
    game = convert(game_files(lang), os.path.join(data, "windows"))
    addons = []
    for folder in folders:
        files, head, missing = addon_files(folder, lang)
        addons.append({"name": os.path.basename(folder.rstrip("/")), "head": head, "folder": folder, "missing": missing,
                       "files": convert(files, os.path.join(CACHE, "addons"))})
    return {"docs": docs, "game": game, "addons": addons}


def _lua():
    """bin/lua (built by bin/build.sh, takes the long files the game takes) or, without it, plain lua5.1."""
    own = os.path.join(HERE, "bin", "lua.exe" if os.name == "nt" else "lua")
    if not os.path.isfile(own):
        subprocess.run([sys.executable, os.path.join(HERE, "bin", "build.py")], check=False)
    return own if os.path.isfile(own) else "lua5.1"


def boot():
    """The engine's first file, written the way boot.lua finds its own folder from it."""
    return slashes(os.path.join(HERE, "engine", "boot.lua"))


LUA = _lua()


def ordered(folders):
    """Addon folders in the order the game loads them: what an addon depends on comes first."""
    heads = {}
    for f in folders:
        _, head = file_list(f)
        heads[os.path.basename(f.rstrip("/"))] = (f, head)
    done, out = set(), []

    def visit(name):
        if name in done or name not in heads:
            return
        done.add(name)
        f, head = heads[name]
        for key in ("DependsOn", "PCDependsOn", "OptionalDependsOn", "PCOptionalDependsOn"):
            for dep in head.get(key, "").split():
                visit(re.split(r"[<>=]", dep)[0])
        out.append(f)
    for name in sorted(heads):
        visit(name)
    return out


def plan(folders, lang, out, **more):
    folders = ordered(folders)
    """Writes the plan file the engine starts from; returns its path."""
    p = prepare(folders, lang)
    rows = lambda files: "{%s}" % ",".join("{%s,%s,%s}" % (lua(k), lua(a), lua(slashes(b))) for k, a, b in files)
    out = slashes(out)
    for key in ("script", "real", "settings"):
        if isinstance(more.get(key), str):
            more[key] = slashes(more[key])
    saved = more.pop("saved", None) or os.environ.get("BENCH_SAVED")   # a SavedVariables folder; none = a fresh install

    def one(a):
        head = ",".join("[%s]=%s" % (lua(k), lua(v)) for k, v in sorted(a["head"].items()))
        file = os.path.join(saved, a["name"] + ".lua") if saved else None
        return "{name=%s,folder=%s,head={%s},savedFile=%s,files=%s}" % (
            lua(a["name"]), lua(slashes(a["folder"])), head, lua(slashes(file)) if file and os.path.isfile(file) else "nil", rows(a["files"]))
    addons = ",".join(one(a) for a in p["addons"])
    extra = "".join(",%s=%s" % (k, lua(v) if isinstance(v, str) else str(v).lower()) for k, v in more.items())
    path = out + ".plan.lua"
    with open(path, "w", encoding="utf-8") as f:
        f.write("return {docs=%s,language=%s,out=%s,game=%s,addons={%s}%s}\n" % (lua(slashes(p["docs"])), lua(lang), lua(out), rows(p["game"]), addons, extra))
    return path


if __name__ == "__main__":
    import sys
    out = sys.argv[1]
    more = {"script": os.path.abspath(os.environ["BENCH_SCRIPT"])} if os.environ.get("BENCH_SCRIPT") else {}   # a journey instead of the plain login
    for pair in os.environ.get("BENCH_PLAN", "").split():      # plan values a journey or the world reads: "guilds=0 bags=0"
        key, _, value = pair.partition("=")
        more[key] = value
    path = plan(sys.argv[3:], sys.argv[2], out, **more)
    raise SystemExit(subprocess.run([LUA, boot(), path]).returncode)
