# Fury's Addon Test Bench changelog

## 2027.01.01.03
- What is measured: while something is on, the line "Running now" and the small line under it lay over the window's title. They are back under "Turn everything off again after". A reload of the UI is enough.

## 2027.01.01.02
- A comment in the code changed. Nothing you see or do changes. A reload of the UI is enough.

## 2027.01.01.01
- **Restart the game once after this update** (a reload of the UI is not enough): the addon has new files, and the game only finds new files at a start.
- Tidied up the code: long files and functions are split by job. Nothing you see or do changes.

## 2026.12.29.10
- This addon does not read or check code, and it now says so in its window, in its Start here guide and in its description. It holds no code rules and no rule texts.
- The view "Code check" is now named "Code results", and the download button in it is gone.
- The Start here guide begins with what the addon measures.
- "Release check" under Set up for is now "Release measurement".
- /fcheck no longer reports this addon as "loaded, but did not start".

## 2026.12.29.06
- First release as an addon of its own. Until now it came inside Fury's Quality of Life as Fury's QoL Addon Toolset.
- Needs LibFury, LibAsync and LibAddonMenu-2.0.
- Command: /fbench. It also has a page under Settings > Addons with a button that opens the window. /fchecker keeps working.
- Coming from the one inside Quality of Life: your settings, recordings, errors, freezes and sessions are copied over. While the old one is still on, this one waits and offers to turn it off for you.
