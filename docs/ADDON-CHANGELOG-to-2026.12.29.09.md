# Fury's Addon Test Bench changelog, 2026.12.27.01 to 2026.12.29.09

The in-game addon's history up to the version before it stopped carrying code rules. The newer history is in [FurysAddonTestBench/CHANGELOG.md](../FurysAddonTestBench/CHANGELOG.md).

## 2026.12.29.09
- The Code check keeps its last results through an update of the addon. Until now an update emptied the list until the next Check in Fury's Tools.

## 2026.12.29.08
- /fcheck no longer reports this addon as "loaded, but did not start". The word Alpha in its name in the addon list caused it; Alpha still shows in the window's title bar and in the description.

## 2026.12.29.07
- The Code check and its Start here page now say whose checks these are: my own, not ESOUI's. They are not made, approved or endorsed by ESOUI, its moderators or ZeniMax.

## 2026.12.29.06
- **A page under Settings > Addons**, like every Fury addon: what the Test Bench is, and one big button that opens its window. There are no settings on the page; every choice stays in the window. This needs LibAddonMenu-2.0, which is now a required library.
- Code check: the count line (must fix, should fix, tidy, on purpose) has the whole row and is no longer cut off. The files and lines checked moved to the end of the line below it.
- Code check: a finding about an addon's folder now names the addon in the File column, so a list of all addons says whose folder it is.

## 2026.12.29.05
- Helper 1.7.3, rules 1.5.0. Every finding on about a hundred installed addons was read one by one, and each kind of wrong report was fixed.
- Global names are now two rules. "Global name" stays a must fix for an everyday name (count, control, Total), a name shaped like the game's own functions (GetItemName, OnUpdate), or one the game or Lua already uses. New rule "Global name without your addon's name" (global-unprefixed, should fix) covers a name that was plainly chosen on purpose, only without the addon's name in it.
- A test file in a test, spec or mock folder that leaves at once outside its test runner is not checked for global names.
- Local made later: local NAME = NAME, which keeps a global at hand, is no longer reported.
- Same key twice: the very same line twice loses nothing and is no longer reported.
- Test for a game name: a keyboard, gamepad or console object is left alone (that test is how an addon serves both platforms), and so is an addon's own field on a game object.
- Saved data shared by servers: not reported when the file, or for a plain saved table the addon, asks for the server's name.
- Missing texts: only the game's own languages are compared (de, fr, es, ru, jp, zh). A file for another language is a fan's extra.
- A timer on every frame is now "tidy": where addons do it, they mean to.
- Debug print: d(...) inside a print helper and a row of dashes are left alone.

## 2026.12.29.04
- Helper 1.7.2, rules 1.4.1: a changelog under any usual name (Change.log, CHANGES) and a licence file named after the file it covers (icon.dds.license) are docs, not stray files. Stray files are now "should fix": they break nothing for a player, and some addons ship a file on purpose.
- The Windows helper now comes inside Fury's Tools, one program for all of Fury's Windows tools. The button in the Code check and the Start here guide lead there.

## 2026.12.29.03
- Windows program 1.7.1: a licence file spelled LICENCE (and COPYING, NOTICE, AUTHORS, CREDITS, OFL) is a document that may ship, as LICENSE already was. It was reported as a stray file, a must fix. A font's licence has to stay beside the font.

## 2026.12.29.02
- Alpha: the title says so. A finding that looks wrong to you is a bug in this addon; please report it with the rule name.
- Code check: the count line was cut off when findings were left out of the list. The note on those now sits on the line below, next to the verdict.

## 2026.12.29.01
- Windows program 1.7.0, rules 1.4.0. The code check was run against several hundred addon versions and every kind of wrong report found was fixed.
- The 13 style rules (line width, comment habits, long functions and files, and the like) are now switched off unless your own rules file switches them on. They are matters of taste, not faults.
- Lower levels: an event registered at load and a listed file that is missing are now "should fix"; a field that reads as a global and a handler set in a loop are now "tidy".
- The manifest lines PCDependsOn, PCOptionalDependsOn, ConsoleDependsOn and ConsoleOptionalDependsOn are read, and so are the $(language), $(APIVersion) and $(officialLanguage) placeholders in file lines.
- A file the manifest does not list is never loaded by the game, so its code is no longer checked. It still gets its one "file not listed" note.
- A library called by its own name (a library listed in DependsOn) is no longer taken for a missing game function.
- Global names: a family of three or more names with the same prefix, and names built on the addon's own name, are accepted as on purpose.
- Saved data shared by servers: only account-wide data is reported, and only when no server name or profile is passed.
- Debug print: only reported when d() prints a bare value or a very short marker, and not behind a debug switch. A message for the player is left alone.
- Texts: a text id in an XML file, a data table that only looks like a language file, and a loop variable used as a text id are no longer reported.

## 2026.12.28.02
- Code check: the count line showed the bare name N_ON_PURPOSE where it should say how many findings are marked as on purpose. The text was missing in all 7 languages.

## 2026.12.28.01
- Windows program 1.6.2, rules 1.3.0: a file that starts with a byte order mark (BOM) is now a tidy note of its own, no longer a must-fix syntax error. Measured in the game: it runs such a file like any other. A real syntax error in such a file is now reported too.

## 2026.12.27.07
- Windows program 1.6.1: a game function name that is one or two letters off a real one is now a finding even when the addon's libraries are not installed beside it. Before, it was only named in a note.

## 2026.12.27.06
- The addon's own three timers that run on every frame now say why in the code, so its own check comes out with nothing to fix.

## 2026.12.27.05
- Windows helper 1.6.0: a new first view, "Upload check". One verdict on top, one line for each kind of finding with the number of places, and the tidy notes closed until you click them. "All findings" is the list as before.
- In game, the line above the list starts with the same verdict.
- The verdict never says that an upload passes. It looks for what the people who review uploads most often raise.

## 2026.12.27.04
- Windows helper 1.5.0, rules 1.2.0. Three new checks: a library taken through LibStub, saved data kept under a character's name, and a timer set to run on every frame.
- Fewer wrong findings: a language line in the manifest with no file for English, the "all addons loaded" event registered at load, and about 450 game functions the helper did not know.
- A global name is now reported once for the whole addon, not once per file, and an addon's own name written in capitals, with underscores or shortened is accepted.

## 2026.12.27.03
- Windows helper 1.4.0: a line marked as fine in the code (check-ok) now needs a reason, or the mark doesn't count. The results say how many findings are marked as on purpose, in the helper, in the fix list and in this window.
- A mark at the end of one line no longer covers the line below it.
- Loads after Fury's Command Center when both are on, like the other Fury addons.

## 2026.12.27.02
- The Windows helper (1.3.1) and three texts in game no longer say "addon checker": the helper's last line now says which command to type, and the key binding, the Start here tip and the guide use this addon's name.

## 2026.12.27.01
- The addon checker is an addon of its own now: Fury's Addon Test Bench. Until now it came inside Fury's Quality of Life as Fury's QoL Addon Toolset.
- New command: /fbench. /fchecker keeps working.
- Coming from the one inside Quality of Life: your settings, recordings, errors, freezes and sessions are copied over. While the old one is still on, this one waits and offers to turn it off for you; two of them can't measure at once.
- The Windows helper is now FurysAddonTestBench.exe 1.3.0. It writes its results for this addon, and for the old one too while that is still installed. Results an older helper wrote into the old folder are read while that folder is on.
- Size: one more file (Moved.lua) for the move out of Quality of Life; it runs once at login and does nothing after that.

Earlier versions (2026.12.24.01 to 2026.12.26.03) were part of Fury's Quality of Life.
