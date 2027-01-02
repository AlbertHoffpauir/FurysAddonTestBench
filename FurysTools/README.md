# Fury's Tools: every Windows tool in one program

The source of `FurysTools.exe`, one place on your PC for the Windows tools that go with Fury's addons. **This is a
test build.** Inside so far: Account Sync, the Addon Test Bench, the Character Toolset board, Excel export and
Auto Export, Chat and events, the Guild Toolset Calendar Helper, and the Inventory Toolset Excel export.

- Nothing is on until you turn it on, and you can turn it off again.
- **Set it up** copies the program to `%LOCALAPPDATA%\Programs\Fury's Tools`, where Windows keeps your own programs
  (no administrator needed), adds it to your Start menu, offers a desktop shortcut and starts the copy there.
- Everything it keeps for you is in one folder, the same for everyone: `Documents\Elder Scrolls Online\Fury's Tools`.
  - `Settings`: your choices (`choices.json`, `chat-and-events.json`), your Test Bench rules (`my-rules.json`), Account Sync's choices,
    and where the tools window and the Chat and events page were and how big (`windows.json`), so they open the same way next time.
  - `Exports`: `ESO Characters <date>.csv`, `ESO Inventory <date>.csv`, the character board, the no-game test's report.
  - `Backups`: Account Sync's backups of the game's SavedVariables, and the weekly copies of the chat and events file.
  - `Chat and events`: `Chat and events.txt`, and `where-it-stopped.txt` beside it (how far the reading got).
  - The logs (`log.txt`, `account-sync-log.txt`, `calendar-log.txt`) are beside those folders.
  - Copy the folder to another PC to take all of it along. Only the sesh sign-in can't move: sign in again there.
