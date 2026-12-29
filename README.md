# Fury's Addon Test Bench

*Tools for Elder Scrolls Online addon authors, also for those who write their code with an AI assistant.*

**These checks are my own picks for good addon code.** They are not made, approved or endorsed by ESOUI, its moderators or ZeniMax. A clean list doesn't mean an addon will be accepted anywhere.

It has three parts. Each works without the others.

| Part | What it does | Where |
| --- | --- | --- |
| **The file checker** | A Windows program that reads an addon's files and lists what to fix, with the file, the line and the reason, in three levels: **Must fix**, **Should fix** and **Tidy**. It only reads files and never goes online. | [AddonChecker/](AddonChecker/README.md) |
| **The in-game addon** | Shows the checker's list in game, catches the errors addons throw, records which addon and which function uses the time, times each addon's load, and notes freezes and how a session ended. | [FurysAddonTestBench/](FurysAddonTestBench/) |
| **The bench** | Runs addons on the game's own interface code with no game running. | [bench/](bench/README.md) |

**Copy fix list** gives everything the first two found as plain text, for you or an AI assistant.

**AI disclosure:** This code was written with the assistance of AI, working from my designs and direction. I test every release before it goes up, and I maintain it.

## Your first five minutes

1. Get **Fury's Tools** for Windows from [toolset.furyous.me](https://toolset.furyous.me/windows-tools/), one program for all of Fury's Windows tools, and open **Addon Test Bench** in it.
2. It finds your AddOns folder by itself. Tick the addons to check and press **Check**.
3. Read the list, or press **Copy fix list** and paste it into your AI assistant.
4. To see the list in game too, install the in-game addon (below), then press **Read new results** in its window.

## The in-game addon

Get it on [ESOUI](https://www.esoui.com/downloads/info5329-FurysAddonTestBench.html) (an alpha version), or in Minion: search for Fury's Addon Test Bench. The same files are here in [`FurysAddonTestBench/`](FurysAddonTestBench/). It needs [LibFury](https://www.esoui.com/downloads/info5161-LibFury.html), which needs LibAsync, and LibAddonMenu-2.0: in Minion, search for LibFury, LibAsync and LibAddonMenu. Type `/fbench` to open it.

Nothing in it runs until you turn it on, and what is on turns off again by itself after 7 days. With every switch off it does no work while you play, and it makes no windows until you open one.

- **Overview:** the page the window opens on the first time. It lists every view with what it does, and a click opens that view. After that the window opens on the view you used last; the **View** drop-down switches between them.
- **Code results:** the addon itself reads and checks no code; this view shows the list that Fury's Tools wrote, with its explanations in English. Press **Read new results**: the UI reloads and the list shows every finding of the file checker, Must fix first. Click a row to see the code line, why it matters and how to fix it. Filter by addon, level and rule, or search. **Copy fix list** gives the rows shown as text in English, followed by what was seen in game for the same addons.
- **What is measured:** the switches for what only the game can see while you play. What is on turns off again by itself after 7 days (or 1 day, 30 days, never), and a small pop-up at login says what still runs. **Set up for** turns on the right ones for a **Release measurement**, **Optimizing** or a **Bug hunt**.
- **Errors:** every error an addon throws, with the addon and the line it came from, kept until you clear them. **Copy errors** gives them as text, without account or character names.
- **Performance:** press **Record** and play as you normally do. It shows which addon and which function used the time. The game runs at about half speed while it records. **Record a reload** reloads the UI first, times each addon's load and records once you are back in the world. A slow function shows what Code results lists for its lines.
- **Load times:** how long each addon takes to load, timed at the next reload or login. Then this measure turns itself off.
- **Freezes and crashes:** **Freezes** notes each time the game hangs for a second or more, and connection stalls in a fight. **Session record** keeps one line a minute and the last things that happened, so after a crash you can see what happened last and whether it was a crash, a timeout or a kick.
- **Commands:** `/fbench` opens or closes the window, `/fbench start` its **Start here** guide, `/fbench record` records now (add a number of seconds if you like), `/fbench stop` stops early, `/fbench reload` does Record a reload, and `/fbench off` turns everything off at once. `/furybench` does the same.
- **Keys:** press Esc, click **Controls**, then **Fury's Addons**. Under **Fury's Addon Test Bench** there are keys to open or close the window and to record or stop recording. They start unbound.
- **Languages:** English, Deutsch, Français, Español, Русский, 日本語 and 简体中文, following your game client. The fix list is always English.

Turn Fury's Addon Test Bench off in the game's addon list when you are done.

### Coming from Fury's Quality of Life

This addon used to come inside Fury's Quality of Life, as Fury's QoL Addon Toolset.

- Your settings, recordings, errors, freezes and sessions are copied over the first time both are on, or the first time this one runs next to the leftover folder `FurysQualityOfLifeChecker`.
- While the old one is still on, this one waits: two of them can't measure at once. Type `/fbench` and it offers to turn the old one off and reload.
- `/fchecker` and `/furychecker` keep working.
- The old helper, `FurysAddonChecker.exe`, writes its results into the old folder. This addon reads them from there while that folder is installed and ticked. The new helper writes for both.

## The bench

See [bench/README.md](bench/README.md).

## What none of it can see

The checker reads code, it does not run it. A clean list is no promise that an addon works, that it is fast, or that it passes any site's review. Try every addon in game.

## What is in this repository

| Folder | What it is |
| --- | --- |
| `FurysAddonTestBench/` | The in-game addon. |
| `AddonChecker/` | The file checker's checks, rules, game name lists, tests and script version. |
| `AddonCheckerExe/` | The file checker's Windows program. The built .exe is in `downloads/`. |
| `tools/` | Scripts that build the game name lists and the in-game addon's language files. |
| `bench/` | The bench. |

## License

PolyForm Noncommercial 1.0.0, see [LICENSE](LICENSE). Free to use and share; selling it needs a separate license from the author.
