# The bench: addons run with no game

Runs the game's own interface code, the real libraries and the addons on a small engine that stands in for the part of
the game written in C. Then it plays: logs in, fights made-up fights with known numbers, and says what went wrong.

What a run proves: the addons' own code ran without an error on the game's own interface code, and a journey's numbers
came out as the journey's author worked them out by hand. What it can't prove: anything the stand-in for the C part
answers differently from the real game. Every such assumption is marked `PROBE:` in the code, and the calls that only
got a default answer are listed with every run. Where the game itself was asked (a small test addon ran its questions
once in the real game, version 12.1.7), the code says `MEASURED:` and the list is below. Nothing here replaces a test
in the game for the parts that were not compared.

## Quick start: test one addon

    python3 testbench.py <the addon's folder>

It needs Python 3 and, for the first run, a C compiler (git is used when it is there). The first run fetches
the game's interface code from its public home (github.com/esoui/esoui) and builds the Lua it runs on. Then it logs in
with the addon, uses every control on its settings pages, types its chat commands, clicks through every window that
comes up, and prints what it found in plain words, with a report page to open (testbench-report.html).

- The libraries the addon needs are looked for next to the addon and in the game's AddOns folder, if this machine has
  one. `--addons <folder>` names another place. What is missing is named, and nothing runs until it is there.
- What is found in a library that was only loaded along is not counted, with one exception: an error inside a library
  on a call from the tested addon counts for the tested addon, and the line says "in <library>, called by <addon>".
- `--lang all` runs all seven game languages, `--saved <SavedVariables folder>` starts with saved data instead of a
  fresh install, `--only login,settings` picks steps, `--all` also lists what the bench itself could not follow,
  `--minutes 10` gives one step longer than the usual 5 before the bench stops it, `--open` opens the report page
  when the run is over. With no folder given it lists the addons in the game's AddOns folder and asks which one.
- In the windows it also names a text that does not fit its room, a text button with no text, and a drop-down or
  menu whose lines are empty. A loop that never ends is stopped and named with its line. Under Login it names an
  addon that writes into the chat window while it loads or in the first ten seconds after.
- The exit code is 0 when nothing was found, 1 when something was, 2 when it could not start.
- "Not fully tested" on a step means the bench does not know enough of the game for that part. It is the bench's
  limit, never counted against the addon.

Try it on the two small addons in `sample/`: `HelloBench` comes out clean, `BrokenBench` is the same addon with one
misspelled name, and the run names the file and line. `HelloBench` is also a fair start for an addon of your own.

On Windows the first run needs a C compiler too (gcc from MinGW-w64). `bin/build.py` does the building on every
system: Python and a compiler, no make.

### The Windows package: nothing to install

`python3 package.py <output folder>` makes `FurysAddonTestBench-NoGame.zip` (about 9 MB): the bench, `bin\lua.exe`
already built and a small Python of its own. Whoever gets it unpacks it and double-clicks `Test an addon.cmd`, or
drops an addon's folder on that file. No Python, no compiler and no git are needed, and nothing is installed. The
game's interface code is still not in the package: the first run fetches it as one download into the package's own
folder. Making the package needs a MinGW-w64 compiler. It was tried under Wine on Linux, where it gives the same
answers as the bench itself; on a real Windows it is not tried yet.

## Parts

- `engine/`  windows, layout, texts, timers, events, saved data, the loader. Knows no addon.
- `world/`   what the game's calls answer: the client's settings, installed addons, units and fights.
- `play/`    journeys, checks, and what is known about Fury's addons (`house.lua`, `roles.lua`).
- The test addon for the real game (FurysTestBenchProbe) is kept outside this repository for now.
- `bin/`     `build.sh` builds the Lua the bench runs on (see `bin/README.md`).
- `game.py`  reads the game's documentation, converts window files, writes the plan a run starts from.

The game's code is NOT in here and must never be copied here: `git clone https://github.com/esoui/esoui` next to it
(game.py looks where ESOUI_SOURCE points, ~/esoui/esoui if it is not set). Converted files go to /tmp/fury-bench.

