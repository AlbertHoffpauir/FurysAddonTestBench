// What the notes tell about the chat log's lines: which account was playing when, what its five guilds were
// called, and the names of linked items. The notes' own lines come out of it as lines for the combined file.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

namespace FurysTools
{
    // One stretch of play, from a login or reload to the next.
    sealed class Stretch
    {
        public long Start, End;        // End 0: not known
        public string Account = "";
        public bool LeftOut;           // an account marked "Leave this account out": the notes don't say which
    }

    sealed class ChatStory
    {
        const int Slack = 120;         // seconds after a stretch's end that still count as it
        const int OldGap = 1800;       // the older addon's lines this close together are one stretch of play
        const int Near = 2;            // seconds between the log's time and the older addon's for the same line

        sealed class GuildNote
        {
            public long Time;
            public string Account, Name;
            public int Slot;
        }

        static readonly Dictionary<string, string> KindOf = new Dictionary<string, string>
        {
            { "M", "system" }, { "L", "loot" }, { "C", "gold" }, { "R", "run" }, { "K", "death" }, { "A", "found" }, { "V", "level" },
            { "P", "place" }, { "W", "group-member" }, { "I", "mail" }, { "J", "mail-item" }, { "U", "guild-member" }, { "Q", "quest" }
        };

        static readonly Regex Stamp = new Regex(@"^\[\d\d?:\d\d(:\d\d)?( ?[AaPp][Mm])?\] ", RegexOptions.Compiled);
        static readonly Regex BareLink = new Regex(@"\|H(\d):([^|]*)\|h\|h", RegexOptions.Compiled);

        public readonly List<ChatLine> New = new List<ChatLine>();   // the notes' lines from firstNew on
        readonly List<Stretch> stretches = new List<Stretch>();
        readonly List<GuildNote> guilds = new List<GuildNote>();
        readonly Dictionary<string, string> names = new Dictionary<string, string>();
        readonly Dictionary<string, List<OldChat>> old = new Dictionary<string, List<OldChat>>();
        readonly ChatState state;
        Stretch now;
        ChatLine last;
        bool skipMail;

        // saved: when the game last wrote the notes. The stretch of play that was going on then is known up to that moment.
        public ChatStory(Notes notes, int firstNew, ChatState state, long saved)
        {
            this.state = state;
            if (notes == null) return;
            for (int i = 0; i < notes.Lines.Count; i++) Take(notes.Lines[i], i >= firstNew, i);
            if (now != null && now.End == 0) now.End = Math.Max(now.Start, Math.Max(notes.End, saved));
            stretches.Sort((a, b) => a.Start.CompareTo(b.Start));
        }

        public long FirstTime { get { return stretches.Count > 0 ? stretches[0].Start : long.MaxValue; } }

        // ---- the notes, line by line ----

        void Take(string note, bool fresh, int order)
        {
            string[] p = note.Split(new[] { ';' }, 3);
            long time;
            if (p.Length < 3 || !long.TryParse(p[0], out time)) return;
            string rest = p[2];
            switch (p[1])
            {
                case "S": Begin(time, rest, fresh, order); break;
                case "X": stretches.Add(now = new Stretch { Start = time, LeftOut = true }); break;
                case "E": End(time, fresh, order); break;
                case "G": Guild(time, rest.Split(new[] { ';' }, 2)); break;
                case "N": Name(rest.Split(new[] { ';' }, 3)); break;
                case "+": if (fresh && last != null) last.Text += rest; break;
                default: if (fresh) Happened(time, p[1], rest, order); break;
            }
        }

        ChatLine Line(long time, string kind, string text, int order)
        {
            return new ChatLine { Time = time, Offset = ChatLine.OffsetAt(time), Account = now == null ? "" : now.Account, Kind = kind, Text = text, Order = order };
        }

        void Begin(long time, string rest, bool fresh, int order)
        {
            string[] p = rest.Split(new[] { ';' }, 3);
            stretches.Add(now = new Stretch { Start = time, Account = p[0] });
            if (!fresh || p.Length < 3) return;
            ChatLine line = Line(time, "play", "start;" + p[1], order);
            line.Who = p[2];
            New.Add(last = line);
        }

        void End(long time, bool fresh, int order)
        {
            if (now == null || now.End != 0) return;
            now.End = time;
            if (fresh && !now.LeftOut) New.Add(last = Line(time, "play", "end", order));
        }

        void Guild(long time, string[] p)
        {
            int slot;
            if (now == null || now.LeftOut || p.Length < 2 || !int.TryParse(p[0], out slot)) return;
            guilds.Add(new GuildNote { Time = time, Account = now.Account, Slot = slot, Name = p[1] });
            state.NoteGuild(now.Account, slot, time, p[1]);
        }

