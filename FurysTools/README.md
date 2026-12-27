# Fury's Tools: every Windows tool in one program

The source of `FurysTools.exe`, one place on your PC for the Windows tools that go with Fury's addons. **This is a
test build.** Inside so far: Account Sync, the Addon Test Bench, the Character Toolset board, Excel export and
Auto Export, and the Inventory Toolset Excel export.

- Nothing is on until you turn it on, and you can turn it off again.
- **Set it up** copies the program to `Documents\Elder Scrolls Online\Fury's Tools`, the same folder for everyone,
  adds it to your Start menu, offers a desktop shortcut and starts the copy there.
  Your choices (`choices.json`) and `log.txt` are there too.
- It is listed in Windows' **Installed apps**. Uninstall there asks first, then turns off Auto Export and deletes the
  program, its shortcuts, choices and logs. Your Excel files, the character board, your Account Sync backups and your
  addons stay. It works from a copy in your Temp folder, `FurysTools-uninstall.exe`, which Windows clears in time.
- **Copy details for help** copies the version, folders, tools and newest log lines, without your Windows user name.
- It goes online only when you click **Check for updates**. That asks toolset.furyous.me for the newest version, and a yes
  from you downloads it, checks its size and SHA-256 against the site's version file, and swaps it in. If that can't
  be done, nothing changes and it offers to open the site, where you download the same single file yourself.
- It opens a web page only when you click a button that says so.
- It never changes your addons. Only **Account Sync** changes their saved data, and only when you press Apply or
  restore a backup: it shows the changes first, backs up the whole SavedVariables folder, and puts everything back if
  a file can't be written. It uses the same backups and remembered choices as the script version. Its own log,
  `account-sync-log.txt`, names your accounts, so Copy details for help never includes it.
- **Character Toolset Auto Export** saves `ESO Characters.csv` a few seconds after you click Export to Excel in game.
  While it is on, a second copy of the program waits in the background, started at sign-in by the task "Fury's Character
  Toolset Auto Export" in Windows' Task Scheduler. It takes the place of the script version's task. Turn off removes it.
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