## Running

    ./all.sh <report.lua> [language]                 every library and Fury addon, a login
    python3 game.py <report.lua> <lang> <folders>     the same for any addon folders (load order is worked out)
    python3 play/fights/run.py play/fights/<journey>.lua <report.lua> [role=tank|healer|dps]
    bin/lua play/fights/result.lua <report.lua>       checks passed and failed, findings
    BENCH_SCRIPT=play/settings_open.lua ./all.sh <report.lua>    opens every addon settings page
    BENCH_SCRIPT=play/settings_click.lua ./all.sh <report.lua>   and uses every control on it once
    BENCH_SCRIPT=play/windows.lua ./all.sh <report.lua>          types every addon chat command, clicks through every window that comes up
    play/fights/all.sh                                every fight journey, one line each
    ./night.sh [folder]                               everything above in all 7 languages; <folder>/summary.txt, exit code 1 on any error
    bin/lua play/show.lua <report.lua> 40 error       findings of one kind
    bin/lua play/gaps.lua <report.lua>                the bench's own gaps with their call stacks

Options (environment):

- `BENCH_SCRIPT=<journey.lua>`             what all.sh and game.py run after the plan is made (none = a plain login)
- `BENCH_SAVED=<SavedVariables folder>`   start with saved data (none = a fresh install)
- `BENCH_SETTINGS=<UserSettings.txt>`     a real client's settings
- `BENCH_REAL=<SavedVariables/FurysTestBenchProbe.lua>`  the test addon's answers from a real game: the real numbers of
  the constants and events, the width of every letter and the line height in 166 fonts, the screen size and interface
  scale, the player's time zone. Without it those are guesses and the rest of the measured rules still hold.
- `BENCH_LIBS=<folder>`                   where the libraries are (a copy of the game's AddOns folder will do)
- `BENCH_FURY=<folder>`                   where the clones of Fury's addon repositories are
- A `local.sh` beside `all.sh` can set these for one machine; it is not kept in the repository.

Skills: a journey makes its own up (`F.ability`). Real skill data is read from `<cache>/skills/skills.lua` when that file
exists; nothing fills it yet. A skill the world does not know answers "" and is on the blind list.

## Kinds of finding

- `error`   a Lua error a player would see, in an addon
- `misuse`  the game would refuse or ignore what the addon did
- `fail`    a journey expected something else
- `look`    for a person to judge
- `known`   an error that is meant to happen (named in play/house.lua)
- `setup`   an addon was not loaded because something it depends on is missing
- `engine`  the bench itself could not follow. Never the addon's fault.

Besides these every run lists the calls the world answered with a plain default (`blind`) and the capital-letter names
that nothing defines (`unknown`).

## Rules of the game learned so far (each one was a failure first)

- `EVENT_MANAGER:RegisterForUpdate` has a 4th value: run once. The game's `zo_callLater` uses it.
- `CreateControlFromVirtual(nil, ...)` is allowed; the control has no name (LibAddonMenu does it).
- `internalassert` answers its first value; the game's code branches on it.
- `tostring` of a table is "table: " and 16 digits with no "0x"; libraries cut ids out of it.
- The game has constants its documentation leaves out (ACTION_RESULT_BEGIN, ACTION_RESULT_EFFECT_GAINED, ..._FADED,
  length limits used in window files). The test addon lists them all.
- A file may hold more than 200 local variables (LibCombat.lua): the game's Lua has a higher limit than plain Lua 5.1.
- An addon whose DependsOn or PCDependsOn is missing is not loaded at all.
- A window file may give an offset as a Lua expression, a size in percent, an anchor to a control made later.
- The game's own window files hold typing mistakes (point="TOPELEFT", three anchors on one control); the game ignores
  them, so the bench must too. They are findings of kind `game`, not `engine`.
- Every `<Font name="X">` is a global object X with `GetFontInfo()` (file, size, effects); the game's chat reads it.
- The game's own asserts state values the documentation leaves out (`assert(20 == BAG_MAX_VALUE)`); game.py reads them.
- A window file may name a number the game's Lua only sets in a later file (keyboard loot window): read as 0. PROBE.
- A window file may give an anchor's offset in percent (offsetX="94.425%"): a share of the anchor target's size. PROBE.
- A `<AnimationTimeline>` inside `<Animations>` is a timeline within the timeline (`GetAnimationTimeline(1)`).
- `override="true" inherits="T"` on a part that exists runs T's OnInitialized on it (a combo box is made that way).
- `ApplyTemplateToControl(nil, ...)` does nothing: the game's battleground score does it at every login. PROBE.
- `X_ITERATION_BEGIN` starts after X_NONE / X_INVALID (the battleground score counts teams from it into a list). PROBE.
- `EVENT_ADD_ONS_LOADED` comes once after the last addon; the game's HUD loads its saved places on it.
- `IsPlayerActivated()` is true from EVENT_PLAYER_ACTIVATED on; the game's menu waits for it before it shows.
- A control has `OnShow` / `OnHide` beside OnEffectivelyShown / -Hidden; the game's menu builds its list in OnShow.
- `SetText` inside an edit box's own OnTextChanged runs the handler again (LibAddonMenu's slider guards against it).

