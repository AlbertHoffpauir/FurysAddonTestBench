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
| Tasks in the Task Scheduler for Auto Export and the Calendar Helper | A startup entry, off until one of them is turned on, and a copy without a window for each. The list of them is in the app's own folder |
| Calendar data in `%LOCALAPPDATA%` | Calendar data in the app's own folder |
| `lua.exe` for the no-game test inside the program, unpacked when it first runs | `lua.exe` beside the program |
| The optional personal list (`PersonalList.cs`) | Not in it |

Choices, logs and the files the tools make are in the same places in both. `Documents\Elder Scrolls Online\Fury's Tools`
stays after the Store version is removed, because the player's files can be in it.

Windows closes every copy of the program when it updates the app. A copy without a window asks Windows to start it
again afterwards (`RegisterApplicationRestart`), and the program's window starts the ones that are on and not running.

`FurysToolsStart.exe` in the package is the same program under a second name: Windows can't hand a startup entry an
argument, so the name tells the program what to do.
