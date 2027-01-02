# Every test done in the game

814 tests from Nov 18, 2026 to Jan 2, 2027: 614 worked, 200 found a fault. I did every one of these myself, by hand, in the live game (or on my own PC for the Windows programs). None of them are automated.

The same list as a spreadsheet you can filter: [Furys-addons-tests-in-game.xlsx](Furys-addons-tests-in-game.xlsx) (press the download button on that page).

- "Fault" means the test did its job. Where it was written down, the line says what was wrong and which version fixed it.
- The list is not complete. A test nobody wrote down is not in it, and the first weeks were written down less than the later ones.
- Automatic checks run outside the game too. They are not in this list.
- Names are the ones used today. Dates are US Central time. Some of the versions were never released.

| Week of | Tests | Worked | Found a fault |
|---|---:|---:|---:|
| Nov 16, 2026 | 13 | 7 | 6 |
| Nov 23, 2026 | 67 | 40 | 27 |
| Nov 30, 2026 | 55 | 25 | 30 |
| Dec 7, 2026 | 111 | 61 | 50 |
| Dec 14, 2026 | 73 | 48 | 25 |
| Dec 21, 2026 | 212 | 177 | 35 |
| Dec 28, 2026 | 283 | 256 | 27 |

## Week of Dec 28, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 532 | Dec 28 | Tank Toolset, LibFury | 2026.12.27.06 | Setup check and meter: damage you take counts every reduction, Aegis and the 10% base | Works |  |
| 533 | Dec 28 | Fury's Tools (Windows) | 1.0.0 | Microsoft Store version installs and runs, all steps | Works |  |
| 534 | Dec 28 | DPS Toolset | 2026.12.28.01 | A kept fight has its Crux line | Works |  |
| 535 | Dec 28 | Command Center | 2026.12.28.01 | Logs in with no error when other addons load first | Works |  |
| 536 | Dec 28 | Command Center | 2026.12.28.01 | /fury lists all Fury addons | Works |  |
| 537 | Dec 28 | Armory Toolset, Command Center | 2026.12.28.02 | Command Center card: no false "Passives never read" | Works |  |
| 538 | Dec 28 | Command Center | 2026.12.28.02 | A card with no alerts says so | Works |  |
| 539 | Dec 28 | Guild Toolset | 2026.12.28.04 | Calendar: event text is whole, 24-hour clock | Works |  |
| 540 | Dec 28 | LibFury | 2026.12.28.05 | Battle HUD window in game | Works |  |
| 541 | Dec 28 | LibFury | 2026.12.28.10 | Battle HUD: open from settings, turn boxes on and place them | Works |  |
| 542 | Dec 28 | DPS Toolset | 2026.12.28.03 | Rotation bar: played on a dummy after each build, 22:26 to 05:03 UTC | Works |  |
| 543 | Dec 28 | DPS Toolset | 2026.12.28.03 | Rotation bar: keys readable, SWAP shows in the rotation | Works |  |
| 544 | Dec 28 | DPS Toolset | 2026.12.28.03 | Rotation bar: synergy and potion prompts | Works |  |
| 545 | Dec 28 | DPS Toolset | 2026.12.28.03 | Rotation bar: toggle skills, heavy attack prompt | Works |  |
| 546 | Dec 28 | DPS Toolset | 2026.12.28.03 | Rotation bar: a trap is not asked for twice | Works |  |
| 547 | Dec 28 | LibFury | 2026.12.28.10 | Battle HUD: the new layout in game | Works |  |
| 548 | Dec 28 | LibFury | 2026.12.28.21 | New lines in the boxes | **Fault** | Some hover texts and health regen missing; fixed in LibFury 2026.12.28.22 |
| 549 | Dec 28 | LibFury | 2026.12.28 | Battle HUD: the Battle Box in fights | Works |  |
| 550 | Dec 28 | DPS Toolset | 2026.12.28.03 | Rotation bar: two recorded dummy fights compared with what the bar asked | Works |  |
| 551 | Dec 28 | LibFury, Quality of Life | 2026.12.28.31 | New settings window after a full restart | Works |  |
| 552 | Dec 29 | Addon Test Bench | 2026.12.29.06 | Code check lines and folder findings | Works |  |
| 553 | Dec 29 | Quality of Life | 2026.12.28.01 | Settings > Addons: the big button opens the settings window | Works |  |
| 554 | Dec 29 | Guild Toolset | 2026.12.29.01 | Settings > Addons: the big button opens the settings window | Works |  |
| 555 | Dec 29 | All addons | 2026.12.29.01 | Settings > Addons: the big button of the other eight addons | Works |  |
| 556 | Dec 29 | Guild Toolset | 2026.12.27.01 | Report tabs show whole headings, long lines on hover | Works |  |
| 557 | Dec 29 | Guild Toolset | 2026.12.27.01 | Saved messages hint stays inside its window | Works |  |
| 558 | Dec 29 | Inventory Toolset | 2026.12.27.01 | Summary has room at the bottom, export window's top line shows on hover | Works |  |
| 559 | Dec 29 | LibFury | 2026.12.29.06 | No button lies over words in the Inventory settings window | Works |  |
| 560 | Dec 29 | LibFury | 2026.12.29.06 | No button lies over words in any other addon's settings window | Works |  |
| 561 | Dec 29 | Account Sync | 2026.12.29.03 | Start here: switches for your characters in step 2 | Works |  |
| 562 | Dec 29 | Inventory Toolset | 2026.12.29.04 | Start here: guild bank and house storage switches | Works |  |
| 563 | Dec 29 | Character Toolset, Inventory Toolset | 2026.12.29.02 | "Get Fury's Tools" button | Works |  |
| 564 | Dec 29 | Character Toolset | 2026.12.29.03 | Class tab: "Maxed" column | **Fault** | Still cut off; fixed in 2026.12.29.04 |
| 565 | Dec 29 | Command Center | 2026.12.27.01 | Long status lines end in dots and show whole on hover | Works |  |
| 566 | Dec 29 | Command Center | 2026.12.27.01 | Top labels don't overlap | Works |  |
| 567 | Dec 29 | Addon Test Bench | 2026.12.29.06 | Settings > Addons page with the big button | Works |  |
| 568 | Dec 29 | LibFury | 2026.12.29.08 | Start here glows until the guide is finished | Works |  |
| 569 | Dec 29 | LibFury | 2026.12.29.08 | "Continue the guide" with its step count | Works |  |
| 570 | Dec 29 | LibFury | 2026.12.29.08 | "New here?" row on top of the settings window | Works |  |
| 571 | Dec 29 | Addon Test Bench | 2026.12.29.08 | /fcheck shows it OK, no red line | Works |  |
| 572 | Dec 29 | Addon Test Bench | 2026.12.29.10 | Title bar shows the version | Works |  |
| 573 | Dec 29 | Addon Test Bench | 2026.12.29.10 | Code results page: footer and row explanations | Works |  |
| 574 | Dec 29 | Addon Test Bench | 2026.12.29.10 | Order of the guide | Works |  |
| 575 | Dec 29 | Fury's Tools (Windows) | 2026.12.29.10 | Update by itself: from .07 to .10 on the PC | Works |  |
| 576 | Dec 29 | Fury's Tools (Windows) | Store 2026.12.2907 | Store update approved and live | Works |  |
| 577 | Dec 29 | Account Sync | 2026.12.29.04 | Settings profiles: switch to a profile | Works |  |
| 578 | Dec 29 | Account Sync | 2026.12.29.04 | Settings profiles: Update and the compare list for the chat window | Works |  |
| 579 | Dec 29 | Account Sync | 2026.12.29.07 | Settings profiles: chat line at login on other characters while a profile is on | Works |  |
| 580 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: Save switches to the new profile at once | Works |  |
| 581 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: Update's question names the profile | Works |  |
| 582 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: another account is untouched while a profile is on | Works |  |
| 583 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: Back to normal brings everything back, chat window too | Works |  |
| 584 | Dec 30 | Account Sync, Quality of Life | 2026.12.30.01 | Settings profiles: Tells, guild chat and loot windows are saved, listed, and moved by Switch and Back to normal | Works |  |
| 585 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: keybinds and chat look | Works |  |
| 586 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: Cancel on the reload pop-up | Works |  |
| 587 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: sound settings | Works |  |
| 588 | Dec 30 | Account Sync | 2026.12.30.01 | Settings profiles: compare values | Works |  |
| 589 | Dec 30 | Guild Toolset | 2026.12.30.02 | Recruit tab number: the tip lists three counts that add up to it | Works |  |
| 590 | Dec 30 | Guild Toolset | 2026.12.29.03 | Saved messages: the new name on the tab and in the window | Works |  |
| 591 | Dec 30 | Guild Toolset | 2026.12.29.03 | Saved messages: settings page | Works |  |
| 592 | Dec 30 | Guild Toolset | 2026.12.29.03 | Saved messages: key names, pop-out title and chat tag | Works |  |
| 593 | Dec 30 | Guild Toolset | 2026.12.28.05 | Calendar event text has no empty box | Works |  |
| 594 | Dec 30 | Guild Toolset | 2026.12.28.05 | 24-hour times on raffle, applications, trader bid and the hour drop-down | Works |  |
| 595 | Dec 30 | Guild Toolset | 2026.12.25.01 | 180 days of history for five days of play: no lag noticed | Works |  |
| 596 | Dec 30 | Quality of Life | 2026.12.27.03 | Run Scorecard layout | Works |  |
| 597 | Dec 30 | Quality of Life | 2026.12.27.03 | Chat tab glow | Works |  |
| 598 | Dec 30 | Quality of Life | 2026.12.27.03 | Armory look stops when it should and the list sorts again | Works |  |
| 599 | Dec 30 | Quality of Life | 2026.12.27.03 | A locked container is not counted | Works |  |
| 600 | Dec 30 | Character Toolset | 2026.12.29.04 | Class tab "Maxed" and its total are whole; Progress headers too, also when sorted | Works |  |
| 601 | Dec 30 | Armory Toolset | 2026.12.27.06 | Bank pop-up with its tick box off: it asks | Works |  |
| 602 | Dec 30 | Armory Toolset | 2026.12.27.06 | Bank pop-up with the checklist closed: it asks | Works |  |
| 603 | Dec 30 | Armory Toolset | 2026.12.27.02 | Hall button travels on the NA server | Works |  |
| 604 | Dec 30 | Armory Toolset | 2026.12.27 | Gear sets at the bank | Works |  |
| 605 | Dec 30 | Fury's Tools (Windows) | 0.7.2 | Calendar Helper, four steps | Works |  |
| 606 | Dec 30 | Guild Toolset | 2026.12.29.02 | "Get Fury's Tools" on the Calendar tab | Works |  |
| 607 | Dec 30 | DPS Toolset | 2026.12.30 | Damage and light attacks of three dummy fights compared with a second recording: same total to the digit | Works |  |
| 608 | Dec 30 | DPS Toolset | 2026.12.30.08 | Rotation bar: full test fights, 119,000 damage a second, at least 72 of 79 light attacks landed | Works |  |
| 609 | Dec 30 | DPS Toolset | 2026.12.30.08 | Your rotation on the Fights page | **Fault** | Did not show; fixed in 2026.12.30.09 |
| 610 | Dec 31 | DPS Toolset | 2026.12.30.08 | Rotation bar after a bar swap | **Fault** | The swap prompt vanished; fixed in LibFury 2026.12.31.01 |
| 611 | Dec 31 | DPS Toolset | 2026.12.30.08 | Rotation bar: a 123,000 fight using only the bar, 72 of 76 casts as asked | Works |  |
| 612 | Dec 31 | Guild Toolset | 2026.12.31 | A real auto-demote | **Fault** | The game did not keep the rank change and the row said it had; fixed in 2026.12.31.02 |
| 613 | Dec 31 | DPS Toolset | 2026.12.31.01 | Rotation bar: fight starts on the front bar right after a reload, swaps right for 2 minutes, 45 of 50 casts as asked | Works |  |
| 614 | Dec 31 | DPS Toolset | 2026.12.31.01 | Rotation bar: 2 of 50 light attacks lost | Works |  |
| 615 | Dec 31 | DPS Toolset | 2026.12.31.01 | Your rotation, new fight: keys, SWAP with its yellow sides, potion and synergy in the right place | Works |  |
| 616 | Dec 31 | DPS Toolset | 2026.12.31.01 | Your rotation: forward and go-to-end buttons | Works |  |
| 617 | Dec 31 | DPS Toolset | 2026.12.31.01 | Setup check: crit damage matches the game | Works |  |
| 618 | Dec 31 | DPS Toolset | 2026.12.31.01 | "The weapon enchant fired 0 times" with a Weapon Damage enchant | **Fault** | Wrong count; fixed in 2026.12.31.01 and seen right the same day |
| 619 | Dec 31 | DPS Toolset | 2026.12.30.08 | Bashes are not counted as light attacks: 56 light, 6 heavy in the fight | Works |  |
| 620 | Dec 31 | DPS Toolset | 2026.12.30.01 | "Ready and unused" ultimate clock stops at the last hit | Works |  |
| 621 | Dec 31 | Quality of Life | 2026.12.31.03 | Link my gear: one link per worn set | Works |  |
| 622 | Dec 31 | Quality of Life | 2026.12.31.05 | Link my gear: the rest fills in after Enter | Works |  |
| 623 | Dec 31 | Quality of Life | 2026.12.31.06 | Link my gear: the second message comes at once | Works |  |
| 624 | Dec 31 | Quality of Life | game test | May an addon fill an empty quickslot in combat? The game refuses; out of combat it allows it | Works |  |
| 625 | Dec 31 | Quality of Life | game test | May an addon switch the quickslot in combat? The game allows it | Works |  |
| 626 | Dec 31 | Quality of Life | 2026.12.31.07 | Auto eat: one press of the quickslot key in a fight eats, then the old quickslot comes back | Works |  |
| 627 | Dec 31 | DPS Toolset | 2026.12.30.01 | Test tab heading "The lines" | Works |  |
| 628 | Dec 31 | Quality of Life | 2026.12.31.02 | /fqol lists every feature: Link my gear's button puts the links in chat, three times | Works |  |
| 629 | Dec 31 | Quality of Life | 2026.12.31.02 | /fqol: the cards read well | Works |  |
| 630 | Dec 31 | Quality of Life | 2026.12.31.02 | /fqol: Undaunted pledges prints today's and tomorrow's three dungeons | Works |  |
| 631 | Dec 31 | DPS Toolset | 2026.12.31 | Test, Trackers and Learn tabs: every text whole | Works |  |
| 632 | Dec 31 | Guild Toolset | 2026.12.31 | Recruit tab read line by line | Works |  |
| 633 | Dec 31 | DPS Toolset | 2026.12.30.08 | 5 bashes, then 5 heavy attacks: 23 light, 9 heavy, no bash among them | Works |  |
| 634 | Dec 31 | Guild Toolset | 2026.12.31.02 | Auto-demote: the Bank row says "demoted (mail sent)" | Works |  |
| 635 | Dec 31 | Quality of Life | 2026.12.31.14 | Own chat: times, names and guild numbers in the main chat, Tells and guild windows | Works |  |
| 636 | Dec 31 | Quality of Life | 2026.12.31.14 | Own chat: background at login | **Fault** | See-through; fixed in 2026.12.31.16 to .20 |
| 637 | Dec 31 | Quality of Life | 2026.12.31.20 | Own chat: guild chat window and the familiar look | Works |  |
| 638 | Dec 31 | Quality of Life | 2026.12.31.20 | Own chat: looks right at startup, solid background everywhere | Works |  |
| 639 | Dec 31 | Quality of Life | 2026.12.31.21 | Own chat: drag a tab off into its own window | Works |  |
| 640 | Dec 31 | Quality of Life | 2026.12.31.21 | Own chat: drag a tab back | Works |  |
| 641 | Dec 31 | Quality of Life | 2026.12.31.23 | Chat words: highlight words | Works |  |
| 642 | Dec 31 | Quality of Life | 2026.12.31.23 | Chat words: web addresses can be clicked | Works |  |
| 643 | Dec 31 | Quality of Life | 2026.12.31.23 | Chat words: channel per tab | Works |  |
| 644 | Dec 31 | Quality of Life | 2026.12.31.23 | Mark in front of a name in chat | Works |  |
| 645 | Dec 31 | Quality of Life | 2026.12.31 | Chat background size | **Fault** | Too big, covered the tabs; fixed in 2026.12.31.27 |
| 646 | Dec 31 | Quality of Life | 2026.12.31.24 | UI tweaks: Slimmer rows | **Fault** | A Lua error at the quickslot window; fixed in 2026.12.31.28 |
| 647 | Dec 31 | Quality of Life | 2026.12.31.27 | Drag the main chat window | **Fault** | No way to do it; fixed in 2026.12.31.30 |
| 648 | Dec 31 | Quality of Life | 2026.12.31.30 | Dragging "Chat" moves the whole chat | Works |  |
| 649 | Dec 31 | Quality of Life | 2026.12.31.28 | UI tweaks: Slimmer rows in the bag | Works |  |
| 650 | Dec 31 | Quality of Life | 2026.12.31.28 | UI tweaks: Slimmer rows in the quickslot window | Works |  |
| 651 | Dec 31 | Quality of Life | 2026.12.31.26 | UI tweaks: Lists fully open, journal: all zones open with a quest selected | Works |  |
| 652 | Dec 31 | Quality of Life | 2026.12.31.26 | UI tweaks: Lists fully open, skills: Class, Weapon, Armor, World | Works |  |
| 653 | Dec 31 | Quality of Life | 2026.12.31.36 | UI tweaks: smaller title row in the bag | Works |  |
| 654 | Dec 31 | Quality of Life | 2026.12.31.39 | UI tweaks: search box place in the bag | **Fault** | Sat too low, a line cut through it; fixed in 2026.12.31.40 |
| 655 | Dec 31 | Quality of Life | 2026.12.31.39 | Key bar: Open all, Fillet all, Destroy event writs with their counts | Works |  |
| 656 | Dec 31 | Quality of Life | 2026.12.31.39 | Lock worn gear and Unlock worn gear side by side | Works |  |
| 657 | Dec 31 | Quality of Life | 2026.12.31.40 | UI tweaks: search box above the line, 31 items show, smaller key bar fits | Works |  |
| 658 | Dec 31 | Quality of Life | 2026.12.31.41 | UI tweaks: slim group headings in the bag | Works |  |
| 659 | Dec 31 | Quality of Life, Armory Toolset | 2026.12.31.41 | Small saved-gear mark on bag rows | Works |  |
| 660 | Dec 31 | Quality of Life | 2026.12.31.42 | UI tweaks: small prices, coins and stack counts in bag and quickslots | Works |  |
| 661 | Dec 31 | Quality of Life | 2026.12.31.43 | UI tweaks: bag starts higher, nothing cut off | Works |  |
| 662 | Dec 31 | Quality of Life | 2026.12.31.43 | UI tweaks: shorter top in the quickslot tab | Works |  |
| 663 | Dec 31 | Quality of Life | 2026.12.31.43 | UI tweaks: bank and guild bank headings | **Fault** | Under the filter row; fixed in 2026.12.31.44 |
| 664 | Dec 31 | Quality of Life | 2026.12.31.44 | UI tweaks: bank and guild bank headings on their own line, search box beside the title | Works |  |
| 665 | Dec 31 | Quality of Life | 2026.12.31.44 | UI tweaks: small numbers in bank, guild bank, store and crafting | Works |  |
| 666 | Dec 31 | Quality of Life | 2026.12.31.44 | Compass turns red in combat | Works |  |
| 667 | Dec 31 | LibFury | 2026.12.31.07 | Battle HUD boxes: thin line with a soft glow on every box, sides fade without stripes | Works |  |
| 668 | Dec 31 | Quality of Life | 2026.12.31.46 | Compass: red frame with a soft glow in a fight | Works |  |
| 669 | Dec 31 | Quality of Life | 2026.12.31.48 | UI tweaks: Dark backs switched on | **Fault** | A Lua error on tooltips; fixed in 2026.12.31.49 |
| 670 | Dec 31 | Quality of Life | 2026.12.31.49 | Short numbers under the bag and the bank | Works |  |
| 671 | Dec 31 | Quality of Life | 2026.12.31.50 | No camera turn in menus: bag, switch off and on | Works |  |
| 672 | Dec 31 | Quality of Life | 2026.12.31.50 | Run Scorecard of a group dungeon: 164 monsters killed, 74 own killing blows | Works |  |
| 673 | Dec 31 | Quality of Life | 2026.12.31.52 | Menus don't stop what you are doing | Works |  |
| 674 | Dec 31 | Quality of Life | 2026.12.31.54 | Quick menus: cooking tabs work, no red error lines | Works |  |
| 675 | Dec 31 | Quality of Life | 2026.12.31.54 | Taller Add-Ons list: title at the top, 33 addons show | Works |  |
| 676 | Dec 31 | Quality of Life | 2026.12.31 | Tall windows: bank, buy, sell, every crafting station, transmute, deconstruct | Works |  |
| 677 | Dec 31 | Quality of Life | 2026.12.31 | Tall windows: character, friends, mail | Works |  |
| 678 | Dec 31 | Quality of Life | 2026.12.31.56 | Dark backs at alchemy, woodworking, blacksmithing, jewelry and clothier | Works |  |
| 679 | Dec 31 | Quality of Life | 2026.12.31.56 | Add-Ons window, full height | **Fault** | A Lua error at every opening; fixed in 2026.12.31.58 |
| 680 | Dec 31 | Quality of Life | 2026.12.31.59 | Add-Ons window: full height, 43 addons, buttons at the bottom, on top of the chat | Works |  |
| 681 | Dec 31 | Quality of Life | 2026.12.31.60 | Taller lists for other addons' windows: four windows at full height, about 44 rows | Works |  |
| 682 | Dec 31 | Quality of Life | 2026.12.31.62 | Add-Ons window: dark back as wide as the window | Works |  |
| 683 | Dec 31 | Quality of Life | 2026.12.31.62 | Dark backs at the cooking and enchanting stations with a crafting addon | Works |  |
| 684 | Dec 31 | Quality of Life | 2026.12.31.62 | Loot window fits the loot: 7 rows for 7 things, value and coin on each | Works |  |
| 685 | Jan 1 | Quality of Life | 2026.12.31.62 | Loot window moved to its own place | Works |  |
| 686 | Jan 1 | Quality of Life | 2026.12.31.62 | Copy window: Find | **Fault** | Marked the wrong word; fixed in 2027.01.01.01 |
| 687 | Jan 1 | Account Sync | 2026.12.30.01 | Guild rules on a second account after a copy | **Fault** | The list was overwritten; rebuilt in 2027.01.01.01 |
| 688 | Jan 1 | Quality of Life | 2026.12.31.62 | All 15 UI tweaks off and on again: the game's look is back, then ours | Works |  |
| 689 | Jan 1 | Quality of Life | 2026.12.31.62 | Travel to Player from the chat | Works |  |
| 690 | Jan 1 | LibFury | 2026.12.31.06 | Settings windows: a row's button says Off, or lit On with a tick | Works |  |
| 691 | Jan 1 | Quality of Life | 2026.12.31.62 | Dark backs: item, skill and compare tooltips, pop-up boxes, frame rate meter, list windows | Works |  |
| 692 | Jan 1 | Quality of Life | 2026.12.31.62 | Dark backs: darkness slider | Works |  |
| 693 | Jan 1 | Quality of Life | 2026.12.31.62 | Smaller key bar | Works |  |
| 694 | Jan 1 | Quality of Life | 2026.12.31.62 | Destroy event writs asks first and lists the writs | Works |  |
| 695 | Jan 1 | Quality of Life | 2026.12.31.62 | Chat: times, copy line, copy chat | Works |  |
| 696 | Jan 1 | Quality of Life | 2026.12.31.62 | Fence shows the haggling bonus as "+10%" | Works |  |
| 697 | Jan 1 | DPS Toolset | 2026.12.28.04 | Rotation bar: the skill shown stays until it is cast | Works |  |
| 698 | Jan 1 | Quality of Life | 2026.12.31.62 | Chat: "New lines below" shows when scrolled up | Works |  |
| 699 | Jan 1 | Quality of Life | 2026.12.31.62 | No camera turn in menus: skills and journal | Works |  |
| 700 | Jan 1 | Quality of Life | 2026.12.31.62 | Shorter top: craft bag and after switching filter tabs | Works |  |
| 701 | Jan 1 | Quality of Life | 2026.12.31.62 | Shorter top: currency and quest item tabs | Works |  |
| 702 | Jan 1 | Quality of Life | 2026.12.31.62 | Chat: a click on "New lines below" goes to the newest line | Works |  |
| 703 | Jan 1 | Quality of Life | 2027.01.01.01 | Copy window: Find marks the searched word | Works |  |
| 704 | Jan 1 | DPS Toolset | 2026.12.31.01 | Your rotation: an old fight, and the strip half scrolled out | Works |  |
| 705 | Jan 1 | DPS Toolset | 2026.12.31.01 | Your rotation: tip on a skill with a small X | **Fault** | One general text; fixed in 2027.01.01.01 |
| 706 | Jan 1 | Quality of Life | 2026.12.31.62 | Auto eat: food for each role and the tick boxes | Works |  |
| 707 | Jan 1 | Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.31 | Same look: Fights and Setup check rows, order and hover texts | Works |  |
| 708 | Jan 1 | Tank Toolset | 2026.12.31 | Tank Qualification Card: both pages, buttons, Copy for Discord | Works |  |
| 709 | Jan 1 | Quality of Life | 2027.01.01.01 | Two speed recordings with UI tweaks and own chat on | Works |  |
| 710 | Jan 1 | Quality of Life | 2027.01.01.02 | Speed recording with bag, bank and crafting windows | Works |  |
| 711 | Jan 1 | Quality of Life | 2027.01.01.03 | Login freeze from old chat lines: longest chat frame 1,010 to 90 ms | Works |  |
| 712 | Jan 1 | Quality of Life | 2027.01.01.03 | Chat boxes at login | **Fault** | They scrolled through the old lines; fixed in 2027.01.01.04 |
| 713 | Jan 1 | Quality of Life | 2027.01.01.03 | Dark backs: wider back at merchant, scribing and transmute | Works |  |
| 714 | Jan 1 | DPS Toolset | 2027.01.01.01 | Your rotation: the tip names the skill and "light attack lost" | Works |  |
| 715 | Jan 1 | Quality of Life | 2027.01.01.04 | Taller lists at the armory station | **Fault** | The window stayed small; fixed in 2027.01.01.05 |
| 716 | Jan 1 | Tank Toolset | 2027.01.01 | Tank test stopped after 1:26: results so far with level, no card | Works |  |
| 717 | Jan 1 | Tank Toolset | 2027.01.01 | Tank test lists Lucent Echoes at 100%, no Major Protection line | Works |  |
| 718 | Jan 1 | Healer Toolset | 2027.01.01 | Healer test stopped after 1:15: results so far, Lucent Echoes at 100%, no Major Protection line | Works |  |
| 719 | Jan 1 | Quality of Life | 2027.01.01 | Bank deposit side with the new headings | Works |  |
| 720 | Jan 1 | Quality of Life | 2027.01.01 | Short numbers under the guild bank | Works |  |
| 721 | Jan 1 | Armory Toolset | 2026.12.31.01 | Swap two builds at the bank a few times: all on, old gear back, no kick | Works |  |
| 722 | Jan 1 | Armory Toolset | 2026.12.31.01 | Speed of a gear swap, and control back after picking a build | **Fault** | Slow, and Esc was needed; fixed in 2027.01.01.02 |
| 723 | Jan 1 | Armory Toolset | 2027.01.01.02 | Gear swap speed | Works |  |
| 724 | Jan 1 | Armory Toolset | 2027.01.01.02 | Pick a build, then walk and use the armory with no Esc | Works |  |
| 725 | Jan 1 | Armory Toolset | 2027.01.01.02 | Gear from a storage box | Works |  |
| 726 | Jan 1 | Quality of Life | 2027.01.01.06 | Chat boxes at login: old lines in place, no scrolling, no freeze | Works |  |
| 727 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.01 | Chat and events: turn on, page opens on the newest month | **Fault** | A button's text was cut; fixed in 2027.01.01.02 |
| 728 | Jan 1 | Quality of Life | 2027.01.01 | Mail window with "Menus don't stop what you are doing" on | **Fault** | Mail did not open right; fixed in 2027.01.01.08 |
| 729 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.02 | Chat and events: search, tick boxes, account filter | Works |  |
| 730 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.02 | Chat and events: Copy and Save as text | Works |  |
| 731 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.02 | Chat and events: tells are hidden, a click shows one | Works |  |
| 732 | Jan 1 | Quality of Life | 2027.01.01 | Chat log: the saved file holds all nine kinds of lines since Dec 18 | Works |  |
| 733 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.05 | Chat and events: "All months" in the picker | Works |  |
| 734 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.05 | Chat and events: Show tells / Hide tells button | Works |  |
| 735 | Jan 1 | Quality of Life | 2027.01.01.08 | Mail: list, text, take and delete | Works |  |
| 736 | Jan 1 | Quality of Life | game test | Small throwaway addon: one character can read all seven classes' skill texts | Works |  |
| 737 | Jan 1 | DPS Toolset | 2027.01.01.03 | Fights page: line under the rotation strip that points to the Learn tab | Works |  |
| 738 | Jan 1 | Guild Toolset | 2027.01.01.01 | After long files were split: full restart, no errors, versions right | Works |  |
| 739 | Jan 1 | Guild Toolset | 2027.01.01.01 | Saved messages after the split | Works |  |
| 740 | Jan 1 | Guild Toolset | 2027.01.01.01 | Applications after the split | Works |  |
| 741 | Jan 1 | Guild Toolset | 2027.01.01.01 | Hopper watch after the split | Works |  |
| 742 | Jan 1 | Quality of Life | 2027.01.01 | Skill bars after the split | Works |  |
| 743 | Jan 1 | Quality of Life | 2027.01.01 | Side panel after the split | Works |  |
| 744 | Jan 1 | Quality of Life | 2027.01.01 | Crafting orders after the split | Works |  |
| 745 | Jan 1 | Armory Toolset | 2027.01.01.03 | A build's text and the Sets page after the split | Works |  |
| 746 | Jan 1 | Command Center | 2027.01.01.01 | Inbox tab and settings page after the split | Works |  |
| 747 | Jan 1 | Healer Toolset | 2027.01.01.01 | A healer fight is kept after the split | Works |  |
| 748 | Jan 1 | DPS Toolset | 2027.01.01 | DPS sheets after the split | Works |  |
| 749 | Jan 1 | Inventory Toolset | 2027.01.01 | Inventory window after the split | Works |  |
| 750 | Jan 1 | Addon Test Bench | 2027.01.01.01 | Speed view after the split | Works |  |
| 751 | Jan 1 | DPS Toolset | 2027.01.01.04 | Meter box: critical healing | Works |  |
| 752 | Jan 1 | LibFury | 2027.01.01.06 | Trackers: sound, trigger list, bar and seconds | Works |  |
| 753 | Jan 1 | LibFury | 2027.01.01.06 | Fights box: list, sliders, encounter log part | Works |  |
| 754 | Jan 1 | Tank Toolset | 2027.01.01.03 | Set timers closes again | Works |  |
| 755 | Jan 1 | LibFury | 2027.01.01.06 | Kept fight with every box off: charges and what you kept up | Works |  |
| 756 | Jan 1 | Quality of Life | 2027.01.01.11 | House storage: headings and search box | Works |  |
| 757 | Jan 1 | Tank Toolset | 2027.01.01.03 | "If base only" number after a fight | Works |  |
| 758 | Jan 1 | Quality of Life | 2027.01.01.11 | Housefly button: white winged house, violet while flying | Works |  |
| 759 | Jan 1 | Quality of Life | 2027.01.01.11 | Crafting window switch and the loot window's box | Works |  |
| 760 | Jan 1 | Quality of Life | 2027.01.01.11 | Housefly: leave the house while flying and come back | **Fault** | The piece followed but held nobody up; fixed in 01.01.12 |
| 761 | Jan 1 | Quality of Life | 2027.01.01.13 | Housefly on a Rough Crate Lid from the bags | **Fault** | The lid was nowhere to be seen; fixed in 01.01.14 |
| 762 | Jan 1 | Quality of Life | 2027.01.01.14 | Housefly on a Rough Crate Lid: leave the house, come back, fly again | Works |  |
| 763 | Jan 1 | Quality of Life | 2027.01.01.16 | Housefly: leave the house while flying and come back; the piece goes home after a few seconds and flying works | Works |  |
| 764 | Jan 1 | DPS Toolset, LibFury | 2027.01.01.04 | Rotation bar as a werewolf: werewolf skills, no SWAP, Rampage only at full Fury | Works |  |
| 765 | Jan 1 | DPS Toolset, LibFury | 2027.01.01.04 | My skills: pick Werewolf, a changed role stays | Works |  |
| 766 | Jan 1 | Quality of Life | 2027.01.01.18 | Werewolf: hold the key to turn back | Works |  |
| 767 | Jan 1 | Addon Test Bench | 2027.01.01.02 | What is measured page while something is on | **Fault** | The "Running now" line lies over the window title |
| 768 | Jan 1 | Quality of Life | 2027.01.01.18 | Lists fully open: every heading of the companion's skills is open | Works |  |
| 769 | Jan 1 | Quality of Life | 2027.01.01.18 | Werewolf: hold the key for Pounce, a tap only shows a red line | Works |  |
| 770 | Jan 1 | Quality of Life | 2027.01.01.18 | Werewolf: Feeding Frenzy shows first when two synergies are on offer | Works |  |
| 771 | Jan 1 | Tank Toolset, Healer Toolset, DPS Toolset | 2027.01.01 builds | Battle HUD in a group: Missing your buffs on, with all names on hover | Works |  |
| 772 | Jan 1 | Tank Toolset, Healer Toolset, DPS Toolset | 2027.01.01 builds | Sharing turned on from Start here: others see the numbers on their scorecard | Works |  |
| 773 | Jan 1 | Tank Toolset, Healer Toolset, DPS Toolset, LibFury | 2027.01.01 builds | Two people with sharing on see each other's numbers in the fight | Works |  |
| 774 | Jan 1 | Quality of Life | 2027.01.01 | Run Scorecard after a group run: everyone is counted, those without numbers are listed as not sharing | Works |  |
| 775 | Jan 1 | Healer Toolset | 2027.01.01.02 | After a group fight: "Your shields" lists the shields and who was missed | Works |  |
| 776 | Jan 1 | Healer Toolset, DPS Toolset | 2027.01.01 builds | Keep box, and long names fit in Group buffs | Works |  |
| 777 | Jan 1 | Armory Toolset | 2027.01.01.05 | List of builds: December dates are whole | Works |  |
| 778 | Jan 1 | DPS Toolset | 2027.01.01.04 | Fights, Sheet 1: gear and champion stars stay inside the window | Works |  |
| 779 | Jan 1 | Command Center | 2027.01.01.02 | Inbox: a long line ends in dots | Works |  |
| 780 | Jan 1 | Inventory Toolset | 2027.01.01.02 | Summary: the market value note is whole | Works |  |
| 781 | Jan 1 | Guild Toolset | 2027.01.01.03 | Recruit tab: both hints are whole | Works |  |
| 782 | Jan 1 | LibFury | 2027.01.01.09 | Settings windows: small buttons do their job and open that row's settings on the right | Works |  |
| 783 | Jan 1 | Character Toolset | 2027.01.01.01 | Alerts while you play: a left-out account is not named | Works |  |
| 784 | Jan 1 | Guild Toolset | 2027.01.01.03 | Mail congratulations and bank rules: the text reads well | Works |  |
| 785 | Jan 1 | Guild Toolset | 2027.01.01.03 | "Log goes back to" date is the same after a reload | Works |  |
| 786 | Jan 1 | Tank Toolset, Healer Toolset, DPS Toolset | 2027.01.01 builds | Start here: the Rotation bar step, My skills and the way back to the guide | Works |  |
| 787 | Jan 1 | DPS Toolset | 2027.01.01.04 | Learn tab: the card How to read Your rotation | Works |  |
| 788 | Jan 1 | Quality of Life | 2027.01.01.18 | Start here, last step: the eight kinds of help are named | Works |  |
| 789 | Jan 1 | Guild Toolset | 2027.01.01.03 | Start here: the note about demoting by itself | Works |  |
| 790 | Jan 1 | Account Sync | 2027.01.01.02 | Start here, last step: the note about settings profiles | Works |  |
| 791 | Jan 1 | Guild Toolset, LibFury | 2027.01.01.03 | Start here: Skip closes the guide and the button stops glowing, X keeps the step | Works |  |
| 792 | Jan 1 | Quality of Life | 2027.01.01.18 | Overview: How it works describes the window as it is | Works |  |
| 793 | Jan 1 | Addon Test Bench, Fury's Tools (Windows) | 2027.01.01.02 | Check one addon in Windows, then Read new results in game: the verdict is above the list | Works |  |
| 794 | Jan 1 | Fury's Tools (Windows) | 2027.01.01.05 | Chat and events: new lines show about 10 seconds after a reload, a left-out account doesn't show | Works |  |
| 795 | Jan 1 | Quality of Life | 2027.01.01.18 | Same chat on another character: spot, size, tabs and colors, and a change comes back | Works |  |
| 796 | Jan 1 | Quality of Life | 2027.01.01.18 | One notice at login when another addon changes the same windows | Works |  |
| 797 | Jan 1 | Quality of Life | 2027.01.01.18 | Bring old chat lines over from another chat addon | Works |  |
| 798 | Jan 1 | Quality of Life | 2027.01.01.18 | Old chat lines in the extra windows: names, items and links work | Works |  |
| 799 | Jan 1 | Addon Test Bench | 2027.01.01.02 | Release measurement: set up, reload, 60 second recording, then everything turns itself off | Works |  |
| 800 | Jan 1 | LibFury, DPS Toolset | 2027.01.01.08 | Rotation bar: drink the potion when the bar lights it | **Fault** | Lit in the second after a skill, when the game refuses a potion; fixed in 01.01.10 |
| 801 | Jan 1 | LibFury, Quality of Life | 2027.01.01.09 | Settings rows: one way says On or Off, Refine all has Button and Automatic | Works |  |
| 802 | Jan 1 | Quality of Life | 2027.01.01.19 | Add-Ons window: search and pack name boxes have a light edge, buttons and drop-down work | Works |  |
| 803 | Jan 1 | Addon Test Bench | 2027.01.01.03 | What is measured page: the running line sits under the list, not over the title | Works |  |
| 804 | Jan 1 | LibFury, DPS Toolset | 2027.01.01.10 | Rotation bar: the potion goes off when the bar lights it | Works |  |
| 805 | Jan 1 | Quality of Life | 2027.01.01.23 | Crafting order: a whole set of 13 pieces made from station to station with the panel, glyphs put on by themselves | Works |  |
| 806 | Jan 1 | Quality of Life | 2027.01.01.23 | Crafting order: Order ready, then 3 mails with the pieces attached and the tip split over them as C.O.D. | Works |  |
| 807 | Jan 1 | Quality of Life | 2027.01.01.23 | Crafting order: Mail without C.O.D. warns first that you get no gold | Works |  |
| 808 | Jan 1 | Quality of Life | 2027.01.01.23 | Crafting order: pick C.O.D. for a finished order | **Fault** | Asked a second time over the mail; fixed in 01.01.24 |
| 809 | Jan 2 | Quality of Life | 2027.01.02.02 | Crafting orders, full test: the one-page window with New order and Start here, buttons by stage, a reload partway, C.O.D. asked once | Works |  |
| 810 | Jan 2 | Quality of Life | 2027.01.02.02 | Slimmer rows: group headings in the crafting lists no longer cover the first item | Works |  |
| 811 | Jan 2 | Guild Toolset | 2027.01.02.01 | Guilds you turn off stay off after the reload, one question only | Works |  |
| 812 | Jan 2 | Quality of Life | 2027.01.02.02 | Send mail page: the bag's filter icons sit under the mail bar and its search box beside them | Works |  |
| 813 | Jan 2 | Guild Toolset | 2027.01.02.02 | Settings window: Set up first on top, pages 1 to 4 open | Works |  |
| 814 | Jan 2 | Account Sync | 2027.01.01.02 | The guild alert list on a second account stays after playing the main | Works |  |