- Nothing is in Windows' Task Scheduler. Auto Export, the Calendar Helper's reading and Chat and events are done by one copy of the
  program without a window, which shows an icon by the clock (right-click it for Open, Start when I sign in to Windows
  and Exit). It starts when you open Fury's Tools and a tool is on. **Start when I sign in to Windows**, off until you
  turn it on, starts it at sign-in, so those tools always work. It is one line under Run in your part of the registry
  (the Store version: Windows' own startup entry), and Windows lists it under Settings > Apps > Startup.
- Versions until 2026.12.29 kept the program in Documents, the tools' files beside the game's folders and on the Desktop,
  and used tasks. The first start of this version moves all of that (`Migrate.cs`): files that these tools made go into
  the folders above, a task becomes the tool running inside the program, and whoever had a task gets Start when I sign in
  to Windows turned on. An Excel workbook that reads `ESO Characters.csv` from the old place needs the new one:
  `Documents\Elder Scrolls Online\Fury's Tools\Exports`.
- It is listed in Windows' **Installed apps**. Uninstall there asks first, then removes the program, its shortcuts and
  its start at sign-in, stops Auto Export, the Calendar Helper and Chat and events, and deletes the sesh sign-in and what the no-game
  test downloaded. The folder in Documents stays as it is, and so do your addons. It works from a copy in your Temp
  folder, `FurysTools-uninstall.exe`, which Windows clears in time.
- **Copy details for help** copies the version, folders, tools and newest log lines, without your Windows user name.
- It goes online only for **Check for updates**, the **Calendar Helper** and the no-game test's first run. Check for updates asks toolset.furyous.me for the newest version, and a yes
  from you downloads it, checks its size and SHA-256 against the site's version file, and swaps it in. If that can't
  be done, nothing changes and it offers to open the site, where you download the same single file yourself.
- **Update by itself** (website version, off until you turn it on) does the same without the question: it looks when you open
  Fury's Tools, and once a day while it waits by the clock; that copy then starts again as the new version. An open
  Fury's Tools window asks once whether to restart; with No, the new version opens at the next start. A problem is a line in the
  log, never a message.
- It opens a web page only when you click a button that says so.
- It never changes your addons. Only **Account Sync** changes their saved data, and only when you press Apply or
  restore a backup: it shows the changes first, backs up the whole SavedVariables folder, and puts everything back if
  a file can't be written. Its own log,
  `account-sync-log.txt`, names your accounts, so Copy details for help never includes it.
- **Character Toolset Auto Export** saves `ESO Characters.csv` in `Exports` a few seconds after you click Export to Excel
  in game. Turning it on takes the place of the script version's task in Windows' Task Scheduler.
- **Chat and events** keeps one text file, `Chat and events\Chat and events.txt`, with your chat and what happened in
  game from every account, and shows it on a page: search through every year, tick boxes for channels, guilds and kinds
  of events, copy or save what is shown. Lines are only ever added to the file.
  - Chat comes from the game's own chat log (`live\Logs\ChatLog.log`). Whose chat it was, the guilds' names, system
    messages, loot, runs and the other events come from the notes Fury's Quality of Life keeps when **Keep a chat log**
    is on there. Both are only read. New lines go in each time the game saves: at a logout, a `/reloadui` or when you quit.
  - The first Turn on shows what goes in, every box ticked: the game's old chat log (guild numbers, no names), the history an older chat
    addon (pChat) saved, read once, and whether accounts marked **Leave this account out** in Quality of Life stay out.
    Chat of such an account never reaches the file, and neither does a line that names it. Chat from a stretch of play
    that nothing noted (a crash before the game could save) has no account on it, so it can't be told apart.
  - The page opens on the newest month. The month picker also has **All months**, which puts every month in one list.
  - Tells are hidden on the page until you click one, unless you turn that off. The **Show tells** button on the page
    shows all of them at once, and hides them again. Copy and Save as text leave hidden ones out.
  - A copy of the file goes to `Backups\Chat and events` each week, the newest four stay.
  - The file holds your private chat. Fury's Tools doesn't send it anywhere, and Copy details for help never includes it.
  - The file's line format is at the top of `ChatLine.cs`.
- **Guild Toolset Calendar Helper** downloads your guild's sesh calendar with the link you gave Guild Toolset in game, and
  writes the events into its `Data\Calendar.lua`. The game shows them at your next login or `/reloadui`. Read now does it
  once. Run by itself does it every 15 minutes; it takes the place of the script version's task only when you say so.
  - Sign-ups are optional: **Sign in to sesh** opens the sesh website in a small Edge or Chrome window of its own, and
    reads the sesh sign-in from that page once you have logged in with Discord and clicked your server. It lasts 7 days,
    and a Windows notification tells you when to renew it. This is not an official sesh API and can stop working.
  - The sign-in stays on your PC, scrambled by Windows so only your Windows user can read it. It is sent only to sesh.fyi,
    and to discord.com to ask when it runs out. **Forget the sign-in** deletes it and the window's Discord login.
  - Its working data and the sign-in are in `%LOCALAPPDATA%\Fury's Guild Toolset Calendar` and go with the program. Its
    log, `calendar-log.txt`, is not part of Copy details for help.
- The **Addon Test Bench**'s checks are my own picks for good addon code. They are not made, approved or endorsed by ESOUI,
  its moderators or ZeniMax. A clean list doesn't mean an addon will be accepted anywhere.
  Its **Edit my rules** button opens `my-rules.json` in `Settings`, where you turn checks on or off.
- **Test without the game**, a button of the Addon Test Bench, is experimental. It runs an addon with the game closed: it logs
  in, uses the addon's settings pages, chat commands and windows, and tells what went wrong. Errors and refusals are
  proven by the run; texts that may not fit are for you to look at. It does not replace a test in the game.
  - It runs the test bench in `../bench` as it is. The game's own interface code belongs to ZeniMax and is not in the
    program: after a yes from you it comes from github.com/esoui/esoui, about 9 MB once.
  - What is found in a library that was only loaded along is not counted, with one exception: an error inside a library
    on a call from the tested addon counts for the tested addon, and the line says "in <library>, called by <addon>".
  - Its files are in `%LOCALAPPDATA%\Fury's Tools no-game test`. The last report, `No-game test.html`, is in `Exports`.
  - The addon runs in `lua.exe`, Lua 5.1.5 from lua.org with a few changed lines. It can't start a program, load a library
    or delete a file. `NoGame/Lua/build.py` builds it, and `NoGame/Lua/LICENSE.txt` is its license.
  - After a change in `../bench`, `NoGame/Check/check.py` compares the two.
- Every file it writes is listed at the top of `Program.cs`.
- An optional personal list of other programs can sit in your own Windows app folder. See `PersonalList.cs`.
- It needs nothing installed: it uses the .NET Framework 4.8 that Windows 10 and 11 come with.

Build it yourself with the .NET SDK 8 or newer, on any system:

    cd FurysTools
    dotnet build -c Release -o out

`Viewer/viewer.html` is a copy of the page in Fury's Character Toolset (`WindowsTools/Viewer`). Change it there and
copy it here.

The toolbox in `icon.ico` is drawn from the [Lucide](https://lucide.dev) icon of that name (ISC License, Copyright (c)
Lucide Icons and Contributors).