## Measured in the game (Dec 27, 2026, version 12.1.7, PC)

Each of these was a guess of the bench first, and most of the guesses were wrong.

- `SetAnchor` on a point the control already has an anchor on replaces that anchor. Only an anchor on a third, new
  point is dropped. A window file's own anchors replace the inherited ones.
- No anchor at all: the control sits at the screen's corner. Two anchors stretch a control only between opposite
  edges; otherwise it keeps its size and the second anchor places it.
- Scale multiplies the control's own size and its children's sizes and offsets.
- Fitting to children: the box around the visible children plus padding, and only a frame later (0 at once).
- A part anchored to a part that comes later in the file is anchored to its parent instead.
- `GetAlpha` answers the inherited value. Only buttons take the mouse when nothing is said. An empty label is 0 high.
- A slider's `SetMinMax` pulls its value into range and tells `OnValueChanged`; a bar's value stops at its maximum.
- 50 methods of the documentation do not exist (`engine/measured.lua`), nor do 25 functions that are window manager
  methods only. `loadstring`, `gcinfo`, `table.setn`, `io`, `require` are nil; `print`, `newproxy`, `LoadString` exist.
- `%f` in a pattern is read as the letter f. `"|n"` is no line break in a label. A lone `|` and a tab take no room.
- `GetStringWidth` answers in screen pixels, `GetTextWidth` in interface units; of a wrapped text it is the widest line.
- An addon that so much as reads the name of a private or protected function gets "Attempt to access a private
  function ... from insecure code". `CopyToClipboard` is private.
- `RegisterForEvent` under a name that already has that event answers false; the first function stays.
- `os.date` and `os.time{...}` go by the player's time zone.
- The console voice chat files are in the game's file list but not loaded on a PC.
- `zo_strformat`: the forms of `<<1>>` that were asked (plural m, he/she/it, C, G, N, R, r, p, i, X, t).

Measured on Dec 28, 2026, same version:

- Load order: the game runs the files of every addon first, in load order, and only then says `EVENT_ADD_ON_LOADED`,
  once for each of its own nine parts and once for each addon, in that order. An addon whose first file listens hears
  the game's parts and every library before it hears itself.
- A file that starts with a byte order mark runs like any other.
- `RegisterForEvent` with no name, with an empty name or with an event that is nil raises no error: it answers true,
  false and true. The bench tells each as "refused by the game"; what such a registration then does is not measured.
- A label that may use two lines and ends a cut text in "..." uses both lines, uses one when its height is set for
  one, and `WasTruncated` is true whenever the text needs more lines than it may use.
- Maps: the list has 52 maps; map id 1 is Glenumbra; an id no map has answers an empty name and zone index 1, which is
  zone id 2. The ids and names of the other maps are not read from the game: they answer as "no such map", and the
  list answers stand-in names.
- `utf8` exists in the game with five names (`charpattern`, `codepoint`, `codes`, `len`, `offset`).

Not settled: which function runs after `RegisterForUpdate` twice under one name (one measurement with interval 0: both
calls answered false and the newer function ran); `error()` adds a stack trace to its text in the game and not here;
texts with accents are within about 3% of the game's width, not exact.

## Group sharing in two runs