## Week of Dec 21, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 320 | Dec 21 | Armory Toolset | 2026.12.21.01 | Load checklist: Missing gear list button | **Fault** | Covered a title, then opened behind; fixed in 2026.12.21.02 to .05 |
| 321 | Dec 21 | Armory Toolset | 2026.12.21.11 | Load checklist: Save as a new base button | **Fault** | Never showed; fixed in 2026.12.21.12 |
| 322 | Dec 21 | Armory Toolset | 2026.12.21.21 | Transmute window at the station | **Fault** | An error on opening; fixed in 2026.12.21.22 |
| 323 | Dec 21 | Armory Toolset | 2026.12.21.23 | Transmute window opens at the station | Works |  |
| 324 | Dec 21 | Armory Toolset | 2026.12.21.25 | Transmute window: reconstruct a piece from the Retrait tab | Works |  |
| 325 | Dec 21 | Guild Toolset | 2026.12.21.02 | Guild mail: typing in "Notes at the top" | **Fault** | Lost the cursor; fixed in 2026.12.21.03 |
| 326 | Dec 21 | Guild Toolset | 2026.12.21.03 | Guild mail: typing in "Notes at the top" keeps the cursor | Works |  |
| 327 | Dec 21 | All addons | 2026.12.21 builds | Speed recording: first opening of every window | **Fault** | Several took 0.2 to 1.0 s; fixed the same day |
| 328 | Dec 21 | Armory Toolset | 2026.12.21.37 | Load a build with wrong enchants: the pop-up offers the right ones and puts them on | Works |  |
| 329 | Dec 21 | LibFury | 2026.12.21 | Game value behind interrupted casts checked with a chat command | Works |  |
| 330 | Dec 21 | LibFury | script | Game value for the start of a heavy attack read in game: 2200 | Works |  |
| 331 | Dec 21 | Character Toolset | 2026.12.21.08 | Class tab: Armory build column shows the build name | Works |  |
| 332 | Dec 21 | Character Toolset | 2026.12.21.08 | Class tab: column widths | **Fault** | Last columns ran past the window edge; fixed in 2026.12.21.09 |
| 333 | Dec 21 | Character Toolset | 2026.12.21.09 | Class tab: column widths, after the fix | Works |  |
| 334 | Dec 21 | Character Toolset | 2026.12.21.10 | Class tab: own widths next to the Armory build column | Works |  |
| 335 | Dec 21 | LibFury | 2026.12.21.30 | Settings pages | **Fault** | A warning in chat; fixed in 2026.12.21.31 |
| 336 | Dec 21 | Quality of Life | 2026.12.21.14 | House lights: music boxes play and stop the right way round | Works |  |
| 337 | Dec 21 | Armory Toolset | script | List of the game's assistants read in game, for the armory assistant | Works |  |
| 338 | Dec 21 | Guild Toolset | 2026.12.21.15 | Members > Export: clean columns, no icon codes | Works |  |
| 339 | Dec 21 | Command Center, LibFury | 2026.12.21.12 | Stealth hides character names | Works |  |
| 340 | Dec 21 | Character Toolset | 2026.12.21.15 | Stealth hides character names | Works |  |
| 341 | Dec 21 | Armory Toolset | 2026.12.21.50 | Builds whose passives were never read | **Fault** | The note did not show on the list; fixed in 2026.12.21.51 |
| 342 | Dec 21 | Armory Toolset | 2026.12.21.51 | Set up my bases: armory slot renamed | **Fault** | Old name stayed on screen; shown at once since 2026.12.21.54 |
| 343 | Dec 21 | Armory Toolset | 2026.12.21.53 | Set up my bases: armory slot has its new name after reopening | Works |  |
| 344 | Dec 21 | Armory Toolset | 2026.12.21.55 | First open while the addon is off | **Fault** | No guide showed; fixed in 2026.12.21.56 |
| 345 | Dec 22 | Armory Toolset | 2026.12.21.56 | Start here after Set up my bases | **Fault** | Never came back; fixed in 2026.12.21.57 |
| 346 | Dec 22 | Armory Toolset | 2026.12.21.57 | Start here comes back after Set up my bases | Works |  |
| 347 | Dec 22 | All addons | 2026.12.21 builds | Speed recording after the fixes: Command Center, Account Sync, Armory and Healer windows open much faster | Works |  |
| 348 | Dec 22 | Guild Toolset | 2026.12.21 builds | Speed recording: History tab | **Fault** | 1.5 s; fixed in 2026.12.22.01 |
| 349 | Dec 22 | All addons | 2026.12.22 builds | Speed recording: first minute after a reload | **Fault** | Dips to 17 frames a second; work split in smaller pieces the same day |
| 350 | Dec 22 | Quality of Life | 2026.12.22.02 | Login with Armory Toolset | **Fault** | An error at login; fixed in 2026.12.22.03 |
| 351 | Dec 22 | All addons | 2026.12.22 builds | Speed recording: a second reload | Works |  |
| 352 | Dec 22 | All addons | 2026.12.22 builds | Speed recording: writs at a crafting station after a reload | Works |  |
| 353 | Dec 22 | Account Sync | 2026.12.22.02 | Login with the list of unlisted addons read ahead | **Fault** | The game raised an error; second try failed too; fixed in 2026.12.22.05 |
| 354 | Dec 22 | Guild Toolset | helper | Calendar helper reads 33 real guild events | Works |  |
| 355 | Dec 22 | Quality of Life | 2026.12.22.04 | Crafting order paste | **Fault** | A name with a space cut the tip and pieces; fixed in 2026.12.22.05 |
| 356 | Dec 22 | Quality of Life | 2026.12.22.05 | Crafting order pasted and added to the crafting queue | Works |  |
| 357 | Dec 22 | Guild Toolset | 2026.12.22.08 | Calendar helper: sign in, sign-ups read | Works |  |
| 358 | Dec 22 | Guild Toolset | 2026.12.22.08 | Calendar: Open in Events fills the sheet | Works |  |
| 359 | Dec 22 | Command Center | 2026.12.21.12 | Speed: login profile | **Fault** | Tile tips took 0.8 s at login; fixed in 2026.12.22.01 |
| 360 | Dec 22 | Guild Toolset | 2026.12.22.10 | Speed recording: loading the game with a full guild log | **Fault** | 6.7 s under the recorder; fixed in 2026.12.22.11 |
| 361 | Dec 22 | Guild Toolset | 2026.12.22.11 | Speed recording: loading the game with a full guild log, 1.8 s | Works |  |
| 362 | Dec 22 | Guild Toolset | helper | Calendar helper: sign-in window on Windows, sign-ups read for 3 events | Works |  |
| 363 | Dec 22 | All addons | 2026.12.22 builds | Login on a full account | **Fault** | One freeze of over 10 s; fixed the same night |
| 364 | Dec 23 | Command Center | 2026.12.22.02 | Speed: second login profile | **Fault** | All tiles counted at once, 1.31 s; fixed in 2026.12.22.03 |
| 365 | Dec 23 | Tank Toolset | 2026.12.22.02 | Speed: login profile | **Fault** | 0.11 s in one frame; spread out in 2026.12.22.03 |
| 366 | Dec 23 | Guild Toolset, Command Center, Armory Toolset, Healer Toolset | 2026.12.22 builds | Login after the fix: no full freeze left, still slow for a minute | **Fault** | Eased further in the next builds |
| 367 | Dec 23 | Quality of Life | 2026.12.23.01 | House editor window opens, Layout tab | **Fault** | Version cut off, columns too narrow; fixed in 2026.12.23.02 |
| 368 | Dec 23 | Guild Toolset, Quality of Life | 2026.12.23 | Login after the login-speed fixes: no long freeze on arrival | Works |  |
| 369 | Dec 23 | All addons | 2026.12.22 builds | Fresh login after all speed fixes | Works |  |
| 370 | Dec 23 | Quality of Life | 2026.12.23.07 | Run Scorecard: no false "wipe" label on a boss that was killed | Works |  |
| 371 | Dec 23 | Quality of Life | 2026.12.23.07 | Run Scorecard: chat link shows clean text with no stray color codes | Works |  |
| 372 | Dec 23 | Quality of Life | 2026.12.23.07 | Run Scorecard: boss rows say "DPS" for each player | Works |  |
| 373 | Dec 23 | Quality of Life, Healer Toolset | 2026.12.23.07 | Run Scorecard: "Open this fight's report" opens that fight in Healer Toolset | Works |  |
| 374 | Dec 23 | Quality of Life | 2026.12.23.10 | Crafting orders: a 29-piece order scrolls | Works |  |
| 375 | Dec 23 | Quality of Life | 2026.12.23.10 | Crafting orders: Add and Clear can be clicked, Add keeps the order | Works |  |
| 376 | Dec 23 | Quality of Life | 2026.12.23.10 | Crafting orders: "Made" counts the pieces in the bag | Works |  |
| 377 | Dec 23 | Quality of Life | 2026.12.23.10 | Crafting orders: a mail takes 6 pieces and the next mail fills itself | Works |  |
| 378 | Dec 23 | Quality of Life | 2026.12.23.10 | Crafting orders: tip as cash on delivery | Works |  |
| 379 | Dec 23 | Quality of Life | 2026.12.23.10 | Crafting orders: Mark done names the missing pieces | Works |  |
| 380 | Dec 23 | LibFury | 2026.12.23.02 | /fcheck lists every Fury addon with its version and says they all fit together | Works |  |
| 381 | Dec 23 | Armory Toolset | 2026.12.23.03 | /fury armory opens the window | Works |  |
| 382 | Dec 23 | Quality of Life | 2026.12.23 | House editor: a backup is there after /reloadui | Works |  |
| 383 | Dec 23 | Armory Toolset | 2026.12.23.03 | Load a variation at the bank: pieces come out, the old ones go back | Works |  |
| 384 | Dec 23 | Account Sync | tool 0.2.14 | The Windows copy tool opens | Works |  |
| 385 | Dec 23 | Tank Toolset | 2026.12.23 | Timers box acts as before in a fight | Works |  |
| 386 | Dec 23 | Healer Toolset | 2026.12.23 | Healer boxes show and hide as before in a fight | Works |  |
| 387 | Dec 23 | Healer Toolset | 2026.12.23.10 | Move my boxes, then Reset places | **Fault** | The window stayed open over the boxes and the first places overlapped; fixed in 2026.12.23.12 |
| 388 | Dec 23 | Healer Toolset | 2026.12.23.12 | Trackers: trigger skill counts down on an Arcanist | Works |  |
| 389 | Dec 23 | Healer Toolset | 2026.12.23.13 | Reset places button in the window asks first | Works |  |
| 390 | Dec 23 | DPS Toolset | 2026.12.23.11 | Reset places button in the window asks first | Works |  |
| 391 | Dec 23 | Healer Toolset, DPS Toolset | 2026.12.23.13 | Move my boxes closes the window and brings it back; the new places don't overlap | Works |  |
| 392 | Dec 23 | Healer Toolset | 2026.12.23.15 | Live numbers box counts in a fight | Works |  |
| 393 | Dec 23 | Healer Toolset | 2026.12.23.15 | Live numbers box as a column and as a strip, and dragging it | Works |  |
| 394 | Dec 23 | Healer Toolset | 2026.12.23.15 | A tracker's Trigger list offers your own effects and counts down | Works |  |
| 395 | Dec 23 | Healer Toolset | 2026.12.23.15 | A tracker "On the enemy" shows a dash with no enemy | Works |  |
| 396 | Dec 23 | Healer Toolset | 2026.12.23.14 | Settings page: Reset places sits next to Move my boxes at the top | Works |  |
| 397 | Dec 23 | DPS Toolset | 2026.12.23.12 | Settings page: Reset places sits next to Move my boxes at the top | Works |  |
| 398 | Dec 23 | Crash Recorder (retired) | 2026.12.23.02 | /crashrec shows its version and "No freezes" | Works |  |
| 399 | Dec 23 | Account Sync | 2026.12.23.02 | A copy that reloads shows its report afterwards | Works |  |
| 400 | Dec 23 | Inventory Toolset | 2026.12.23 | The browser window refreshes after moving an item | Works |  |
| 401 | Dec 23 | Quality of Life | 2026.12.23 | House editor opens and moves an item | Works |  |
| 402 | Dec 24 | Quality of Life | 2026.12.23.14 | Pet and companion come back after a trial and a trip home | **Fault** | They did not come back; fixed in 2026.12.24.01 |
| 403 | Dec 24 | Command Center | 2026.12.23.03 | Strip counts and tiles show the right numbers | Works |  |
| 404 | Dec 24 | Quality of Life | 2026.12.23.08 | Run Scorecard: a report button under each boss name looks right, opens the report, scrolling works | Works |  |
| 405 | Dec 24 | Guild Toolset | 2026.12.23.08 | Crier: a message added late no longer posts all its turns close together | Works |  |
| 406 | Dec 24 | Performance Toolset (retired) | 2026.12.23.07 | Record a reload | **Fault** | The load took 49 s and ended in a disconnect; fixed in 2026.12.24.01 |
| 407 | Dec 24 | Quality of Life | 2026.12.24.01 | Pet and companion out, enter a trial, port to a house, then to a zone: both come back | Works |  |
| 408 | Dec 24 | Character Toolset | 2026.12.24.01 | /fct: hovering a cell shows its tip and lights the row | Works |  |
| 409 | Dec 24 | Character Toolset | 2026.12.24.01 | /fct: left-click a pick or note cell, right-click a row for the menu, totals row does nothing | Works |  |
| 410 | Dec 24 | LibFury | 2026.12.24.01 | Fury windows: drag an edge and a corner, the pointer changes, the window resizes and keeps its size | Works |  |
| 411 | Dec 24 | Performance Toolset (retired) | 2026.12.24.01 | Record a reload runs through with no disconnect; Fury addons 6,130 to 5,103 ms | Works |  |
| 412 | Dec 24 | LibFury | 2026.12.24.03 | Every kind of Fury button lights up on hover and shows its tip | Works |  |
| 413 | Dec 24 | LibFury | 2026.12.24.03 | Every kind of Fury button clicks (tabs, drop-downs, sort headers) | Works |  |
| 414 | Dec 24 | LibFury | 2026.12.24.03 | Red buttons and greyed-out buttons look and act right | Works |  |
| 415 | Dec 24 | Inventory Toolset | 2026.12.24.02 | Coin pop-up follows the Account filter and names the account | Works |  |
| 416 | Dec 24 | Inventory Toolset | 2026.12.24.02 | Currency icons in the pop-up and the Summary table | Works |  |
| 417 | Dec 24 | Armory Toolset | 2026.12.24.02 | Side window at the inventory shows Gear sets and sits where it was | Works |  |
| 418 | Dec 24 | Quality of Life | 2026.12.24.03 | Type DESTROY for me fills the word in; nothing is destroyed until the button is pressed | Works |  |
| 419 | Dec 24 | Guild Toolset | 2026.12.24 | Export window resizes and keeps its size | Works |  |
| 420 | Dec 24 | Account Sync | 2026.12.24 | Window resizes and keeps its size | Works |  |
| 421 | Dec 24 | LibFury | 2026.12.24.13 | Title-bar icons of all Fury windows click | Works |  |
| 422 | Dec 24 | LibFury | 2026.12.24.13 | Role and window tabs click | Works |  |
| 423 | Dec 24 | Guild Toolset, Armory Toolset, Character Toolset, Quality of Life | 2026.12.24 | List headers sort and show their tip | Works |  |
| 424 | Dec 24 | Guild Toolset | 2026.12.24 | Footer buttons, date picker, calendar cells, mouse wheel on the bank report | Works |  |
| 425 | Dec 24 | Quality of Life | 2026.12.24 | Select all and Select none at deconstruct, chat window scroll bars | Works |  |
| 426 | Dec 24 | Inventory Toolset | 2026.12.24 | Type buttons and mouse wheel | Works |  |
| 427 | Dec 24 | Account Sync | 2026.12.24 | Part boxes click | Works |  |
| 428 | Dec 24 | Crash Recorder (retired) | 2026.12.24 | /crashrec window clicks | Works |  |
| 429 | Dec 24 | LibFury | 2026.12.24.11 | Search box on the Fury settings pages | **Fault** | A Lua error while typing; fixed in 2026.12.24.14 |
| 430 | Dec 24 | Quality of Life | 2026.12.24.12 | Skill bars: drag a skill to another slot | Works |  |
| 431 | Dec 24 | Quality of Life | 2026.12.24.12 | Skill bars: drag a skill from the front bar to the back bar | Works |  |
| 432 | Dec 24 | Quality of Life | 2026.12.24.12 | Skill bars: drag a skill off the bar | Works |  |
| 433 | Dec 24 | Quality of Life | 2026.12.24.12 | Skill bars: right-click > Remove | Works |  |
| 434 | Dec 24 | Quality of Life | 2026.12.24.13 | Lock skills on the bars: no drag, drop or right-click while on, works again when off | Works |  |
| 435 | Dec 24 | Guild Toolset | 2026.12.24.06 | Recruit > Applications: invited people read "Pending (invited)" and count as pending | Works |  |
| 436 | Dec 24 | Guild Toolset | 2026.12.24.07 | Recruit > Applications: Guild button lists all guilds; Accept all pending says so when there is nothing to accept | Works |  |
| 437 | Dec 24 | Guild Toolset | 2026.12.24.08 | Recruit > Applications: sort by Applied both ways, pending people stay on top | Works |  |
| 438 | Dec 25 | LibFury | 2026.12.24.14 | Search box on a Fury settings page: only fitting boxes stay and open, Esc brings all back | Works |  |
| 439 | Dec 25 | LibFury | 2026.12.24.15 | Colors in /fcheck | Works |  |
| 440 | Dec 25 | Quality of Life | 2026.12.24.05 | House lights: pick a range | Works |  |
| 441 | Dec 25 | Quality of Life | 2026.12.24.06 | House lights: change one mat by hand, the switch shows off, one click puts it back and chat names it | Works |  |
| 442 | Dec 25 | Armory Toolset | 2026.12.24.03 | Move my boxes shows the load checklist as a sample; the next load opens where it was dropped | Works |  |
| 443 | Dec 25 | Character Toolset | 2026.12.24.05 | Auto Export: Export to Excel in game makes the file through the Windows task | Works |  |
| 444 | Dec 25 | LibFury | 2026.12.25.02 | Recorded login after the login-cost work: Fury addons 5,103 to 3,070 ms, no errors | Works |  |
| 445 | Dec 25 | LibFury | 2026.12.25.02 | Role boxes show after a role change | Works |  |
| 446 | Dec 25 | LibFury | 2026.12.25.02 | A window's edges still resize it | Works |  |
| 447 | Dec 25 | All addons | 2026.12.25 | Full restart and reload with 13 new Start here guides: no Fury errors in the log | Works |  |
| 448 | Dec 25 | Tank Toolset | 2026.12.24.05 | Battle HUD: Alerts mode and Lines mode | Works |  |
| 449 | Dec 25 | Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.24 | Battle HUD: outline in the color of the role | Works |  |
| 450 | Dec 25 | Healer Toolset | 2026.12.24.04 | Parts of a fight | Works |  |
| 451 | Dec 25 | Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.24 | Move my boxes and Reset places | Works |  |
| 452 | Dec 25 | All addons | 2026.12.25 | All Start here guides read and looked over | Works |  |
| 453 | Dec 25 | Addon Test Bench | helper .exe | The Windows checker downloads and opens in Edge | Works |  |
| 454 | Dec 25 | Addon Test Bench | 2026.12.25.01 | Code check view in game, helper notice shows | Works |  |
| 455 | Dec 25 | Tank Toolset | 2026.12.25 | Battle HUD in a boss fight: taunt list, Battle Box, Meter and Enemy debuffs all move | Works |  |
| 456 | Dec 25 | Tank Toolset | 2026.12.25 | A boss fight of 2:44 is kept with its tank lines | Works |  |
| 457 | Dec 25 | Quality of Life | 2026.12.25.06 | House editor: Snap on a linked group | Works |  |
| 458 | Dec 25 | Quality of Life | 2026.12.25.09 | Settings page after the big files were split | Works |  |
| 459 | Dec 25 | Quality of Life | 2026.12.25.09 | House editor tabs after the split | Works |  |
| 460 | Dec 25 | Quality of Life | 2026.12.25.09 | Group Finder window and strip after the split | Works |  |
| 461 | Dec 25 | Tank Toolset | 2026.12.25 | Keep a solo boss fight | **Fault** | A Lua error, three times; fixed in LibFury 2026.12.25.08 |
| 462 | Dec 25 | Healer Toolset | 2026.12.25.02 | Casts count only skills that went off: Tidal Chakram 10 casts for 10 | Works |  |
| 463 | Dec 25 | Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.25 | Group lines are invisible when alone | Works |  |
| 464 | Dec 25 | Quality of Life | 2026.12.25 | Companion shows its owner's name in the group frames | Works |  |
| 465 | Dec 25 | Guild Toolset | 2026.12.25 | History saved in the tight form: file down from 6.6 to 4.56 MB, no errors | Works |  |
| 466 | Dec 25 | Guild Toolset | 2026.12.25.01 | Keep events for 180 days, log goes past 20,000 events | Works |  |
| 467 | Dec 25 | Tank Toolset | 2026.12.25 | One boss fight lands on the Fights tab with no error | Works |  |
| 468 | Dec 25 | Tank Toolset | 2026.12.25 | Enemy debuffs box grows over Set timers | **Fault** | It hid the last lines; fixed in LibFury 2026.12.25.09 |
| 469 | Dec 26 | Tank Toolset | 2026.12.25.03 | Enemy debuffs grows and Set timers slides down, 15 rows readable | Works |  |
| 470 | Dec 26 | Quality of Life | 2026.12.26.02 | Extra chat windows and Loot history match the main chat's background, also after a reload | Works |  |
| 471 | Dec 26 | LibFury | 2026.12.26.02 | Role boxes look right in a fight and after a role change; fight start 114 to 53 ms | Works |  |
| 472 | Dec 26 | Quality of Life, Addon Test Bench | 2026.12.26.06 | Panel button and settings box open the checker | Works |  |
| 473 | Dec 26 | Addon Test Bench | 2026.12.26.03 | Overview comes first and a click opens Performance | Works |  |
| 474 | Dec 26 | Quality of Life | 2026.12.26.06 | The quickslot count drops when a potion is used | Works |  |
| 475 | Dec 26 | Quality of Life | 2026.12.26.03 | Group finder window with no groups: the top row icons don't overlap | Works |  |
| 476 | Dec 26 | Quality of Life | 2026.12.26 | House editor > Helpers: tick boxes and drop-down | Works |  |
| 477 | Dec 26 | Quality of Life | 2026.12.26 | House editor: the banker moves without the things linked to them, one Undo brings it back | Works |  |
| 478 | Dec 26 | Inventory Toolset, Account Sync | 2026.12.25 | Button tips show normal text | Works |  |
| 479 | Dec 26 | Guild Toolset | 2026.12.25.04 | Search and reason hints show normal text | Works |  |
| 480 | Dec 26 | Quality of Life | 2026.12.26 | "(daily)" shows in blue in the dungeon list | Works |  |
| 481 | Dec 26 | Quality of Life | 2026.12.26 | Flying in a house: safe fall | Works |  |
| 482 | Dec 26 | Quality of Life | 2026.12.25.06 | Map closes after a travel without asking | Works |  |
| 483 | Dec 26 | Quality of Life | 2026.12.25.06 | Links of containers from the bonus list | Works |  |
| 484 | Dec 26 | Tank Toolset | 2026.12.26 | "What to fix" sits on top of the Fights tab | Works |  |
| 485 | Dec 26 | Addon Test Bench | helper 1.2.3 | Open addon folder with nothing clicked opens AddOns | Works |  |
| 486 | Dec 26 | Addon Test Bench | helper 1.2.3 | All addons checked, then read in game: reasons read well, count line clear | Works |  |
| 487 | Dec 26 | Guild Toolset | 2026.12.26.01 | Raffle tab after the files were split | Works |  |
| 488 | Dec 26 | Guild Toolset | 2026.12.26.01 | Events tab after the files were split | Works |  |
| 489 | Dec 26 | Guild Toolset | 2026.12.26.01 | Trader tab after the files were split | Works |  |
| 490 | Dec 26 | Guild Toolset | 2026.12.26.01 | Recruit tab after the files were split | Works |  |
| 491 | Dec 26 | Guild Toolset | 2026.12.26.01 | Raffle and Recruiting settings look as before | Works |  |
| 492 | Dec 26 | Healer Toolset | 2026.12.25 | Three healer boss fights: no error in the log | Works |  |
| 493 | Dec 26 | Healer Toolset | 2026.12.25 | "Your shields" and who was missed are recorded right in three saved fights | Works |  |
| 494 | Dec 26 | Quality of Life | 2026.12.25.11 | Companion bar moves in a fight | Works |  |
| 495 | Dec 26 | Tank Toolset | 2026.12.26 | Tank numbers compared with the game's own encounter log of the same fights | **Fault** | Hits blocked and debuffs per boss were off; fixed in Tank 2026.12.26.01 |
| 496 | Dec 26 | Character Toolset | 2026.12.26.02 | Weekly tab shows Done under the right trial | Works |  |
| 497 | Dec 26 | Guild Toolset | 2026.12.26.02 | Saved messages page and its settings | Works |  |
| 498 | Dec 26 | Guild Toolset | 2026.12.26.02 | Guild mail row buttons, Edit > Replace mail | Works |  |
| 499 | Dec 26 | Guild Toolset | 2026.12.26.03 | Weekly calendar mail stays at 700 letters or less and says which empty days it left out | Works |  |
| 500 | Dec 26 | Inventory Toolset | 2026.12.26.04 | Summary for All accounts | Works |  |
| 501 | Dec 26 | Inventory Toolset | 2026.12.26.04 | Stealth mode hides the chosen accounts | Works |  |
| 502 | Dec 26 | Inventory Toolset | 2026.12.26.04 | Window opens beside the Furniture Vault | Works |  |
| 503 | Dec 26 | Quality of Life | 2026.12.26 | House editor: a second Snap press says in chat what it does | Works |  |
| 504 | Dec 26 | Guild Toolset | 2026.12.26.04 | Saved messages list stays under the top bar when scrolled and after resizing | Works |  |
| 505 | Dec 26 | Quality of Life | 2026.12.26.09 | Crafting orders: an order with only an enchantment is read, made and mailed | Works |  |
| 506 | Dec 27 | Quality of Life | 2026.12.26.07 | Group finder: the last boss group blinks and alerts | Works |  |
| 507 | Dec 27 | Quality of Life | 2026.12.26.07 | Group finder: the word filter hides groups | Works |  |
| 508 | Dec 27 | Quality of Life | 2026.12.27.02 | Extra windows and Loot history stay as dark as the main chat, with the mouse on it and at rest | Works |  |
| 509 | Dec 27 | Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.27.02 | Crux on an Arcanist: counts on a dummy match what happened | Works |  |
| 510 | Dec 27 | Tank Toolset | 2026.12.27 | Hits blocked match the encounter log | Works |  |
| 511 | Dec 27 | Healer Toolset | 2026.12.27 | Keep box matches the encounter log | Works |  |
| 512 | Dec 27 | Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.27 | Charges count matches the encounter log | Works |  |
| 513 | Dec 27 | DPS Toolset | 2026.12.27.04 | Beam casts compared with the encounter log: 8 cast, 7 counted | **Fault** | The opening cast was missed; fixed in LibFury 2026.12.27.06 |
| 514 | Dec 27 | Addon Test Bench | 2026.12.27.02 | The first-start pop-up switches from the old addon to the new one | Works |  |
| 515 | Dec 27 | Addon Test Bench | 2026.12.27.02 | Code check in game shows the helper's list and "Helper 1.3.1 is out" | Works |  |
| 516 | Dec 27 | Addon Test Bench | 2026.12.27.02 | An old recording came over to the new addon | Works |  |
| 517 | Dec 27 | LibFury, Tank Toolset, Healer Toolset, DPS Toolset | 2026.12.27 | Test round of the role toolsets for the Tuesday release | Works |  |
| 518 | Dec 27 | Fury's Tools (Windows) | 0.5.0 | Download in Edge and Chrome, Set it up, both shortcuts, no Windows warning on later starts | Works |  |
| 519 | Dec 27 | Fury's Tools (Windows) | 0.5.0 | Account Sync preview is the same as the old helper's on real accounts: 28 files, 9 accounts | Works |  |
| 520 | Dec 27 | Fury's Tools (Windows) | 0.5.0 | Test bench: Open and Check | Works |  |
| 521 | Dec 27 | Fury's Tools (Windows) | 0.5.0 | Open board | Works |  |
| 522 | Dec 27 | Fury's Tools (Windows) | 0.5.0 | Excel export: headings | **Fault** | In row 2; always row 1 since 0.6.1 |
| 523 | Dec 27 | Fury's Tools (Windows) | 0.6.2 | Uninstall | Works |  |
| 524 | Dec 27 | Fury's Tools (Windows) | 0.6.2 | Desktop shortcut icon | **Fault** | Wrong icon; fixed in 0.6.3 |
| 525 | Dec 27 | Fury's Tools (Windows) | 0.6.3 | Icons, after an uninstall with Auto Export on | Works |  |
| 526 | Dec 27 | Fury's Tools (Windows) | 0.6.3 | Character Excel export, headings in row 1 | Works |  |
| 527 | Dec 27 | Fury's Tools (Windows) | 0.6.3 | Auto Export turned on and wrote its file | Works |  |
| 528 | Dec 27 | Fury's Tools (Windows) | 0.6.3 | Set it up while Auto Export runs | **Fault** | "still open"; fixed in 0.6.4 |
| 529 | Dec 27 | Fury's Tools (Windows) | 0.6.4 | Check for updates from 0.6.3 to 0.6.4, Auto Export started again by itself | Works |  |
| 530 | Dec 27 | LibFury, Guild Toolset, Quality of Life, Armory Toolset, Command Center, Inventory Toolset | 2026.12.27.07 | Round after repeated code was merged, first parts | Works |  |
| 531 | Dec 27 | Armory Toolset | 2026.12.27 | Load a build with the load checklist open at the bank | **Fault** | An extra "Finish build" pop-up; now quiet and a switch, 2026.12.27.06 |