        void Name(string[] p) { if (p.Length == 3) names[p[1]] = p[2]; }

        void Happened(long time, string letter, string rest, int order)
        {
            if (now != null && now.LeftOut) return;
            string kind;
            bool known = KindOf.TryGetValue(letter, out kind);
            if (kind == "mail-item" && skipMail) return;
            if (kind == "mail") skipMail = rest.StartsWith("got;", StringComparison.Ordinal) && !state.NewMail((now == null ? "" : now.Account) + ";" + rest);
            if (kind == "mail" && skipMail) return;   // a mail comes again after a reload
            string text = !known ? letter + ";" + rest : kind == "system" ? Stamp.Replace(ChatWords.Undress(rest), "") : rest;
            New.Add(last = Line(time, known ? kind : "event", text, order));
        }

        // ---- the older addon's history ----

        // Its lines from before the notes began tell which account played then, and a guild's name. Its system lines
        // come back as lines of their own.
        public List<ChatLine> AddOld(List<OldChat> lines, ISet<string> leftOut)
        {
            long before = FirstTime;
            var system = new List<ChatLine>();
            foreach (var account in lines.Where(l => l.Time < before).GroupBy(l => l.Account, StringComparer.OrdinalIgnoreCase))
            {
                bool leave = leftOut.Contains(account.Key);
                Stretch s = null;
                foreach (OldChat line in account.OrderBy(l => l.Time))
                {
                    if (s == null || line.Time - s.End > OldGap) stretches.Add(s = new Stretch { Start = line.Time - Slack / 2, Account = leave ? "" : account.Key, LeftOut = leave });
                    s.End = line.Time;
                    if (leave) continue;
                    if (OldAddon.IsSystem(line)) system.Add(SystemLine(line, system.Count));
                    else Remember(line);
                }
            }
            stretches.Sort((a, b) => a.Start.CompareTo(b.Start));
            return system;
        }

        static ChatLine SystemLine(OldChat line, int order)
        {
            return new ChatLine
            {
                Time = line.Time, Offset = ChatLine.OffsetAt(line.Time), Account = line.Account, Kind = "system",
                Text = Stamp.Replace(ChatWords.Undress(line.Text), ""), Order = order
            };
        }

        static string OldKey(int channel, string from, string text) { return channel + "\n" + from + "\n" + text; }

        void Remember(OldChat line)
        {
            if (line.Guild == "") return;
            List<OldChat> same;
            string key = OldKey(line.Channel, line.From, line.Text);
            if (!old.TryGetValue(key, out same)) old[key] = same = new List<OldChat>();
            same.Add(line);
        }

        // ---- questions about a line of the chat log ----

        // The stretch of play a moment belongs to, or null when nothing noted one.
        public Stretch At(long time)
        {
            int low = 0, high = stretches.Count - 1, found = -1;
            while (low <= high)
            {
                int middle = (low + high) / 2;
                if (stretches[middle].Start <= time)
                {
                    found = middle;
                    low = middle + 1;
                }
                else high = middle - 1;
            }
            if (found < 0) return null;
            Stretch s = stretches[found];
            return s.End > 0 && time > s.End + Slack ? null : s;
        }

        // A guild's name for its number on an account at a time: "#3" when nothing noted it by then.
        public string Guild(ChatLine line, string rawText)
        {
            int slot = int.Parse(line.Where.Substring(1));
            List<OldChat> same;
            if (old.TryGetValue(OldKey(GameLog.Number(line.Kind, line.Where), line.Who, rawText), out same))
            {
                OldChat match = same.FirstOrDefault(o => Math.Abs(o.Time - line.Time) <= Near);
                if (match != null) return match.Guild;
            }
            if (line.Account == "") return line.Where;
            GuildNote note = guilds.LastOrDefault(g => g.Slot == slot && g.Time <= line.Time + Slack && string.Equals(g.Account, line.Account, StringComparison.OrdinalIgnoreCase));
            if (note != null) return note.Name;
            ChatState.GuildName kept;
            return state.Guilds.TryGetValue(ChatState.GuildKey(line.Account, slot), out kept) && kept.Time <= line.Time + Slack ? kept.Name : line.Where;
        }

        // The log's links have no names: "|H1:item:...|h|h". The notes have the names of the ones that were seen.
        public string Named(string text)
        {
            if (text.IndexOf("|h|h", StringComparison.Ordinal) < 0) return text;
            return BareLink.Replace(text, m =>
            {
                string name;
                return names.TryGetValue(m.Groups[2].Value, out name) ? "|H" + m.Groups[1].Value + ":" + m.Groups[2].Value + "|h" + name + "|h" : m.Value;
            });
        }
    }
}
