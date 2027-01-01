// The list of tools: one entry per addon, with the buttons it gets.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows.Forms;

namespace FurysTools
{
    // How a tool's run ended: the line to show, and the file to open when it worked.
    sealed class Outcome
    {
        public bool Ok;
        public string Text, File;

        public static Outcome Done(string text, string file) { return new Outcome { Ok = true, Text = text, File = file }; }
        public static Outcome Failed(string text) { return new Outcome { Text = text }; }
    }

    // A reason for the player, not a fault in the program.
    sealed class ToolProblem : Exception
    {
        public ToolProblem(string text) : base(text) { }
    }

    // One button of a tool.
    sealed class ToolAction
    {
        public string Id, Button, Tip;
        public Func<Places, Outcome> Run;   // makes a file and opens it
        public Func<Form> Window;           // or the tool has a window of its own
    }

    sealed class Tool
    {
        public string Id, Name, About;
        public string Addon, AddonName, AddonPage;   // the addon it reads from; null when it needs none
        public ToolAction[] Actions = new ToolAction[0];
        public Func<bool> IsOnNow;                   // set when the tool runs by itself: is it on in Windows?
        public Action<bool> Switch;                  // and what turns it on or off there
        public Action TurnOff;                       // more to stop when the player takes the tool off their list
        public Func<string> Note = () => "";         // a second line about it, "\n" first

        public bool AddonMissing { get { return Addon != null && !Places.HasAddon(Addon); } }
    }

    static class Suite
    {
        static string Page(int id) { return "https://www.esoui.com/downloads/info" + id; }

        public static readonly Tool[] Tools =
        {
            new Tool
            {
                Id = "account-sync", Name = "Account Sync",
                About = "Copies your addon settings to your other accounts, with a backup first.",
                Actions = new[]
                {
                    new ToolAction { Id = "account-sync", Button = "Open", Window = () => new SyncWindow(),
                        Tip = "Opens Account Sync in its own window. Nothing is copied until you have seen the preview and press Apply." }
                }
            },
            new Tool
            {
                Id = "bench", Name = "Addon Test Bench",
                About = "Checks addon files for mistakes and lists what to fix. It never changes them.",
                Actions = new[]
                {
                    new ToolAction { Id = "bench", Button = "Open", Window = () => new FurysAddonChecker.MainWindow("", "") { Text = FurysAddonChecker.Program.Title },
                        Tip = "Opens the Test Bench in its own window." },
                    new ToolAction { Id = "no-game-test", Button = "Test without the game", Window = () => new NoGameWindow(),
                        Tip = "Experimental. Runs an addon with the game closed: logs in, uses its settings, chat commands and windows, and tells what went wrong." }
                }
            },
            new Tool
            {
                Id = "character", Name = "Character Toolset",
                About = "Every account's characters on one board in your browser, or in one Excel file. No game needed.",
                Addon = "FurysCharacterTracker", AddonName = "Fury's Character Toolset", AddonPage = Page(5078),
                Actions = new[]
                {
                    new ToolAction { Id = "character-board", Button = "Open board", Run = CharacterTools.Board,
                        Tip = "Builds the character board from your last login and opens it in your browser." },
                    new ToolAction { Id = "character-excel", Button = "Export to Excel", Run = CharacterTools.Excel,
                        Tip = "Saves ESO Characters with today's date in your Exports folder and opens it." }
                }
            },
            new Tool
            {
                Id = "auto-export", Name = "Character Toolset Auto Export",
                About = "Saves ESO Characters.csv in your Exports folder by itself after you click Export to Excel in game.",
                Addon = "FurysCharacterTracker", AddonName = "Fury's Character Toolset", AddonPage = Page(5078),
                IsOnNow = () => AutoExport.IsOn, Switch = AutoExport.Switch, Note = () => AutoExport.Note
            },
            new Tool
            {
                Id = "chat", Name = Chat.ToolName,
                About = "Your chat, loot and runs from every account, in one file that keeps growing.",
                IsOnNow = () => Chat.IsOn, Switch = Chat.Switch, Note = () => Chat.Note,
                Actions = new[]
                {
                    new ToolAction { Id = "chat", Button = "Open", Window = () => new ChatWindow(),
                        Tip = "Opens the page: search, tick what you want to see, copy or save it as text." },
                    new ToolAction { Id = "chat-settings", Button = "Settings", Window = () => new ChatSettingsWindow(),
                        Tip = "What goes in the file, hidden tells and the weekly copy." }
                }
            },
            new Tool
            {
                Id = "calendar", Name = "Guild Toolset Calendar Helper",
                About = "Brings your guild's sesh calendar into Guild Toolset's Calendar tab.",
                Addon = Calendar.Addon, AddonName = "Fury's Guild Toolset", AddonPage = Page(5063),
                TurnOff = () => Calendar.RunByItself(false), Note = () => Calendar.Note,
                Actions = new[]
                {
                    new ToolAction { Id = "calendar", Button = "Open", Window = () => new CalendarWindow(),
                        Tip = "Opens the Calendar Helper in its own window: read sesh now, sign in for sign-ups, or let it run by itself." }
                }
            },
            new Tool
            {
                Id = "inventory", Name = "Inventory Toolset",
                About = "Every item you own in one Excel file. In game, click Prepare the Excel file first.",
                Addon = "FurysInventoryLedger", AddonName = "Fury's Inventory Toolset", AddonPage = Page(5099),
                Actions = new[]
                {
                    new ToolAction { Id = "inventory-excel", Button = "Export to Excel", Run = InventoryTools.Excel,
                        Tip = "Saves ESO Inventory with today's date in your Exports folder and opens it." }
                }
            }
        };

        public static ToolAction FindAction(string id)
        {
            return Tools.SelectMany(t => t.Actions).FirstOrDefault(a => string.Equals(a.Id, id, StringComparison.OrdinalIgnoreCase));
        }
    }
}
