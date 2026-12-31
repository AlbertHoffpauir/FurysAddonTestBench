# The Microsoft Store version

The same program from the same source, packed as an `.msix`. In the Store since 1.0.0, December 28, 2026.

    python3 Store/make_package.py out

The version comes from `FurysTools.csproj`. 2026.12.29.01 is 2026.12.2901.0 for the Store, because it keeps the fourth
number for itself. The program shows 2026.12.29.01 in both.

`FurysTools.csproj` leaves out the files the Store version doesn't need and adds the ones in this folder:

| The website version | The Store version |
| --- | --- |
| Check for updates | The Store updates it |
| Set it up, Start menu entry, desktop shortcut button | Windows installs it and adds it to the Start menu |
| A line in Installed apps with its own uninstaller | Windows removes it, with the Calendar Helper's data |
| Start when I sign in to Windows: a line under Run in the user's registry (`SignIn.cs`) | Windows' startup entry for the app (`Store/SignIn.cs`) |
| Working files (what runs by itself, calendar data) in `%LOCALAPPDATA%` | In the app's own folder, which Windows removes with the app |
| `lua.exe` for the no-game test inside the program, unpacked when it first runs | `lua.exe` beside the program |
| The optional personal list (`PersonalList.cs`) | Not in it |

Settings, exports, backups and logs are in the same folder in both, `Documents\Elder Scrolls Online\Fury's Tools`. It
stays after either version is removed. Neither version has a task in Windows' Task Scheduler: one copy without a
window, with an icon by the clock, does the work of the tools that run by themselves (`ByItself.cs`, `Background.cs`).

Windows closes every copy of the program when it updates the app. The copy without a window asks Windows to start it
again afterwards (`RegisterApplicationRestart`), and the program's window starts it when a tool is on and it isn't running.

`FurysToolsStart.exe` in the package is the same program under a second name: Windows can't hand a startup entry an
argument, so the name tells the program what to do.