## Week of Dec 14, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 247 | Dec 14 | Guild Toolset | 2026.12.13.26 | Trader tab: projected week | **Fault** | No column for deposits; added in 2026.12.14.01 |
| 248 | Dec 14 | Quality of Life | 2026.12.14.02 | Chat windows: 1,000 lines, 48 hours and a scroll bar | Works |  |
| 249 | Dec 14 | Guild Toolset | 2026.12.14.01 | Trader tab: projected week with deposits | Works |  |
| 250 | Dec 14 | Guild Toolset | 2026.12.14.01 | Trader tab: last column | **Fault** | Cut at the window edge; fixed in 2026.12.14.02 |
| 251 | Dec 14 | Quality of Life | 2026.12.14.03 | Side panel: new companion icon | Works |  |
| 252 | Dec 14 | Quality of Life | 2026.12.14.05 | Side panel: Tools button | Works |  |
| 253 | Dec 14 | Quality of Life | 2026.12.14.05 | Side panel: Emotes button and favorites | Works |  |
| 254 | Dec 14 | Quality of Life | 2026.12.14.08 | Chat windows: scroll bar in a tab with long lines | **Fault** | No bar; fixed in 2026.12.14.09 |
| 255 | Dec 14 | Quality of Life | 2026.12.14.10 | Gear check | **Fault** | A stray letter in the text, one set missed; fixed in 2026.12.14.12 and .13 |
| 256 | Dec 14 | Quality of Life | 2026.12.14.14 | Gear check, with the rule for a mythic | Works |  |
| 257 | Dec 14 | Quality of Life | 2026.12.14.11 | Quickslot picker, two per line | Works |  |
| 258 | Dec 14 | Quality of Life | 2026.12.14.08 | Side panel: buttons A to Z | Works |  |
| 259 | Dec 14 | Quality of Life | 2026.12.14.07 | Skill bars: skill styles on the icons | Works |  |
| 260 | Dec 14 | Quality of Life | 2026.12.14.07 | Skill bars: mark on toggled skills | Works |  |
| 261 | Dec 14 | Quality of Life | 2026.12.14.07 | Skill bars: Timer look | Works |  |
| 262 | Dec 14 | Quality of Life | 2026.12.14.07 | Skill bars: loop on a ready ultimate | Works |  |
| 263 | Dec 14 | Quality of Life, LibFury | 2026.12.14.14 | Move my windows: leaving with Esc | **Fault** | Left windows unlocked; reworked |
| 264 | Dec 14 | Quality of Life, LibFury | 2026.12.14.15 | Move my windows: first rework | **Fault** | Kicked from the game by a message limit; taken back the same hour |
| 265 | Dec 14 | Quality of Life, LibFury | 2026.12.14.16 | Move my windows: opening | **Fault** | No cursor; fixed in 2026.12.14.17 |
| 266 | Dec 14 | Guild Toolset | 2026.12.14.04 | Applications: welcome for several picked rows | **Fault** | Named only one; fixed in 2026.12.14.05 |
| 267 | Dec 14 | Quality of Life | 2026.12.14.19 | Armory style: saving a build inside a house | **Fault** | Saved "no pet"; fixed in 2026.12.14.21 |
| 268 | Dec 14 | Quality of Life | 2026.12.14.18 | Group frames: right-click opens the game's member menu | Works |  |
| 269 | Dec 14 | Quality of Life | 2026.12.14.19 | Skill bars: werewolf skills show | Works |  |
| 270 | Dec 14 | Quality of Life | 2026.12.14.21 | Armory style: pet kept when saved inside a house | Works |  |
| 271 | Dec 14 | Quality of Life | 2026.12.14.22 | Armory style: current build found on an Arcanist | Works |  |
| 272 | Dec 15 | Armory Toolset | 2026.12.15.45 | Reload crash while the saved file was 2.3 MB | **Fault** | Game crash; the file was shrunk to 82 KB in 2026.12.15.48, cause never proven |
| 273 | Dec 15 | Armory Toolset | 2026.12.15.48 | Gear sets: Store 3 sets in the bank | Works |  |
| 274 | Dec 15 | Armory Toolset | 2026.12.15.48 | Gear sets: Wear a whole group | Works |  |
| 275 | Dec 15 | Armory Toolset | 2026.12.15.48 | Saved file shrunk from 2.3 MB to 82 KB | Works |  |
| 276 | Dec 16 | Quality of Life | 2026.12.17 | Group frame mark for Ring of the Pale Order: which game events the ring sends | **Fault** | Nothing others can read; left out |
| 277 | Dec 17 | Quality of Life, LibFury | 2026.12.17.01 | Deconstruct: Traits to keep list | **Fault** | Kept only one trait; fixed in 2026.12.17.02 |
| 278 | Dec 18 | LibFury, Quality of Life, Guild Toolset | 2026.12.18.02 | Auto invite: several code ads (add, edit, copy, delete) | Works |  |
| 279 | Dec 18 | Guild Toolset | 2026.12.18.03 | Guild bank junk: mark items and clear them out | Works |  |
| 280 | Dec 18 | Tank Toolset | 2026.12.18.02 | Renamed to Tank Toolset: still loads with its saved data | Works |  |
| 281 | Dec 18 | Armory Toolset | 2026.12.18 | Unshare on two shared builds | **Fault** | They landed on the wrong character; fixed in 2026.12.19.01 |
| 282 | Dec 18 | Guild Toolset | 2026.12.19.03 | ESO Logs report text with fill-in tags | **Fault** | The site leaves them as plain text; dropped |
| 283 | Dec 19 | Quality of Life | 2026.12.18 | Loot history window, and hiding the game's own loot list | Works |  |
| 284 | Dec 19 | Quality of Life | 2026.12.18 | Right-click links to open windows in chat | Works |  |
| 285 | Dec 19 | Quality of Life | 2026.12.18 | Chat settings are sent again after a change | Works |  |
| 286 | Dec 19 | Quality of Life | 2026.12.18 | Fence: the assistant opens the right store page | Works |  |
| 287 | Dec 19 | Command Center | 2026.12.19.04 | Theme box and language files: addon loads and works | Works |  |
| 288 | Dec 19 | LibFury, Command Center, Armory Toolset | 2026.12.19 builds | Texts moved to language files: no raw labels anywhere after a full restart | Works |  |
| 289 | Dec 19 | Armory Toolset | 2026.12.19.10 | Start here in Russian | Works |  |
| 290 | Dec 19 | LibFury, Command Center, Armory Toolset | 2026.12.19 builds | Windows in Russian | **Fault** | Some words cut or still English; fixed in LibFury 2026.12.19.04 and the builds after it |
| 291 | Dec 19 | Crash Recorder (retired) | 2026.12.16.01 | Kicked for standing still is told apart from a crash ("19 minutes") | Works |  |
| 292 | Dec 19 | Account Sync | 2026.12.19.03 | Guild Toolset settings on the other accounts | **Fault** | Not copied; built in 2026.12.19.04 |
| 293 | Dec 19 | Armory Toolset | 2026.12.19.24 | Scribing at an altar, from a build's side window | Works |  |
| 294 | Dec 19 | Armory Toolset | 2026.12.19.24 | Scribing step in the load checklist | Works |  |
| 295 | Dec 19 | Armory Toolset | 2026.12.19.24 | Tooltip of a scribed skill shows the saved scripts | Works |  |
| 296 | Dec 19 | Armory Toolset | 2026.12.19 | Unshare gives a build back to the character that shared it | Works |  |
| 297 | Dec 19 | Armory Toolset | 2026.12.19.07 | Summon my banker assistant | Works |  |
| 298 | Dec 19 | LibFury, Guild Toolset | 2026.12.19 | Auto invite: only "The event's group" uses the event | Works |  |
| 299 | Dec 19 | Guild Toolset | 2026.12.19.12 | Events: Copy for ESO Logs button | Works |  |
| 300 | Dec 19 | Guild Toolset | 2026.12.19.12 | Guild bank junk: marks go by the item's name | Works |  |
| 301 | Dec 19 | Quality of Life | 2026.12.19.13 | House lights | **Fault** | Lights did not switch, their states have other names; fixed in 2026.12.19.14 |
| 302 | Dec 19 | Quality of Life | 2026.12.19.14 | House lights: side panel switch and the on / off buttons | Works |  |
| 303 | Dec 19 | Quality of Life | 2026.12.19.15 | House lights: furnishings with several stages | **Fault** | The switch said on, the light stayed off; fixed in 2026.12.19.17 |
| 304 | Dec 19 | Quality of Life | 2026.12.19.18 | House lights: furnishings with several stages, dueling mat, weather pieces | Works |  |
| 305 | Dec 20 | Quality of Life | 2026.12.19.21 | Run Scorecard: first real run, Wayrest Sewers I | **Fault** | One boss fight was split and kills were not counted; fixed in 2026.12.19.22 to .24 |
| 306 | Dec 20 | Quality of Life | 2026.12.19.24 | House preview with our pop-up skips on | **Fault** | The game raised an error; fixed in 2026.12.19.25 |
| 307 | Dec 20 | Quality of Life | 2026.12.19.25 | House preview opens with no error from our pop-up skips | Works |  |
| 308 | Dec 20 | Quality of Life | 2026.12.19.25 | Speed: Run Scorecard window, first open 68 ms | Works |  |
| 309 | Dec 20 | Armory Toolset | 2026.12.19.31 | Speed: gear set editor, first open | **Fault** | 261 ms and 154 ms, a hitch; fixed in 2026.12.19.32 |
| 310 | Dec 20 | Guild Toolset | 2026.12.19.14 | Speed: clear guild bank junk, first open 20.5 ms; menu 12.7 ms; bank scan 8 ms | Works |  |
| 311 | Dec 20 | Armory Toolset | 2026.12.19.32 | Speed: gear set editor first open 261 ms before, 4.3 ms after | Works |  |
| 312 | Dec 20 | Quality of Life | 2026.12.20.02 | Group finder window: first look | **Fault** | A click on the top icons hit the drag area; fixed in 2026.12.20.04 |
| 313 | Dec 20 | Quality of Life | 2026.12.20.04 | Group finder: shade behind the window, icons can be clicked | Works |  |
| 314 | Dec 20 | Quality of Life | 2026.12.20.05 | Group finder: title and text colors | **Fault** | Did nothing but click; fixed in 2026.12.20.06 |
| 315 | Dec 20 | Quality of Life | 2026.12.20.06 | Group finder window: list, filters and listing tools | Works |  |
| 316 | Dec 20 | Quality of Life | 2026.12.20.07 | Group finder: Repost a listing with its trial | Works |  |
| 317 | Dec 20 | Guild Toolset | 2026.12.20.02 | Members tab: Add member button | Works |  |
| 318 | Dec 20 | Armory Toolset | 2026.12.20.04 | Banker called by itself after a load | **Fault** | Always failed the first time; fixed in 2026.12.20.05 |
| 319 | Dec 20 | LibFury | 2026.12.20.03 | Start here: Back and Skip buttons | **Fault** | Blank; fixed in 2026.12.20.04 |

