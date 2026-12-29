# Fury's Tools: every Windows tool in one program

The source of `FurysTools.exe`, one place on your PC for the Windows tools that go with Fury's addons. **This is a
test build.** Inside so far: Account Sync, the Addon Test Bench, the Character Toolset board, Excel export and
Auto Export, the Guild Toolset Calendar Helper, and the Inventory Toolset Excel export.

- Nothing is on until you turn it on, and you can turn it off again.
- **Set it up** copies the program to `Documents\Elder Scrolls Online\Fury's Tools`, the same folder for everyone,
  adds it to your Start menu, offers a desktop shortcut and starts the copy there.
  Your choices (`choices.json`) and `log.txt` are there too.
- It is listed in Windows' **Installed apps**. Uninstall there asks first, then turns off Auto Export and the Calendar
  Helper, forgets the sesh sign-in, and deletes the program, its shortcuts, choices and logs. Your Excel files, the character board, your Account Sync backups and your
  addons stay. It works from a copy in your Temp folder, `FurysTools-uninstall.exe`, which Windows clears in time.
- **Copy details for help** copies the version, folders, tools and newest log lines, without your Windows user name.
- It goes online only for **Check for updates**, the **Calendar Helper** and the no-game test's first run. Check for updates asks toolset.furyous.me for the newest version, and a yes
  from you downloads it, checks its size and SHA-256 against the site's version file, and swaps it in. If that can't
  be done, nothing changes and it offers to open the site, where you download the same single file yourself.
- **Update by itself** (website version, off until you turn it on) does the same without the question: it looks when you open
  Fury's Tools, and once a day while a tool runs by itself. This copy works on as it is. An open Fury's Tools window
  then asks once whether to restart; with No, the new version opens at the next start. A problem is a line in the
  log, never a message.
- It opens a web page only when you click a button that says so.
- It never changes your addons. Only **Account Sync** changes their saved data, and only when you press Apply or
  restore a backup: it shows the changes first, backs up the whole SavedVariables folder, and puts everything back if
  a file can't be written. It uses the same backups and remembered choices as the script version. Its own log,
  `account-sync-log.txt`, names your accounts, so Copy details for help never includes it.
- **Character Toolset Auto Export** saves `ESO Characters.csv` a few seconds after you click Export to Excel in game.
  While it is on, a second copy of the program waits in the background, started at sign-in by the task "Fury's Character
  Toolset Auto Export" in Windows' Task Scheduler. It takes the place of the script version's task. Turn off removes it.
- **Guild Toolset Calendar Helper** downloads your guild's sesh calendar with the link you gave Guild Toolset in game, and
  writes the events into its `Data\Calendar.lua`. The game shows them at your next login or `/reloadui`. Read now does it
  once. Run by itself does it every 15 minutes, from the task "Fury's Guild Toolset Calendar"; it takes the place of the
  script version's task only when you say so.
  - Sign-ups are optional: **Sign in to sesh** opens the sesh website in a small Edge or Chrome window of its own, and
    reads the sesh sign-in from that page once you have logged in with Discord and clicked your server. It lasts 7 days,
    and a Windows notification tells you when to renew it. This is not an official sesh API and can stop working.
  - The sign-in stays on your PC, scrambled by Windows so only your Windows user can read it. It is sent only to sesh.fyi,
    and to discord.com to ask when it runs out. **Forget the sign-in** deletes it and the window's Discord login.
  - Its data is in `%LOCALAPPDATA%\Fury's Guild Toolset Calendar`, not in the shared folder. Its log,
    `calendar-log.txt`, is in the shared folder and is not part of Copy details for help.
- The **Addon Test Bench**'s checks are my own picks for good addon code. They are not made, approved or endorsed by ESOUI,
  its moderators or ZeniMax. A clean list doesn't mean an addon will be accepted anywhere.
  Its **Edit my rules** button opens `my-rules.json` in the shared folder, where you turn checks on or off. Uninstall leaves
  that file alone.
- **Test without the game**, a button of the Addon Test Bench, is experimental. It runs an addon with the game closed: it logs
  in, uses the addon's settings pages, chat commands and windows, and tells what went wrong. Errors and refusals are
  proven by the run; texts that may not fit are for you to look at. It does not replace a test in the game.
  - It runs the test bench in `../bench` as it is. The game's own interface code belongs to ZeniMax and is not in the
    program: after a yes from you it comes from github.com/esoui/esoui, about 9 MB once.
  - Its files are in `%LOCALAPPDATA%\Fury's Tools no-game test`. The last report, `No-game test.html`, is in the shared folder.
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
