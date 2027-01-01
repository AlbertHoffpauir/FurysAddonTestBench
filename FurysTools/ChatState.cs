// Where the reading of the chat log and the notes stopped: "where-it-stopped.txt" beside the combined file, so it
// moves with it to another PC. Without it nothing is lost or doubled: the reading goes on after the newest line of
// the combined file.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class ChatState
    {
        public const string FileName = "where-it-stopped.txt";
        const int TailLength = 3, MailsKept = 300;

        // One game folder: "live" (NA) or "liveeu".
        public sealed class Server
        {
            public bool Started;            // false until the first reading
            public long LogAt, LogStart;    // the place in the chat log after the last line taken, and where the taking began
            public long LogTime;            // the time of the newest line taken from it
            public string LogHead = "";     // how the log started then
            public long NotesTime;          // the same for the notes, with marks of the last lines taken
            public List<string> NotesTail = new List<string>();
            public bool OldAddonDone;
        }

        public sealed class GuildName
        {
            public long Time;
            public string Name;
        }

        public readonly Dictionary<string, Server> Servers = new Dictionary<string, Server>();
        public readonly Dictionary<string, GuildName> Guilds = new Dictionary<string, GuildName>(StringComparer.OrdinalIgnoreCase);
        public readonly List<string> Mails = new List<string>();   // marks of the mails already in the file

        static string FilePath { get { return Path.Combine(Places.ChatAndEvents, FileName); } }

        public Server For(string server)
        {
            Server found;
            if (!Servers.TryGetValue(server, out found)) Servers[server] = found = new Server();
            return found;
        }

        // A short mark that stands for a text, so the text itself isn't kept twice.
        public static string Mark(string text)
        {
            ulong hash = 14695981039346656037;
            foreach (byte b in Encoding.UTF8.GetBytes(text)) hash = (hash ^ b) * 1099511628211;
            return hash.ToString("x16");
        }

        public static string GuildKey(string account, int slot) { return account + ChatLine.Tab + slot; }

        public void NoteGuild(string account, int slot, long time, string name)
        {
            GuildName known;
            if (Guilds.TryGetValue(GuildKey(account, slot), out known) && known.Time > time) return;
            Guilds[GuildKey(account, slot)] = new GuildName { Time = time, Name = name };
        }

        // True the first time a mail is seen.
        public bool NewMail(string key)
        {
            string mark = Mark(key);
            if (Mails.Contains(mark)) return false;
            Mails.Add(mark);
            if (Mails.Count > MailsKept) Mails.RemoveAt(0);
            return true;
        }

        // The place in the notes after the last line taken: the first line that is new.
        public static int FirstNew(Server s, List<string> lines)
        {
            if (s.NotesTail.Count > 0)
            {
                for (int end = lines.Count; end >= s.NotesTail.Count; end--)
                {
                    if (s.NotesTail.Select((mark, i) => Mark(lines[end - s.NotesTail.Count + i]) == mark).All(same => same)) return end;
                }
            }
            // The marked lines are gone (older than the notes keep): everything after their time is new.
            int first = 0;
            while (first < lines.Count && TimeOf(lines[first]) <= s.NotesTime) first++;
            return first;
        }

        public static long TimeOf(string note)
        {
            long time;
            int end = note.IndexOf(';');
            return end > 0 && long.TryParse(note.Substring(0, end), out time) ? time : 0;
        }

        public static void Took(Server s, List<string> lines)
        {
            if (lines.Count == 0) return;
            s.NotesTail = lines.Skip(Math.Max(0, lines.Count - TailLength)).Select(Mark).ToList();
            s.NotesTime = Math.Max(s.NotesTime, lines.Max(l => TimeOf(l)));
        }

        // ---- the file ----

        public static ChatState Read()
        {
            var state = new ChatState();
            if (File.Exists(FilePath))
            {
                foreach (string line in File.ReadAllLines(FilePath, Encoding.UTF8)) state.Take(line.Split(ChatLine.Tab));
                return state;
            }
            // Lost or never there: go on after the newest line of the combined file, if there is one.
            long newest = ChatIndex.NewestTime(ChatSync.FilePath);
            if (newest == 0) return state;
            foreach (string server in ChatSync.Servers)
            {
                Server s = state.For(server);
                s.Started = true;
                s.LogTime = s.NotesTime = newest;
                s.OldAddonDone = true;
            }
            return state;
        }

        void Take(string[] p)
        {
            long n;
            Func<int, long> number = i => i < p.Length && long.TryParse(p[i], out n) ? n : 0;
            if (p[0] == "log" && p.Length >= 6)
            {
                Server s = For(p[1]);
                s.Started = true;
                s.LogAt = number(2);
                s.LogStart = number(3);
                s.LogTime = number(4);
                s.LogHead = p[5];
            }
            else if (p[0] == "notes" && p.Length >= 3)
            {
                For(p[1]).NotesTime = number(2);
                For(p[1]).NotesTail = p.Skip(3).ToList();
            }
            else if (p[0] == "old-addon" && p.Length >= 2) For(p[1]).OldAddonDone = true;
            else if (p[0] == "guild" && p.Length >= 5) Guilds[GuildKey(p[1], (int)number(2))] = new GuildName { Time = number(3), Name = p[4] };
            else if (p[0] == "mail" && p.Length >= 2) Mails.Add(p[1]);
        }

        public void Write()
        {
            var lines = new List<string>();
            foreach (var pair in Servers.Where(s => s.Value.Started).OrderBy(s => s.Key, StringComparer.Ordinal))
            {
                Server s = pair.Value;
                lines.Add(string.Join("\t", "log", pair.Key, s.LogAt, s.LogStart, s.LogTime, s.LogHead));
                lines.Add(string.Join("\t", new[] { "notes", pair.Key, s.NotesTime.ToString() }.Concat(s.NotesTail)));
                if (s.OldAddonDone) lines.Add("old-addon\t" + pair.Key);
            }
            foreach (var g in Guilds.OrderBy(g => g.Key, StringComparer.OrdinalIgnoreCase)) lines.Add("guild\t" + g.Key + "\t" + g.Value.Time + "\t" + g.Value.Name);
            lines.AddRange(Mails.Select(m => "mail\t" + m));
            Helper.WriteFile(FilePath, string.Concat(lines.Select(l => l + "\r\n")));
        }
    }
}