## Week of Dec 7, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 136 | Dec 7 | Quality of Life | 2026.12.06 | Armory style: loading a build | **Fault** | "You can't use this collectible" each time; three tries, fixed in 2026.12.07.04 |
| 137 | Dec 7 | Guild Toolset | 2026.12.07.05 | Bank report window for one member | Works |  |
| 138 | Dec 7 | Tank Toolset | 1.0.50 | Tank test window: note and layout | Works |  |
| 139 | Dec 7 | Guild Toolset | 2026.12.07.05 | Guild bank restack: summary window and rescan | Works |  |
| 140 | Dec 7 | Quality of Life | 2026.12.07.04 | Armory style: loading a build, after the fix | Works |  |
| 141 | Dec 7 | All addons | 2026.12.08.01 | Versions of ten addons shown in the game's addon list | Works |  |
| 142 | Dec 8 | Guild Toolset, Character Toolset, Inventory Toolset, Quality of Life, Command Center, Tank Toolset | 2026.12.08.03 | Addon after the big code tidy-up: everything still works | Works |  |
| 143 | Dec 8 | LibFury | 2026.12.08.04 | Addon after the big code tidy-up: everything still works | Works |  |
| 144 | Dec 8 | Inventory Toolset | 2026.12.08.05 | Inventory window | **Fault** | Opened empty; fixed in 2026.12.08.06 |
| 145 | Dec 8 | Inventory Toolset | 2026.12.08.06 | Inventory window: list fills, 4,070 items | Works |  |
| 146 | Dec 8 | Inventory Toolset | 2026.12.08.06 | Item tooltip: one line per place | Works |  |
| 147 | Dec 8 | Inventory Toolset | 2026.12.08.06 | Inventory window: rows | **Fault** | Name and place on top of each other; fixed in 2026.12.08.07 |
| 148 | Dec 8 | Quality of Life | 2026.12.08.03 | Open all | **Fault** | Stopped after the first container; fixed in 2026.12.08.04 |
| 149 | Dec 8 | Inventory Toolset | 2026.12.08.08 | Inventory window in Stealth | Works |  |
| 150 | Dec 8 | Quality of Life | 2026.12.08.04 | Open all goes through every container | Works |  |
| 151 | Dec 8 | Inventory Toolset | 2026.12.08.10 | Inventory window: order of the accounts | **Fault** | Sorted wrong; fixed in 2026.12.08.12 |
| 152 | Dec 8 | Inventory Toolset | 2026.12.08.14 | Inventory window: guild banks | Works |  |
| 153 | Dec 8 | Inventory Toolset | 2026.12.08.15 | Inventory window: Trait list | **Fault** | Closed after each pick; fixed in 2026.12.08.16 |
| 154 | Dec 8 | Quality of Life | 2026.12.08.07 | Stickerbook bind when a vendor opens | **Fault** | Did not bind; fixed in 2026.12.08.10 |
| 155 | Dec 8 | Inventory Toolset | 2026.12.08.16 | Inventory window: lists stay open after a pick | Works |  |
| 156 | Dec 8 | Inventory Toolset | 2026.12.08.20 | Speed recording: inventory window with 5,567 items opens in 0.27 s | Works |  |
| 157 | Dec 8 | Inventory Toolset | 2026.12.08.20 | Speed recording: first item tooltip after a reload, 150 ms | **Fault** | Too slow; prepared ahead since 2026.12.08.22 |
| 158 | Dec 8 | Inventory Toolset | 2026.12.08.22 | Item tooltips after the change | Works |  |
| 159 | Dec 9 | Guild Toolset | 2026.12.08.04 | Guild bank withdrawals in the History tab | **Fault** | Five of one evening were missing; gap check built in 2026.12.09.01 |
| 160 | Dec 9 | Guild Toolset | 2026.12.09.02 | Gap check adds 8,148 missing events with no doubles | Works |  |
| 161 | Dec 9 | Command Center, LibFury | 2026.12.08.04 | Command Center's Addons tab | **Fault** | An error, installed addons shown as not installed; fixed in LibFury 2026.12.09.01 |
| 162 | Dec 9 | Guild Toolset | 2026.12.09.03 | Lists after the gap check | **Fault** | Old hoppers and old alerts came back; fixed in 2026.12.09.04 to .06 |
| 163 | Dec 9 | Command Center, LibFury | 2026.12.09.01 | Command Center's Addons tab, after the fix | Works |  |
| 164 | Dec 9 | Guild Toolset | 2026.12.09.06 | Guild history gap check: finds withdrawals missing from the log | Works |  |
| 165 | Dec 9 | Guild Toolset | 2026.12.09.06 | Events: "Account for &lt;name>" pop-up | **Fault** | The hint covered the box to type in; fixed in 2026.12.09.07 |
| 166 | Dec 9 | Guild Toolset | 2026.12.09.07 | Events: "Account for &lt;name>" pop-up, after the fix | Works |  |
| 167 | Dec 9 | Guild Toolset | 2026.12.09.09 | Anniversaries menu: online members first, named again at their next login | Works |  |
| 168 | Dec 9 | Quality of Life | 2026.12.08.10 | Who pulled in a trial | **Fault** | "12 of 12 at the same moment"; fixed in 2026.12.11.09 |
| 169 | Dec 9 | Quality of Life | 2026.12.09.02 | Who pulled names you on your own pulls | Works |  |
| 170 | Dec 9 | Quality of Life | 2026.12.09.02 | Who pulled when others pull | **Fault** | "couldn't tell"; fixed in 2026.12.11.09 |
| 171 | Dec 10 | All addons | crash hunt | Rolling through many characters with nearly all Fury addons off | **Fault** | The game still crashed, so the addons are not the cause |
| 172 | Dec 10 | Tank Toolset | 2026.12.10.04 | Qualification Card: page 2 Tank stats | Works |  |
| 173 | Dec 10 | Tank Toolset | 2026.12.10.04 | Qualification Card: Copy for Discord gives one post | Works |  |
| 174 | Dec 10 | Tank Toolset | 2026.12.10.04 | Qualification Card: a third full test passed, Expert | Works |  |
| 175 | Dec 10 | Tank Toolset | 2026.12.10.05 | Qualification Card at the 10 minute mark | **Fault** | Opened only after the fight; fixed in 2026.12.10.06 |
| 176 | Dec 10 | Guild Toolset | 2026.12.09.09 | Anniversaries: one member offered twice after a crash | **Fault** | The mark was lost with the crash; fixed in 2026.12.10.04 |
| 177 | Dec 10 | Quality of Life | 2026.12.09.03 | Armory style: loading a build with a saved pet | **Fault** | An error; fixed in 2026.12.10.01 |
| 178 | Dec 10 | All addons | crash hunt | One million caught errors in a row: no crash | Works |  |
| 179 | Dec 10 | Guild Toolset | 2026.12.11.01 | Applications: accept with one click, opened from the status bar | Works |  |
| 180 | Dec 11 | Character Toolset | 2026.12.11.01 | New drop-down lists: bottom buttons | **Fault** | Cut and edge to edge; fixed in 2026.12.11.02 |
| 181 | Dec 11 | Command Center | 2026.12.11.01 | Inbox | **Fault** | An error; fixed in 2026.12.11.02 |
| 182 | Dec 11 | LibFury | 2026.12.11.02 | Drop-down lists with several ticks | **Fault** | Closed after each tick; fixed in 2026.12.11.03 |
| 183 | Dec 11 | LibFury, Guild Toolset, Character Toolset, Command Center, Inventory Toolset, Quality of Life, Tank Toolset | 2026.12.11.03 | New drop-down lists, search boxes, sorting and picking several rows | Works |  |
| 184 | Dec 11 | Command Center, Guild Toolset | 2026.12.11.09 | Anniversaries tile: Open list | **Fault** | An error; fixed in 2026.12.11.10 |
| 185 | Dec 11 | Character Toolset | 2026.12.11.03 | Settings: Characters to track | **Fault** | One account only; fixed in 2026.12.11.04 |
| 186 | Dec 11 | Quality of Life | 2026.12.11.02 | Auto eat picks a food by itself | **Fault** | Tank food on a damage dealer; never picks since 2026.12.11.03 |
| 187 | Dec 11 | Quality of Life | 2026.12.11.06 | Chat windows: a copy of a chat tab in its own window | Works |  |
| 188 | Dec 11 | Quality of Life | 2026.12.11.07 | Chat windows: torn-off look and tab menu | Works |  |
| 189 | Dec 11 | Guild Toolset | 2026.12.11.12 | Members right-click: Say welcome in guild chat | Works |  |
| 190 | Dec 11 | All addons | 2026.12.11 builds | Speed recording: first opening of every window, 0.16 to 0.78 s | Works |  |
| 191 | Dec 11 | Quality of Life | 2026.12.11.08 | Who pulled while gathering | **Fault** | False lines; fixed in 2026.12.11.09 |
| 192 | Dec 11 | Quality of Life | 2026.12.11.09 | Who pulled in a dungeon: names others and the boss, quiet while gathering | Works |  |
| 193 | Dec 11 | Guild Toolset | 2026.12.11.15 | Restack lite mode while depositing | **Fault** | Pulled items back out; taken out in 2026.12.12.01 |
| 194 | Dec 12 | Quality of Life | 2026.12.12.02 | Side panel | **Fault** | Errors; fixed in 2026.12.12.03 |
| 195 | Dec 12 | Guild Toolset | 2026.12.11.15 | Recruiting status bar: click on Ad switches to the next ad | Works |  |
| 196 | Dec 12 | Quality of Life | 2026.12.12.09 | Move my windows: Done button | **Fault** | Only made a sound; fixed in 2026.12.12.10 |
| 197 | Dec 12 | Quality of Life | 2026.12.12.12 | Move my windows: group frames' place | **Fault** | Came back lower when alone; fixed in 2026.12.12.14 |
| 198 | Dec 12 | Quality of Life | 2026.12.12.15 | Chat windows stay up behind the game's menus | Works |  |
| 199 | Dec 12 | Quality of Life | 2026.12.12.19 | Group frames: rows | **Fault** | Texts cut off; two lines since 2026.12.12.20 |
| 200 | Dec 12 | Command Center, LibFury | 2026.12.12.02 | Login with the shared move screen | **Fault** | An error; fixed in 2026.12.12.03 |
| 201 | Dec 12 | Quality of Life, LibFury | 2026.12.12.29 | Move my windows: Esc and Done | **Fault** | Stuck on the move screen; fixed in 2026.12.12.31 |
| 202 | Dec 12 | Quality of Life, LibFury | 2026.12.12.31 | Move my windows: leaving with Esc and Done | Works |  |
| 203 | Dec 12 | Quality of Life | 2026.12.12.27 | Group frames: horn icon in a dungeon | Works |  |
| 204 | Dec 12 | All addons | crash hunt | A full day of towns, banks, trials and dungeons without a crash, Inventory off | Works |  |
| 205 | Dec 12 | Quality of Life | 2026.12.12.31 | Close books: motif books | **Fault** | Page still popped up; own switch in 2026.12.12.32 |
| 206 | Dec 12 | Quality of Life | 2026.12.12.32 | Motif book page closes by itself after learning | Works |  |
| 207 | Dec 12 | Account Sync | 2026.12.11.01 | Chat window and meters on other characters | **Fault** | Not copied; switch built in 2026.12.12.01 |
| 208 | Dec 12 | Account Sync | 2026.12.12.01 | Settings page: switch names | **Fault** | Cut off; fixed in 2026.12.12.02 |
| 209 | Dec 12 | LibFury, Account Sync | 2026.12.12.06 | Pop-up at login | **Fault** | No cursor; fixed in LibFury 2026.12.12.08 |
| 210 | Dec 12 | Quality of Life, LibFury | 2026.12.12.08 | Move my windows opens with the cursor | Works |  |
| 211 | Dec 12 | Guild Toolset | 2026.12.13.01 | Weekly mail: opening the page | **Fault** | An error about a double name; fixed in 2026.12.13.02 |
| 212 | Dec 12 | Guild Toolset | 2026.12.13.01 | Events: Invite online clicked by mistake | **Fault** | Sent invites at once; asks first since 2026.12.13.03 |
| 213 | Dec 12 | Guild Toolset | 2026.12.13.03 | Weekly guild mail arrives exactly as built | Works |  |
| 214 | Dec 12 | Account Sync | 2026.12.12.02 | Applying on another account | **Fault** | A minimap addon was missing from the list; added in 2026.12.12.03 |
| 215 | Dec 12 | Guild Toolset | 2026.12.13.04 | Weekly guild mail: calendar icon and colors in the sent mail | Works |  |
| 216 | Dec 12 | All addons | 2026.12.13 builds | Speed recording: first opening of every window, the board of Character Tracker down from 0.78 to 0.15 s | Works |  |
| 217 | Dec 13 | Inventory Toolset | 2026.12.13.04 | Summary window after the lighter reads | Works |  |
| 218 | Dec 13 | Inventory Toolset | 2026.12.13.04 | Own house furniture counted: 410 pieces | Works |  |
| 219 | Dec 13 | Inventory Toolset | 2026.12.13.04 | Coin tip with every currency | Works |  |
| 220 | Dec 13 | Inventory Toolset | 2026.12.13.04 | Inventory window after a login where nothing changed | **Fault** | Empty; fixed in 2026.12.13.05 |
| 221 | Dec 13 | Inventory Toolset | 2026.12.13.05 | Inventory window fills in under a second: 5,590 items, 1,664,035 pieces | Works |  |
| 222 | Dec 13 | Inventory Toolset | 2026.12.13.05 | Guild bank lines in the inventory window | Works |  |
| 223 | Dec 13 | Inventory Toolset | 2026.12.13.05 | Inventory window: Account and Trait lists filled | Works |  |
| 224 | Dec 13 | Inventory Toolset | 2026.12.13.05 | Inventory window: quality list, gray | **Fault** | Could not be unticked; fixed in 2026.12.13.06 |
| 225 | Dec 13 | Inventory Toolset | 2026.12.13.06 | Inventory window: quality list, gray can be unticked | Works |  |
| 226 | Dec 13 | Inventory Toolset | 2026.12.13.06 | Companion gear | **Fault** | One ring counted three times; fixed in 2026.12.13.07 |
| 227 | Dec 13 | Guild Toolset | 2026.12.13.07 | Weekly mail: agenda look and Preview | Works |  |
| 228 | Dec 13 | LibFury, Quality of Life | 2026.12.13.01 | Settings window menu after building rows in steps | Works |  |
| 229 | Dec 13 | Guild Toolset | 2026.12.13.10 | Trader week tab after storing the weeks once per guild | Works |  |
| 230 | Dec 13 | Guild Toolset | 2026.12.13.11 | Communications page: section buttons | **Fault** | Lines on top of each other; fixed in 2026.12.13.14 |
| 231 | Dec 13 | Guild Toolset | 2026.12.13.12 | Bad Guys: "Blacklisted by" right after login | **Fault** | All unknown; fixed in 2026.12.13.15 |
| 232 | Dec 13 | Guild Toolset | 2026.12.13.15 | Bad Guys: "Blacklisted by" column | Works |  |
| 233 | Dec 13 | Guild Toolset | 2026.12.13.15 | Communications page with its sections | Works |  |
| 234 | Dec 13 | Guild Toolset | 2026.12.13.15 | Auto group: a new run after an earlier one | **Fault** | People who had typed before were skipped; fixed in 2026.12.13.16 and .17 |
| 235 | Dec 13 | Guild Toolset | 2026.12.13.17 | Auto recruit started in a house | **Fault** | The house's zone counted as posted; fixed in 2026.12.13.19 |
| 236 | Dec 13 | LibFury | 2026.12.13.03 | Settings window after the lighter loading: rows and search | Works |  |
| 237 | Dec 13 | Character Toolset | 2026.12.13.02 | Board is up to date after login, opened at the 30 second mark too | Works |  |
| 238 | Dec 13 | Guild Toolset | 2026.12.13.20 | History tab after the lighter loading, no errors | Works |  |
| 239 | Dec 13 | Quality of Life | 2026.12.13.10 | Login after an update with new files | **Fault** | An error until a full restart; guarded in 2026.12.13.11 |
| 240 | Dec 13 | Quality of Life | 2026.12.13.14 | Auto deconstruct and auto refine after a writ | **Fault** | "ran: nothing"; fixed in 2026.12.13.15 |
| 241 | Dec 13 | Guild Toolset | 2026.12.13.19 | Auto recruit: house, delve and public dungeon blocked, a town posts for its zone | Works |  |
| 242 | Dec 13 | Quality of Life, LibFury | 2026.12.13.16 | Auto invite button on the group page | Works |  |
| 243 | Dec 13 | Quality of Life | 2026.12.13.16 | Group frames: horn icon | **Fault** | Lit by other buffs; fixed in 2026.12.13.17 |
| 244 | Dec 13 | Quality of Life, LibFury, Guild Toolset | 2026.12.13.16 | Auto invite: own code ad text | Works |  |
| 245 | Dec 13 | Quality of Life | 2026.12.13.17 | Group frames: false horn icon gone | Works |  |
| 246 | Dec 13 | Guild Toolset | 2026.12.13.25 | History tab title "(1 new)" | **Fault** | Nothing showed where; fixed in 2026.12.13.26 |