One run is one player. `play/fights/share.lua part=send data=<file>` plays a healer whose addons share with the group
and writes down what they handed the game (`world/groupdata.lua`); `part=read data=<file>` plays the tank in the same
fight, and the healer in the group "sends" exactly that at the same moments. It shows both ends agree to the number.
It does not show that the game delivers the data, or how often it lets an addon send (PROBE).

## Guilds

`world/guilds.lua` gives the player two made-up guilds (40 and 12 members, four ranks; guildmaster in one, plain
member in the other); the plan value `guilds=0` logs in with none. `W.guildLeave`, `W.guildJoin` and `W.guildRank`
change the roster and send the game's event. `play/guild_member_leaves.lua` is the first journey on it.

## Bags

`world/bags.lua` puts 12 made-up stacks in the backpack and 6 in the bank (item ids from 990001 up); the plan value
`bags=0` logs in with empty bags. A link of an item the bench does not know answers its id and nothing else, and is
counted. `play/bags_find.lua` is the first journey on it. Worn gear and sets: `W.set`, `W.item`, `W.wear` (used by
`play/fights/spell_power_cure.lua`); nothing is worn at login. Plan values go in with `BENCH_PLAN="bags=0 guilds=0"`.

## How much do the fights really check?

`python3 mutate.py <addon folder> <file> <how many> <journey>...` plants one small bug at a time in a copy of an addon
file and runs the journeys on it. A planted bug no check notices shows a line no right answer covers yet. First
counts: 18 of 30 in LibFury's charges code (crux, whip), 11 of 20 in its group sharing code (share: three roles, a returning sender, the drawn rows). Some planted
"bugs" change nothing a player could see, so 100% is not the goal; the survivors are the to-do list.

## Mail

`world/mail.lua`: an outbox (6 items, gold or COD), `SendMail` takes the items out of the bags and notes the mail in
`W.mail.sent`; `W.mailArrives{...}` puts a mail in the inbox. Every named mail goes through at once (PROBE).
`play/mail_send.lua` checks it. Not here: guild mail, returned mail, paying a COD.

## Guild history, and logging in again

`world/history.lua` keeps made-up history for a guild (joins, leaves, bank gold and items, sales), newest first, the
way the game keeps it on the player's machine. The real history library runs on it unchanged: it asks for history,
gets its answer half a second later, links up and hands the events to the addon.

`E.saved.write(folder)` is a logout: it writes what every addon saved, in the game's form. A second run started with
`BENCH_SAVED=<that folder>` is the same player logging in again. `play/guild_history.lua` uses it for three logins:

    BENCH_PLAN="part=setup keep=/tmp/gh" BENCH_SCRIPT=play/guild_history.lua ./all.sh /tmp/h1.lua
    BENCH_SAVED=/tmp/gh BENCH_PLAN="part=read keep=/tmp/gh" BENCH_SCRIPT=play/guild_history.lua ./all.sh /tmp/h2.lua
    BENCH_SAVED=/tmp/gh BENCH_PLAN="part=again keep=/tmp/gh" BENCH_SCRIPT=play/guild_history.lua ./all.sh /tmp/h3.lua

The six events arrive while the player is logged in, as in the game, where history only ever comes in with an
"updated" message. (History that is simply there at login, with no message, is a state the real game does not have:
the library then waits for a message that never comes.) Six known events must be in the addon's log after the second login; after the third, the same six from the saved
data, none twice, plus one new one. Two planted bugs were tried: one that only shows after a reload (two saved fields
swapped) fails the third login, one that drops the guard against counting an event twice fails the third as well.

`play/guild_trader_week.lua` (two logins) gives the guild a week of store sales, bank gold and bids for a trader and
checks the week's totals against sums worked out by hand: sales, tax, each seller's line, which bid won and what the
trader cost. Bids count for the week after they were placed; a planted bug that drops that rule fails eight checks.

What it does not show: how the real game hands history out (in pieces, with waiting, with gaps, with events held
back). Here everything is already there in one stretch. A pass means "given these events, the log is right".

## What is not built yet

Skill lines and passives, scribed skills, enchants and traits, the craft bag, guild mail, the guild store and guild bank, history that arrives in pieces or with gaps, the
map, houses; dragging and mouse reach
(clicks call a control's handlers); fights from recordings.
