// Makes the combined file "Chat and events.txt": reads what is new in the game's chat log and in Quality of Life's
// notes, puts both in time order and adds them to the end. Nothing in the file is ever changed or taken out.
// Only the copy of the program that waits by the clock does this (Chat.cs), so two never write at once.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    static class ChatSync
    {
        public const string FileName = "Chat and events.txt";
        const string Remark = "# Fury's Tools: chat and events. Each line: time, account, kind, where, who, text, with a tab between them. Lines are only ever added.";
        const int FromNotes = 0, FromLog = 1, FromOldAddon = 2;

        public static readonly string[] Servers = { "live", "liveeu" };   // the NA and the EU game folder

        public static string FilePath { get { return Path.Combine(Places.ChatAndEvents, FileName); } }

        public static string NotesFile(string server) { return Path.Combine(Places.Eso, server, "SavedVariables", Notes.Addon + ".lua"); }
        public static string LogFile(string server) { return GameLog.PathIn(Path.Combine(Places.Eso, server)); }
        public static string OldAddonFile(string server) { return Path.Combine(Places.Eso, server, "SavedVariables", OldAddon.Name + ".lua"); }

        // The accounts marked "Leave this account out" in Quality of Life, on either server. Empty when the notes can't be read now.
        public static ISet<string> LeftOut()
        {
            var all = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            try
            {
                foreach (Notes notes in Servers.Select(s => Notes.Read(NotesFile(s))).Where(n => n != null)) all.UnionWith(notes.LeftOut);
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is FormatException) { }
            return all;
        }

        // One reading. The number of lines it added.
        public static int Run(ChatChoices choices)
        {
            Directory.CreateDirectory(Places.ChatAndEvents);
            ChatState state = ChatState.Read();
            var added = new List<ChatLine>();
            foreach (string server in Servers) added.AddRange(FromServer(server, state, choices));
            Append(added.OrderBy(l => l.Time).ThenBy(l => l.Source).ThenBy(l => l.Order));
            state.Write();
            if (choices.WeeklyCopy) ChatBackup.Keep();
            return added.Count;
        }

        static List<ChatLine> FromServer(string server, ChatState state, ChatChoices choices)
        {
            string logPath = LogFile(server), oldPath = OldAddonFile(server);
            var lines = new List<ChatLine>();
            Notes notes = Notes.Read(NotesFile(server));
            bool hasLog = File.Exists(logPath);
            if (notes == null && !hasLog) return lines;
            ChatState.Server s = state.For(server);
            List<string> noteLines = notes == null ? new List<string>() : notes.Lines;
            if (!s.Started) Start(s, choices, hasLog ? logPath : null, noteLines);
            long saved = notes == null ? 0 : ChatLine.Seconds(File.GetLastWriteTimeUtc(NotesFile(server)));
            var story = new ChatStory(notes, ChatState.FirstNew(s, noteLines), state, saved);
            ISet<string> leftOut = choices.LeaveOut && notes != null ? notes.LeftOut : new HashSet<string>();
            // The older addon's history is brought in once. When the old part of the chat log comes later, it is read
            // again, only to tell whose lines those were.
            bool oldPart = choices.OldLog && s.LogStart > 0;
            if (choices.OldAddon && File.Exists(oldPath) && (!s.OldAddonDone || oldPart))
            {
                List<ChatLine> system = Mark(story.AddOld(OldAddon.Read(oldPath), leftOut), FromOldAddon);
                if (!s.OldAddonDone) lines.AddRange(system);
                s.OldAddonDone = true;
            }
            lines.AddRange(Mark(story.New, FromNotes));
            ChatState.Took(s, noteLines);
            if (hasLog) lines.AddRange(Mark(FromGameLog(logPath, s, story, choices, Until(server)), FromLog));
            return lines.Where(l => !Mentions(l, leftOut)).ToList();
        }

        static List<ChatLine> Mark(List<ChatLine> lines, int source)
        {
            foreach (ChatLine l in lines) l.Source = source;
            return lines;
        }

        // The first reading takes everything there is, or starts from now when the old chat log isn't wanted.
        static void Start(ChatState.Server s, ChatChoices choices, string logPath, List<string> noteLines)
        {
            s.Started = true;
            if (choices.OldLog) return;
            if (logPath != null) s.LogAt = s.LogStart = GameLog.Size(logPath);
            ChatState.Took(s, noteLines);
        }

        // While the game runs, its chat is taken up to its last save: the notes up to then say whose chat it was.
        static long Until(string server)
        {
            string notes = NotesFile(server);
            return ChatLine.Seconds(Chat.GameRuns && File.Exists(notes) ? File.GetLastWriteTimeUtc(notes) : DateTime.UtcNow);
        }

        static List<ChatLine> FromGameLog(string path, ChatState.Server s, ChatStory story, ChatChoices choices, long until)
        {
            // Another file under the name, or the reading place was lost: lines up to the newest one taken are passed over.
            bool other = s.LogHead != "" && (GameLog.HeadOf(path) != s.LogHead || GameLog.Size(path) < s.LogAt);
            long after = other || s.LogHead == "" ? s.LogTime : 0;
            if (other) s.LogAt = s.LogStart = 0;
            var read = new List<ChatLine>();
            if (choices.OldLog && s.LogStart > 0)
            {
                read.AddRange(GameLog.Read(path, 0, s.LogStart, long.MaxValue).Lines);   // the part from before the first reading
                s.LogStart = 0;
            }
            GameLog log = GameLog.Read(path, s.LogAt, long.MaxValue, until);
            read.AddRange(log.Lines.Where(l => l.Time > after));
            s.LogAt = log.End;
            s.LogHead = log.Head;
            if (read.Count > 0) s.LogTime = Math.Max(s.LogTime, read.Max(l => l.Time));
            for (int i = 0; i < read.Count; i++) read[i].Order = i;
            return read.Where(l => Place(l, story, choices)).ToList();
        }

        // Whose line it is, its guild's name and its links' names. False for chat of an account that is left out.
        static bool Place(ChatLine line, ChatStory story, ChatChoices choices)
        {
            Stretch at = story.At(line.Time);
            if (at != null && at.LeftOut && choices.LeaveOut) return false;
            if (at != null && !at.LeftOut) line.Account = at.Account;
            string raw = line.Text;
            if (line.Where != "") line.Where = story.Guild(line, raw);
            line.Text = story.Named(ChatWords.Undress(raw));
            return true;
        }

        // A line that is an account's own, or names it.
        public static bool Mentions(ChatLine line, ISet<string> accounts)
        {
            return accounts.Any(a => a != "" && (string.Equals(line.Account, a, StringComparison.OrdinalIgnoreCase) ||
                line.Who.IndexOf(a, StringComparison.OrdinalIgnoreCase) >= 0 || line.Text.IndexOf(a, StringComparison.OrdinalIgnoreCase) >= 0));
        }

        static void Append(IEnumerable<ChatLine> lines)
        {
            var sb = new StringBuilder();
            foreach (ChatLine l in lines) sb.Append(l.Write()).Append("\r\n");
            if (sb.Length == 0) return;
            using (var file = new FileStream(FilePath, FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.Read))
            {
                string start = file.Length == 0 ? Remark + "\r\n" : EndsInLine(file) ? "" : "\r\n";   // never onto a line that was cut off
                byte[] bytes = Helper.Utf8.GetBytes(start + sb);
                file.Position = file.Length;
                file.Write(bytes, 0, bytes.Length);
            }
        }

        static bool EndsInLine(FileStream file)
        {
            file.Position = file.Length - 1;
            return file.ReadByte() == '\n';
        }
    }

    // A copy of the combined file each week in the Backups folder. The newest four stay.
    static class ChatBackup
    {
        const int Kept = 4, Days = 7;
        const string Start = "Chat and events ";

        public static string Folder { get { return Path.Combine(Places.Backups, "Chat and events"); } }

        public static void Keep()
        {
            if (!File.Exists(ChatSync.FilePath)) return;
            Directory.CreateDirectory(Folder);
            List<string> copies = Directory.GetFiles(Folder, Start + "????-??-??.txt").OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToList();
            string today = Path.Combine(Folder, Start + DateTime.Now.ToString("yyyy-MM-dd") + ".txt");
            string due = Path.Combine(Folder, Start + DateTime.Now.AddDays(-Days).ToString("yyyy-MM-dd") + ".txt");
            if (copies.Count > 0 && string.Compare(Path.GetFileName(copies.Last()), Path.GetFileName(due), StringComparison.OrdinalIgnoreCase) > 0) return;
            File.Copy(ChatSync.FilePath, today, true);
            if (!copies.Contains(today, StringComparer.OrdinalIgnoreCase)) copies.Add(today);
            foreach (string old in copies.Take(Math.Max(0, copies.Count - Kept))) File.Delete(old);
        }
    }
}