## Week of Nov 30, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 81 | Nov 30 | Guild Toolset | 1.34.20 | History tab: paging through categories by clicking | **Fault** | Hard to use; rebuilt in 1.34.21 to 1.34.23 |
| 82 | Nov 30 | Account Sync | 1.0.0 | Applying settings twice in two minutes | **Fault** | Kept finding one part that differs, then the game froze; fixed in 1.0.1 |
| 83 | Dec 1 | Guild Toolset | 1.34.28 | Own history reader (later dropped): last event read is the game's newest, all four kinds | Works |  |
| 84 | Dec 2 | Guild Toolset | 1.34.44 | Raffle confirmation mail for a ticket bought during a batch | **Fault** | No mail was seen; fixed in 1.34.45 |
| 85 | Dec 2 | Quality of Life | 1.0.9 | Auto eat: experience drinks taken for food | **Fault** | Fixed in 1.0.9 |
| 86 | Dec 2 | Quality of Life | 1.0.15 | No food warning on arrival in a trial | Works |  |
| 87 | Dec 2 | Quality of Life | 1.0.15 | Pets and companions put away in a trial, back on leaving | Works |  |
| 88 | Dec 2 | All addons | look test | Settings pages in the new look | **Fault** | Pages shifted and cut off on the right; fixed the same day |
| 89 | Dec 2 | Guild Toolset | 1.34.49 | New look: text boxes, hints, bottom buttons, raffle columns | **Fault** | Outline over the text, cut words, no sorting; fixed in 1.34.50 |
| 90 | Dec 3 | Quality of Life | 1.0.21 | Settings window next to Start here | **Fault** | Two windows where one was meant; made one in 1.0.22 |
| 91 | Dec 3 | Quality of Life | 1.0.23 | Worn native look: buttons, check boxes, lists, edges, font | Works |  |
| 92 | Dec 3 | Command Center | 1.0.17 | Bridge tab | **Fault** | An error; fixed in 1.0.18 |
| 93 | Dec 3 | Command Center | 1.0.19 | Bridge tab: vitals, Needs you, Coming up | Works |  |
| 94 | Dec 3 | Guild Toolset | 1.34.69 | Raffle draw show: Start button | **Fault** | Blurry text; fixed in 1.34.70 and in all addons |
| 95 | Dec 3 | Character Toolset | 1.9.19 | Brag card | **Fault** | Rows showed through; fixed in 1.9.20 |
| 96 | Dec 3 | Quality of Life | 1.0.34 | Skill bars: ultimate numbers | **Fault** | "480/129" ran off the slot; fixed in 1.0.35 |
| 97 | Dec 4 | Inventory Toolset | 1.8.17 | Speed recording: Summary window first opening, 1.8 s | **Fault** | Too slow; 0.5 s since 1.8.18 |
| 98 | Dec 4 | All addons | speed test | Speed recording in a house: seven addons together 4.9 ms a second | Works |  |
| 99 | Dec 4 | Inventory Toolset, Guild Toolset, Quality of Life | 1.8.18 | Speed recording after the fixes: all seven 3.7 ms a second, Summary 1.84 to 0.49 s, Guild Toolset 0.72 to 0.48 s | Works |  |
| 100 | Dec 4 | Character Toolset | 1.9.22 | Speed recording: board first opening 0.83 to 0.42 s | Works |  |
| 101 | Dec 4 | Quality of Life | 1.0.38 | Skill bars: ultimate cost and the shade that fills up | Works |  |
| 102 | Dec 5 | Guild Toolset, LibFury | 1.34.76 | First build on the shared library: title, right-click menus, ticks | Works |  |
| 103 | Dec 5 | Quality of Life | 1.0.40 | Food check reads the right food | Works |  |
| 104 | Dec 5 | Quality of Life | 1.0.40 | Who pulled: a whole trial group named | **Fault** | 12 names in one line; three at most since 1.0.41 |
| 105 | Dec 5 | Quality of Life | 1.0.42 | Auto charge: a sword at 0 charge | **Fault** | Not charged; fixed in 1.0.43 |
| 106 | Dec 5 | Quality of Life | 1.0.43 | Auto charge: weapon charged, crown gems first | Works |  |
| 107 | Dec 5 | Quality of Life | 1.0.43 | Auto charge while dragging the slider | **Fault** | Charged mid drag; fixed in 1.0.45 |
| 108 | Dec 5 | Tank Toolset | 1.0.31 | Three trial boss fights against ESO Logs: damage, healing, shields, blocks, deaths, taunts, debuffs | Works |  |
| 109 | Dec 5 | Tank Toolset | 1.0.31 | Trial boss with phases: "Taunt up 100%" | **Fault** | Really about 50%; fixed in 1.0.32 to 1.0.36 |
| 110 | Dec 5 | Tank Toolset | 1.0.31 | Wipe at 99%: boss marked as died | **Fault** | Fixed in 1.0.32 |
| 111 | Dec 5 | Tank Toolset | 1.0.32 | Time a boss is away is taken off | **Fault** | The boss bar stays; done by frozen health since 1.0.34 |
| 112 | Dec 5 | Tank Toolset | 1.0.36 | Two tanks trading taunts on a dummy-like boss, against the combat log | **Fault** | Swaps showed short drops; fixed in 1.0.37 |
| 113 | Dec 5 | Tank Toolset | 1.0.37 | Two tanks trading taunts: 11 taunts, 3 that did not land, 87% up, same as the log | Works |  |
| 114 | Dec 5 | Tank Toolset | 1.0.37 | Immune count | **Fault** | 2 where the log has 1; fixed in 1.0.38 |
| 115 | Dec 5 | Tank Toolset | 1.0.37 | "No taunt" flash and "Immune" row on screen | Works |  |
| 116 | Dec 5 | Quality of Life | 1.0.45 | Heavy sack looted in combat | **Fault** | Called out 10 seconds late; no longer called out since 1.0.46 |
| 117 | Dec 6 | Guild Toolset, LibFury | 1.34.82 | Start here as a step by step guide | Works |  |
| 118 | Dec 6 | All addons | 1.0.4 round | Start here guides and settings pages after the polish | Works |  |
| 119 | Dec 6 | All addons | 1.0.4 round | Windows opening on top of each other | **Fault** | Some opened behind; fixed in LibFury 1.0.5 |
| 120 | Dec 6 | All addons, LibFury | 1.0.5 | The newest Fury window opens on top | Works |  |
| 121 | Dec 6 | Quality of Life | 1.0.50 | Start here | **Fault** | Closed the main window; fixed in 1.0.51 |
| 122 | Dec 6 | LibFury | 1.0.6 | Resizing windows at the edge | **Fault** | The edge was inside the window; fixed in 1.0.7 |
| 123 | Dec 6 | Quality of Life | 1.0.52 | Friends notification hidden | **Fault** | Lines still showed with a chat addon; fixed in 1.0.55 |
| 124 | Dec 6 | Tank Toolset | 1.0.45 | Qualification Card: a full 10 minute test passed, Advanced | Works |  |
| 125 | Dec 6 | Tank Toolset | 1.0.45 | Qualification Card: look | **Fault** | A solid gold block, a cut word; fixed in 1.0.46 |
| 126 | Dec 6 | Quality of Life | 1.0.56 | Companion summoned inside a dungeon stays out | Works |  |
| 127 | Dec 6 | Tank Toolset | 1.0.48 | Qualification Card: a second full test passed, Expert | Works |  |
| 128 | Dec 6 | Tank Toolset | 1.0.45 | Card No 1 against the combat log: every debuff within 0.2 points | Works |  |
| 129 | Dec 6 | Tank Toolset | 1.0.48 | Card No 2 against the combat log: all 9 lines within 0.5 points | Works |  |
| 130 | Dec 6 | Tank Toolset | 1.0.48 | Qualification Card: a set worn on the back bar | **Fault** | Missing; fixed in 1.0.49 |
| 131 | Dec 6 | Tank Toolset | 1.0.49 | Tank test window: layout | **Fault** | A button out of the window; fixed in 1.0.50 |
| 132 | Dec 6 | Quality of Life | 1.0.55 | Friends notification hidden, after the fix | Works |  |
| 133 | Dec 6 | Quality of Life | 1.0.56 | Stolen loot taken only while hidden | **Fault** | Also taken when not hidden; fixed in 1.0.57 |
| 134 | Dec 6 | Guild Toolset | 1.34.86 | Guild bank restack: first four checks at the bank | Works |  |
| 135 | Dec 6 | Guild Toolset | 1.34.86 | Guild bank restack: button at the bank | **Fault** | No button while there is nothing to do or the switch is off; always shown since 1.34.87 |

