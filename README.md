![Fury's Addon Test Bench](docs/images/banner2.png)

# Fury's Addon Test Bench

**Website:** guides and what's new. [toolset.furyous.me](https://toolset.furyous.me/addons/testbench.html)

**AI disclosure:** This addon's code was written with the assistance of AI, working from my designs and direction. I test every release in game on my own characters before it goes up, and I maintain it.

<!-- md-only -->
**See what your addon does while it runs.**
<!-- /md-only -->

Your addon works on your screen. Does it throw errors on someone else's? Which of its functions uses the time? How long does it take to load? The Test Bench measures addons while you play and shows you. It is for people who write Elder Scrolls Online addons, also for those who write their code with an AI assistant. If you only play, you don't need it.

**Alpha:** this is an early version for addon authors who want to try it and tell me where it is wrong. Anything that looks wrong to you is a bug in this addon: please report it.

## What you need

You need three small libraries. They are free, and the addon won't load without them. In Minion, search for each one and install it.

- [LibFury](https://www.esoui.com/downloads/info5161-LibFury.html) (2026.12.25.05 or newer). It holds the look, pop-ups and settings windows that all Fury addons share.
- [LibAsync](https://www.esoui.com/downloads/info2125-LibAsync.html) (3.1.6 or newer). LibFury needs it.
- [LibAddonMenu-2.0](https://www.esoui.com/downloads/info7-LibAddonMenu.html) (version 43 or newer). It makes the page under Settings > Addons.

The addon is made for keyboard and mouse. It is not built or tested for gamepad mode.

## Your first five minutes

1. Install the addon and the three libraries, then log in.
2. Type `/fbench` in chat and press Enter. The window opens on an **Overview** that lists every view with what it does. A click opens that view.
3. Open **What is measured** and turn on what you need, or pick one of the buttons under **Set up for**: **Release measurement**, **Optimizing** or **Bug hunt**.
4. Play the way your users will. Then open **Errors**, **Performance** or **Load times** and read what was seen.
5. Press **Copy fix list** and paste it into your notes or your AI assistant.

Nothing in it runs until you turn it on. Installing it changes nothing about how your game runs.

## The Start here guide

**Start here** in the window's title bar, or `/fbench start`, opens a short guide in three parts: measuring in game, Code results, and what the Test Bench cannot see.

## What is measured

The switches for what only the game can see while you play.

- Nothing here runs unless you turn it on.
- What is on turns off again by itself after 7 days. You can pick 1 day, 30 days or never.
- A small pop-up at login says what still runs.
- **Set up for** turns on the right switches for a **Release measurement**, **Optimizing** or a **Bug hunt**.
- `/fbench off` turns everything off at once.

## Errors

Every error an addon throws, with the addon and the line it came from, kept until you clear them. **Copy errors** gives them as text, without account or character names.

## Performance

Press **Record** and play as you normally do. It shows which addon and which function used the time.

- The game runs at about half speed while it records.
- **Record a reload** reloads the UI first, times each addon's load, and records once you are back in the world.
- **Compare with** puts two recordings side by side, so you can see whether a change helped.

## Load times

How long each addon takes to load, timed at the next reload or login. Then this measure turns itself off.

## Freezes and crashes

- **Freezes** notes each time the game hangs for a second or more, and connection stalls in a fight.
- **Session record** keeps one line a minute and the last things that happened. After a crash you can see what happened last, and whether it was a crash, a timeout or a kick.

## Code results

The addon itself reads and checks no code. This view shows the list that the file checker in **Fury's Tools** wrote, with its explanations in English.

1. Get **Fury's Tools** for Windows from [toolset.furyous.me](https://toolset.furyous.me/windows-tools/), one program for all of Fury's Windows tools, and open **Addon Test Bench** in it.
2. It finds your AddOns folder by itself. Tick the addons to check and press **Check**.
3. In game, press **Read new results**. The UI reloads and the list shows every finding, **Must fix** first, then **Should fix** and **Tidy**.
4. Click a row to see the code line, why it matters and how to fix it. Filter by addon, level and rule, or search.

Without results the view stays empty. The last results stay through an update of the addon, until newer ones are read.

**These checks are my own picks for good addon code.** They are not made, approved or endorsed by ESOUI, its moderators or ZeniMax. A clean list doesn't mean an addon will be accepted anywhere. The checks, their rules and how to add your own are in [AddonChecker/](AddonChecker/README.md).

## Copy fix list

One button gives what was seen as plain text, for you or an AI assistant: the errors, the slow functions, the load times, and the Code results rows shown. It leaves account and character names out. The fix list is always English.

## What it costs

Nothing in it runs until you turn it on, and what is on turns off again by itself. With every switch off it does no work while you play, and it makes no windows until you open one. The game runs at about half speed while Performance records. Turn the addon off in the game's addon list when you are done.

## What it cannot see

The measures only see what ran while they were on. Nothing found is no promise that an addon works: use it the way your users will. The file checker reads code, it does not run it: a clean list is no promise that an addon works, that it is fast, or that it passes any site's review.

## Commands and keys

- `/fbench` open or close the window
- `/fbench start` the Start here guide
- `/fbench record` record now (add a number of seconds if you like)
- `/fbench stop` stop a recording early
- `/fbench reload` reload the UI, time each addon's load, then record
- `/fbench off` turn everything off at once

`/furybench` does the same.

**Keys:** press Esc, click **Controls**, then click **Fury's Addons**. Under **Fury's Addon Test Bench** there is a key for the window and one to record or stop recording. They start with no key.

## Questions

**I only play. Do I need it?** No. It is for people who write or fix addons.

**Does it slow my game down?** Not while every switch is off. Only a Performance recording is heavy: the game runs at about half speed while it records.

**Does it read or check my code?** No. The addon only measures what runs in game.

**Which language is it in?** English, Deutsch, Français, Español, Русский, 日本語 and 简体中文, following your game client. The fix list is always English.

**Where are its settings?** In its window, on the view each one belongs to. The page under Settings > Addons only points there.

## Coming from Fury's Quality of Life

This addon used to come inside Fury's Quality of Life, as Fury's QoL Addon Toolset.

- Your settings, recordings, errors, freezes and sessions are copied over the first time both are on, or the first time this one runs next to the leftover folder `FurysQualityOfLifeChecker`.
- While the old one is still on, this one waits: two of them can't measure at once. Type `/fbench` and it offers to turn the old one off and reload.
- `/fchecker` and `/furychecker` keep working.

<!-- md-only -->
## Downloads

[ESOUI](https://www.esoui.com/downloads/info5329-FurysAddonTestBench.html) or Minion (an alpha version). To install by hand, copy the `FurysAddonTestBench` folder to `Documents/Elder Scrolls Online/live/AddOns/`.

## What is in this repository

| Folder | What it is |
| --- | --- |
| `FurysAddonTestBench/` | The in-game addon. |
| `AddonChecker/` | The file checker's checks, rules, game name lists, tests and script version. See [AddonChecker/README.md](AddonChecker/README.md). |
| `AddonCheckerExe/` | The file checker's window. |
| `FurysTools/` | Fury's Tools, the Windows program that holds the file checker and Fury's other Windows tools. The built program is in `downloads/`. |
| `bench/` | The bench: runs addons on the game's own interface code with no game running. See [bench/README.md](bench/README.md). |
| `tools/` | Scripts that build the game name lists and the in-game addon's language files. |

<!-- /md-only -->
## More from Fury

- [Fury's Account Sync](https://www.esoui.com/downloads/info5106.html): make your other accounts on this PC match your main one: settings, keybinds, addon settings and builds.
- [Fury's Armory Toolset](https://www.esoui.com/downloads/info5236-FurysArmory.html): more builds than the armory has slots: unlimited variations of skills, bars, attributes, gear and champion points, loaded with a step-by-step checklist.
- [Fury's Character Toolset](https://www.esoui.com/downloads/info5078.html): every character on one board: skill lines, crafting, research, daily writs, wallet and gear.
- [Fury's Command Center](https://www.esoui.com/downloads/info5131.html): a small strip of live counts from all your Fury addons (applications, bank alerts, writs, bag space and more), and one window with a card for each.
- [Fury's DPS Toolset](https://www.esoui.com/downloads/info5271-FurysDPSToolset.html) (beta): for damage dealers: a rotation bar that shows your next skill, a replay of your rotation after each fight, and two sheets that say what to fix first.
- [Fury's Guild Toolset](https://www.esoui.com/downloads/info5063.html): an officer's toolkit: bank alerts, member and inactivity reports, trader week totals, raffles, event sign-ups and recruiting.
- [Fury's Healer Toolset](https://www.esoui.com/downloads/info5265.html) (beta): for healers: group buffs at a glance, alerts for what the group needs, and a breakdown of every fight and death.
- [Fury's Inventory Toolset](https://www.esoui.com/downloads/info5099.html): every item you own in one list, across all your characters, the bank and your houses, with export to Excel.
- [Fury's Quality of Life](https://www.esoui.com/downloads/info5115.html): one addon full of small helpers: chores done for you, alerts in time, fewer pop-ups, bars and windows of your own, and a chat with a memory.
- [Fury's Tank Toolset](https://www.esoui.com/downloads/info5134-FurysTankTools.html): for tanks: a warning when your target isn't taunted, a taunt list with timers, a meter, your mitigation against the caps, and a full breakdown of every fight you save.

All free on ESOUI and in Minion.

<!-- md-only -->
## License

Free to use and share for noncommercial purposes under the PolyForm Noncommercial License 1.0.0 (see [LICENSE](LICENSE)). Selling it, or any other commercial use, needs a separate license from the author.

Bug reports and ideas are welcome in the issues here.
<!-- /md-only -->

## Disclaimer

This Add-on is not created by, affiliated with or sponsored by ZeniMax Media Inc. or its affiliates. The Elder Scrolls® and related logos are registered trademarks or trademarks of ZeniMax Media Inc. in the United States and/or other countries. All rights reserved.
