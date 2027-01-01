// Chat and events: one file with your chat and what happened in game, from every account, and a page to read it.
// The file is made while the copy of this program without a window waits by the clock (ByItself.cs): each time the
// game saves, the new lines go in (ChatSync.cs). The page (ChatWindow.cs) only reads the file.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    // The player's choices for it: Settings\chat-and-events.json.
    sealed class ChatChoices
    {
        public const string FileName = "chat-and-events.json";

        public bool Saved;   // false until the player has seen the choices once
        public bool OldLog = true, OldAddon = true, LeaveOut = true, HideTells = true, WeeklyCopy = true;
        // The tick boxes on the page that are off. NPC talk is most of a chat log and rarely what you look for.
        public readonly HashSet<string> Unticked = new HashSet<string> { ChatWords.Channels + ChatLine.Tab + ChatWords.Npcs };

        public static string FilePath { get { return Path.Combine(Places.Settings, FileName); } }

        public static ChatChoices Read()
        {
            var c = new ChatChoices();
            try
            {
                if (!File.Exists(FilePath)) return c;
                var d = Json.Parse(File.ReadAllText(FilePath, Encoding.UTF8)) as Dictionary<string, object>;
                if (d == null) return c;
                c.Saved = true;
                c.OldLog = Flag(d, "oldChatLog", c.OldLog);
                c.OldAddon = Flag(d, "oldAddonHistory", c.OldAddon);
                c.LeaveOut = Flag(d, "leaveOutMarkedAccounts", c.LeaveOut);
                c.HideTells = Flag(d, "hideTells", c.HideTells);
                c.WeeklyCopy = Flag(d, "weeklyCopy", c.WeeklyCopy);
                if (d.ContainsKey("unticked")) c.Unticked.Clear();
                foreach (string key in Json.List(d, "unticked").OfType<string>()) c.Unticked.Add(key);
            }
            catch (Exception) { return new ChatChoices(); }
            return c;
        }

        static bool Flag(Dictionary<string, object> d, string key, bool otherwise)
        {
            object value;
            return d.TryGetValue(key, out value) && value is bool ? (bool)value : otherwise;
        }

        static string Line(string key, bool value) { return "  " + Json.Quote(key) + ": " + (value ? "true" : "false") + ",\r\n"; }

        public void Save()
        {
            string unticked = string.Join(", ", Unticked.OrderBy(k => k, StringComparer.Ordinal).Select(Json.Quote));
            Helper.WriteFile(FilePath, "{\r\n" + Line("oldChatLog", OldLog) + Line("oldAddonHistory", OldAddon) + Line("leaveOutMarkedAccounts", LeaveOut) +
                Line("hideTells", HideTells) + Line("weeklyCopy", WeeklyCopy) + "  \"unticked\": [" + unticked + "]\r\n}\r\n");
            Saved = true;
        }
    }

    static class Chat
    {
        public const string JobId = "chat-and-events", ToolName = "Chat and events";
        public static readonly TimeSpan LookEvery = TimeSpan.FromSeconds(5);
        const int LetGameFinish = 2000;
        static readonly TimeSpan TryAgain = TimeSpan.FromMinutes(1);

        public static bool IsOn { get { return ByItself.IsOn(JobId); } }

        public static string Note { get { return IsOn && !ByItself.Always ? "\nKeeps up" + ByItself.OnceOpened + ". For always, see Settings below." : ""; } }

        // The first time, the choices come first: what goes in the file is decided before anything is read.
        public static void Switch(bool on)
        {
            if (!on)
            {
                ByItself.Remove(JobId);
                return;
            }
            ByItself.NeedsProgram(ToolName);
            if (!ChatChoices.Read().Saved)
            {
                using (var choices = new ChatSettingsWindow(true))
                {
                    if (choices.ShowDialog() != DialogResult.OK) throw new OperationCanceledException();
                }
            }
            ByItself.Add(JobId);
        }

        public static bool GameRuns
        {
            get
            {
                Process[] found = Process.GetProcessesByName("eso64");
                foreach (Process p in found) p.Dispose();
                return found.Length > 0;
            }
        }

        // ---- keeping up by itself ----

        static readonly Dictionary<string, DateTime> seen = new Dictionary<string, DateTime>();
        static DateTime again = DateTime.MaxValue;
        static string told = "";

        // One look: when the game has saved, or the player changed a choice, the new lines go into the file.
        public static int Look()
        {
            try
            {
                if (!Changed()) return 0;
                Thread.Sleep(LetGameFinish);
                int added = ChatSync.Run(ChatChoices.Read());
                if (added > 0) ToolLog.Add(ToolName + ": " + added + (added == 1 ? " new line." : " new lines."));
                again = DateTime.MaxValue;
                told = "";
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is FormatException)
            {
                again = DateTime.UtcNow + TryAgain;   // the game may still be writing
                if (told != e.Message) ToolLog.Add(ToolName + ": " + (told = e.Message));
            }
            return 0;
        }

        static bool Newer(string file)
        {
            DateTime now = File.GetLastWriteTimeUtc(file), before;
            if (seen.TryGetValue(file, out before) && before == now) return false;
            seen[file] = now;
            return true;
        }

        static bool Changed()
        {
            bool changed = DateTime.UtcNow >= again;
            foreach (string file in ChatSync.Servers.Select(ChatSync.NotesFile).Concat(new[] { ChatChoices.FilePath })) changed |= Newer(file);
            // The chat log changes with every line. While the game runs its lines wait for the game's next save.
            string[] logs = ChatSync.Servers.Select(ChatSync.LogFile).Where(log => File.GetLastWriteTimeUtc(log) != Seen(log)).ToArray();
            if (logs.Length > 0 && !GameRuns) foreach (string log in logs) changed |= Newer(log);
            return changed;
        }

        static DateTime Seen(string file)
        {
            DateTime before;
            return seen.TryGetValue(file, out before) ? before : DateTime.MinValue;
        }
    }
}