## Week of Nov 23, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 14 | Nov 23 | Inventory Toolset | 1.2.2 | Key binding for the windows | **Fault** | None to set; added in 1.2.3 |
| 15 | Nov 23 | Inventory Toolset | 1.3.0 | New dark blue and violet look, first addon | Works |  |
| 16 | Nov 23 | Guild Toolset | 1.18.1 | Recruiting: invite by whispered keyword | **Fault** | Whispers were never matched; fixed in 1.18.2 |
| 17 | Nov 23 | Guild Toolset | 1.18.2 | Search box in the title bar | **Fault** | Hidden under the title glow; fixed in 1.18.3 |
| 18 | Nov 24 | Account Sync | 0.1.3 | Save and load a character build | Works |  |
| 19 | Nov 24 | Account Sync | helper 0.1.4 | Windows helper: Preview and Apply on the real files | **Fault** | Closed by itself, skipped ticked addons, wrote nothing; fixed in helper 0.1.3 to 0.1.5 |
| 20 | Nov 24 | Account Sync | helper 0.1.5 | Windows helper: Apply on 144 real files, main account to nine others | Works |  |
| 21 | Nov 24 | Inventory Toolset | 1.2.3 | Key bindings open the windows | Works |  |
| 22 | Nov 24 | Account Sync | helper 0.1.6 | Windows helper: start | **Fault** | Window stayed hidden; fixed in helper 0.1.7 |
| 23 | Nov 24 | Account Sync | helper 0.1.7 | Windows helper: starts and shows its window | Works |  |
| 24 | Nov 24 | Account Sync | helper 0.1.8 | Windows helper: Preview | **Fault** | Nothing seemed to happen; a pop-up sums it up since helper 0.1.9 |
| 25 | Nov 24 | Account Sync | helper 0.1.9 | Windows helper: Preview shows its summary | Works |  |
| 26 | Nov 24 | Guild Toolset | 1.24.4 | Recruiting tour: arriving while in combat | **Fault** | The trip stopped; fixed in 1.24.5 |
| 27 | Nov 25 | Guild Toolset | 1.29.0 | Raffle: number box for adding and removing tickets | Works |  |
| 28 | Nov 25 | Guild Toolset | 1.30.1 | Raffle and packed history log, before the push | Works |  |
| 29 | Nov 25 | Character Toolset | 1.5.0 | Class tab and Skill points tab | **Fault** | Mastery shown as a rank, double columns; fixed in 1.5.1 |
| 30 | Nov 25 | Character Toolset | 1.5.1 | Public dungeons count: 36 of 36, same as the reference addon | Works |  |
| 31 | Nov 25 | Character Toolset | 1.5.3 | Export asks before the reload | Works |  |
| 32 | Nov 25 | Character Toolset | 1.5.3 | Writs: 0 of 7 on a character that did none | Works |  |
| 33 | Nov 25 | Character Toolset | 1.5.3 | Class mastery and public dungeons | Works |  |
| 34 | Nov 25 | Character Toolset | 1.5.4 | Todo List | **Fault** | 1 character where 19 had writs left; fixed in 1.5.5 |
| 35 | Nov 25 | Inventory Toolset | 1.5.1 | Version in the window titles | **Fault** | Missing; fixed in 1.5.2 |
| 36 | Nov 25 | Inventory Toolset | 1.5.2 | Saved file moved to the packed form: 149 containers, 6,214 lines, 3.33 to 2.45 MB | Works |  |
| 37 | Nov 25 | Inventory Toolset | 1.6.0 | Summary: Find box | Works |  |
| 38 | Nov 25 | Inventory Toolset | 1.6.1 | Summary window with its seven new features | Works |  |
| 39 | Nov 25 | Account Sync | 0.4.0 | Account Sync window, builds and copying in game | Works |  |
| 40 | Nov 25 | Account Sync | helper 0.1.10 | Windows helper with How it works | Works |  |
| 41 | Nov 25 | Account Sync | 0.4.0 | Copying a skill point addon's settings | **Fault** | Broke that addon on the other accounts; never copied since 0.4.1 |
| 42 | Nov 25 | Account Sync | 0.5.0 | Copying a map pin addon's filters | **Fault** | Not copied; fixed in 0.5.1 |
| 43 | Nov 25 | Account Sync | helper 0.2.1 | Windows helper: map pin filters copied | Works |  |
| 44 | Nov 25 | Quality of Life | 0.2.1 | Select all on the deconstruct screens | Works |  |
| 45 | Nov 25 | Quality of Life | 0.2.1 | Fishing: the right bait is picked at each fishing hole | Works |  |
| 46 | Nov 25 | Quality of Life | 0.2.1 | Fishing: Try the alert button, sound and flash | Works |  |
| 47 | Nov 25 | Quality of Life | 0.2.1 | Fishing: "Fish on the line!" alert at a bite | **Fault** | Never went off; fixed in 0.3.1 |
| 48 | Nov 25 | Account Sync | 0.5.6 | Key bindings on other characters of the main account | **Fault** | Missing, the game keeps them per character; switch built in 0.5.7 |
| 49 | Nov 25 | Account Sync | 0.5.7 | Same key bindings on all characters | Works |  |
| 50 | Nov 26 | Quality of Life | 0.5.4 | Handing in writs | **Fault** | Set off the fish alert; fixed in 0.5.5 |
| 51 | Nov 26 | Quality of Life | 0.5.5 | Handing in writs stays quiet | Works |  |
| 52 | Nov 26 | Quality of Life | 0.5.5 | A fishing bite still alerts | Works |  |
| 53 | Nov 26 | Character Toolset | 1.8.4 | Writs handed in | **Fault** | Not shown as Done; fixed in 1.8.5 |
| 54 | Nov 26 | Character Toolset | 1.8.5 | Writs: 6 of 7 stay Done over a logout | Works |  |
| 55 | Nov 26 | Character Toolset | 1.8.5 | Writs: alchemy | **Fault** | Stayed open; fixed the same hour |
| 56 | Nov 26 | Character Toolset | 1.8.5 | Writs: 7 of 7 Done, alchemy too | Works |  |
| 57 | Nov 27 | All addons | build | All addons with the shared menu library as a needed library | Works |  |
| 58 | Nov 27 | Account Sync | 0.6.8 | Auto loot and HUD positions on a new account | **Fault** | Did not stay; fixed in 0.6.9 |
| 59 | Nov 27 | Guild Toolset | 1.34.6 | History log read from the saved file: gaps in the bank history | **Fault** | 14 events missing in one gap; filled by 1.34.8 |
| 60 | Nov 28 | Guild Toolset | 1.34.7 | History hole check on two characters | **Fault** | One stuck guild blocked all; fixed the same night |
| 61 | Nov 28 | Guild Toolset | 1.34.8 | History hole check: every gap of 30 days asked again, rest really were quiet hours | Works |  |
| 62 | Nov 28 | Command Center | 1.0.2 | Strip of icons and pop-up window | Works |  |
| 63 | Nov 28 | Command Center | 1.0.1 | Addon cards | **Fault** | Looked like plain links; status cards since 1.0.2 |
| 64 | Nov 28 | Tank Toolset | 0.1.1 | Tank meter: numbers and regeneration "Stopped" | Works |  |
| 65 | Nov 28 | Tank Toolset | 0.1.1 | Crosshair warning | **Fault** | Never showed; found with a watch command, fixed in 0.1.4 |
| 66 | Nov 28 | Tank Toolset | 0.1.4 | Crosshair warning on a mob without your taunt | Works |  |
| 67 | Nov 28 | Tank Toolset | 0.2.0 | Taunt list: Lost flash on a stolen taunt | Works |  |
| 68 | Nov 28 | Tank Toolset | 0.2.0 | Taunt list: stacks and the Immune message | Works |  |
| 69 | Nov 28 | Tank Toolset | 0.3.0 | Taunt list: dead mobs | **Fault** | Flashed Lost; fixed in 0.4.8 after three tries |
| 70 | Nov 28 | Tank Toolset | 0.4.0 | Tank page: layout | **Fault** | Rows ran together; fixed in 0.4.1 |
| 71 | Nov 28 | Tank Toolset | 0.4.2 | Tank page: Pin button | **Fault** | Page vanished; fixed in 0.4.5 |
| 72 | Nov 28 | Tank Toolset | 0.4.7 | Tank page: champion star values | **Fault** | Shown as 0% or not read; fixed in 0.4.10 |
| 73 | Nov 28 | Tank Toolset | 0.4.8 | Taunt list: no Lost flash on dead mobs or a dummy reset | Works |  |
| 74 | Nov 29 | Tank Toolset | 0.4.10 | Tank page: champion star values, five stars read right | Works |  |
| 75 | Nov 29 | Tank Toolset | 0.4.10 | Tank page, buffs, meter, taunt list and crosshair shown in five pictures | Works |  |
| 76 | Nov 29 | Tank Toolset | 1.0.5 | Six fights against ESO Logs: damage taken, healing and shields | Works |  |
| 77 | Nov 29 | Tank Toolset | 1.0.5 | Six fights against ESO Logs: blocks, heavy attacks, bashes, roll dodges | Works |  |
| 78 | Nov 29 | Tank Toolset | 1.0.5 | Six fights against ESO Logs: taunts and taunt drops | Works |  |
| 79 | Nov 29 | Tank Toolset | 1.0.5 | Six fights against ESO Logs: resources | Works |  |
| 80 | Nov 29 | Guild Toolset | 1.34.13 | Raffle draw show live on a stream | **Fault** | Window closed, one winner shown; fixed and a rehearsal mode added |

## Week of Nov 16, 2026

| No. | Date | Addon | Version | What was tested | Result | What was wrong, and the fix |
|---:|---|---|---|---|---|---|
| 1 | Nov 18 | Guild Toolset | 0.4.x | Game's own API version number read in game and matched to the addon | Works |  |
| 2 | Nov 22 | Inventory Toolset | 1.2.0 | Summary window: labels, Mythic quality, currencies | **Fault** | Labels in the wrong place, Mythic missing; fixed in 1.2.1 |
| 3 | Nov 22 | Guild Toolset | 1.11.0 | Events tab: pasted sign-ups, name matching, wrong role flag | Works |  |
| 4 | Nov 22 | Guild Toolset | 1.15.0 | Group Finder listing from a pasted event: title | **Fault** | Refused for an emoji, then for a wrong check; fixed in 1.13.3 and 1.15.1 |
| 5 | Nov 22 | Guild Toolset | 1.16.1 | Group Finder listing: champion points | **Fault** | Left unticked; fixed in 1.16.2 to 1.16.4 |
| 6 | Nov 22 | Guild Toolset | 1.16.3 | Group Finder listing: title, description, playstyle, voice and 2/2/8 roles | Works |  |
| 7 | Nov 22 | Guild Toolset | 1.16.4 | Group Finder listing: title with VOICE REQUIRED | **Fault** | The game refused more than five words; fixed in 1.16.5 |
| 8 | Nov 22 | Guild Toolset | 1.16.5 | Group Finder listing: 160 champion points ticked | Works |  |
| 9 | Nov 22 | Guild Toolset | 1.16.6 | Group Finder listing: a Normal trial | **Fault** | Listed as Veteran; fixed in 1.16.8 |
| 10 | Nov 22 | Guild Toolset | 1.16.8 | Group Finder listing: a Normal trial is listed as Normal | Works |  |
| 11 | Nov 22 | Guild Toolset | 1.16.8 | Group Finder listing: a Veteran trial | **Fault** | The game raised an error; fixed in 1.16.9 |
| 12 | Nov 22 | Guild Toolset | 1.16.9 | Group Finder listing: points, title, voice, playstyle, roles, Normal and Veteran | Works |  |
| 13 | Nov 22 | Guild Toolset | 1.16.11 | Events tab as a whole, before the ESOUI upload | Works |  |
