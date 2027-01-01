// The three things the combined file is made from: the game's own chat log, the notes Quality of Life keeps in its
// saved file, and the history an older chat addon (pChat) left in its saved file. All three are only read.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace FurysTools
{
    // A text as the game writes it in a saved file, quotes and all, as the text it stands for.
    static class SavedText
    {
        public static string Read(Node value)
        {
            if (value == null || value.IsTable) return "";
            string raw = value.Raw;
            if (raw.Length < 2 || raw[0] != '"') return raw;
            var sb = new StringBuilder(raw.Length);
            for (int i = 1; i < raw.Length - 1; i++)
            {
                char c = raw[i];
                if (c != '\\' || i + 2 >= raw.Length) sb.Append(c);
                else i = Escape(raw, i + 1, sb);
            }
            return SavedFile.Shown(sb.ToString());
        }

        // The place of the escape's last character.
        static int Escape(string raw, int i, StringBuilder sb)
        {
            char c = raw[i];
            if (c >= '0' && c <= '9')
            {
                int end = i;
                while (end < i + 3 && end < raw.Length - 1 && raw[end] >= '0' && raw[end] <= '9') end++;
                sb.Append((char)(int.Parse(raw.Substring(i, end - i)) & 255));
                return end - 1;
            }
            sb.Append(c == 'n' || c == 'r' || c == 't' ? ' ' : c);
            return i;
        }

        public static long Number(Node value)
        {
            long n;
            return value != null && !value.IsTable && long.TryParse(value.Raw, out n) ? n : 0;
        }

        public static string Key(string name) { return "\"" + name + "\""; }

        // A list's values in the order of their numbers, whatever order the game wrote them in.
        public static IEnumerable<Node> InOrder(Node list)
        {
            int n = 0;
            return list.Keys.Select((k, i) => new KeyValuePair<int, Node>(int.TryParse(k, out n) ? n : int.MaxValue, list.Values[i]))
                .OrderBy(p => p.Key).Select(p => p.Value);
        }
    }

    // What Quality of Life noted: one list for all accounts, oldest first.
    sealed class Notes
    {
        public const string Addon = "FurysQualityOfLife";

        public readonly List<string> Lines = new List<string>();
        public readonly HashSet<string> LeftOut = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        public long End;     // when the last stretch of play ended, if the game got to save that

        // Null when the file isn't there or holds no notes. A file the game is still writing throws.
        public static Notes Read(string path)
        {
            if (!File.Exists(path)) return null;
            Node wide = Wide(SavedFile.Parse(SavedFile.ReadText(path)));
            Node lines = wide == null ? null : wide.Table(SavedText.Key("noteLines"));
            if (lines == null) return null;
            var notes = new Notes { End = SavedText.Number(wide.Get(SavedText.Key("noteEnd"))) };
            notes.Lines.AddRange(SavedText.InOrder(lines).Select(SavedText.Read));
            Node skip = wide.Table(SavedText.Key("noteSkip"));
            if (skip != null) foreach (string account in skip.Keys) notes.LeftOut.Add(SavedFile.Shown(SyncFolder.Unquote(account)));
            return notes;
        }

        static Node Wide(SavedFile file)
        {
            Node at = file.Root(Addon + "_SV");
            foreach (string key in new[] { "Default", "$AllAccounts", "$AccountWide" }) at = at == null ? null : at.Table(SavedText.Key(key));
            return at;
        }
    }

    // The game's chat log: "time channel,name,text", written at once. It has no account, and a guild is only a number.
    sealed class GameLog
    {
        public readonly List<ChatLine> Lines = new List<ChatLine>();
        public long End;       // the place in the file after the last line taken
        public string Head;    // how the file starts: another start means another file

        const int HeadLength = 64;
        static readonly Regex Entry = new Regex(@"^(\S{25,35}) (\d+),([^,]*),(.*)$", RegexOptions.Compiled | RegexOptions.Singleline);

        static readonly string[] Channel =
        {
            "say", "yell", "tell-in", "group", "tell-out", "other", "emote", "npc", "npc", "npc", "npc", "system"
        };

        public static string PathIn(string gameFolder) { return Path.Combine(gameFolder, "Logs", "ChatLog.log"); }

        // The game writes to the file while it is read.
        static FileStream Open(string path) { return new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete); }

        static byte[] Take(FileStream file, long from, long to)
        {
            file.Position = from;
            var bytes = new byte[Math.Max(0, to - from)];
            int got = 0, n;
            while (got < bytes.Length && (n = file.Read(bytes, got, bytes.Length - got)) > 0) got += n;
            if (got < bytes.Length) Array.Resize(ref bytes, got);
            return bytes;
        }

        public static long Size(string path) { return new FileInfo(path).Length; }

        public static string HeadOf(string path)
        {
            using (FileStream file = Open(path)) return Convert.ToBase64String(Take(file, 0, Math.Min(HeadLength, file.Length)));
        }

        // The first line's day, or null for a file without lines.
        public static DateTime? FirstDay(string path)
        {
            if (!System.IO.File.Exists(path)) return null;
            using (FileStream file = Open(path))
            {
                ChatLine first = Parse(Encoding.UTF8.GetString(Take(file, 0, Math.Min(400, file.Length))).Split('\n')[0].TrimEnd('\r'));
                return first == null ? (DateTime?)null : first.Local.Date;
            }
        }

        // The lines between two places in the file, up to a time. A line the game hasn't finished stays for the next time.
        public static GameLog Read(string path, long from, long to, long until)
        {
            var log = new GameLog { End = from, Head = HeadOf(path) };
            byte[] bytes;
            using (FileStream file = Open(path)) bytes = Take(file, from, Math.Min(to, file.Length));
            int start = 0;
            ChatLine last = null;
            for (int i = 0; i < bytes.Length; i++)
            {
                if (bytes[i] != (byte)'\n') continue;
                string text = Encoding.UTF8.GetString(bytes, start, i - start).TrimEnd('\r');
                ChatLine line = Parse(text);
                if (line != null && line.Time > until) break;
                if (line != null) log.Lines.Add(last = line);
                else if (last != null && text != "") last.Text += " / " + text;   // a song or a poem: one message on several lines
                start = i + 1;
                log.End = from + start;
            }
            return log;
        }

        static ChatLine Parse(string text)
        {
            Match m = Entry.Match(text);
            var line = new ChatLine();
            if (!m.Success || !ChatLine.ReadTime(m.Groups[1].Value, out line.Time, out line.Offset)) return null;
            int channel = int.Parse(m.Groups[2].Value);
            line.Who = m.Groups[3].Value;
            line.Text = m.Groups[4].Value;
            if (channel >= 12 && channel <= 21)
            {
                line.Kind = channel <= 16 ? "guild" : "officer";
                line.Where = "#" + (channel <= 16 ? channel - 11 : channel - 16);
            }
            else line.Kind = channel < Channel.Length ? Channel[channel] : channel >= 31 && channel <= 40 ? "zone" : "other";
            return line;
        }

        public static int Number(string kind, string where)
        {
            int slot;
            if (!int.TryParse(where.TrimStart('#'), out slot)) return -1;
            return kind == "guild" ? slot + 11 : kind == "officer" ? slot + 16 : -1;
        }
    }

    // One line of the older chat addon's history. It knows the account, and the guild's name when the line shows it.
    sealed class OldChat
    {
        public string Account, From, Text, Guild;
        public long Time;
        public int Channel;
    }

    static class OldAddon
    {
        public const string Name = "pChat";
        const int SystemChannel = 11, Highest = 40;
        static readonly Regex Tag = new Regex(@"^(?:\[[^\]]*\] )?\[(?:\d-)?([^\]]+)\]", RegexOptions.Compiled);

        public static bool IsSystem(OldChat line) { return line.Channel == SystemChannel; }

        public static List<OldChat> Read(string path)
        {
            var found = new List<OldChat>();
            if (!File.Exists(path)) return found;
            SavedFile file = SavedFile.Parse(SavedFile.ReadText(path));
            foreach (Node root in file.Roots) Walk(root, "", found);
            return found;
        }

        static void Walk(Node table, string account, List<OldChat> found)
        {
            if (!table.IsTable) return;
            for (int i = 0; i < table.Keys.Count; i++)
            {
                string key = SyncFolder.Unquote(table.Keys[i]);
                Node value = table.Values[i];
                if (!value.IsTable) continue;
                if (key == "LineStrings" && account != "") found.AddRange(value.Values.Where(v => v.IsTable).Select(v => Line(v, account)).Where(l => l != null));
                else Walk(value, key.StartsWith("@", StringComparison.Ordinal) ? SavedFile.Shown(key) : account, found);
            }
        }

        static OldChat Line(Node entry, string account)
        {
            Func<string, Node> part = name => entry.Get(SavedText.Key(name));
            var line = new OldChat
            {
                Account = account, Time = SavedText.Number(part("rawTimestamp")), Channel = (int)SavedText.Number(part("channel")),
                From = SavedText.Read(part("rawFrom")), Text = SavedText.Read(part("rawText"))
            };
            if (line.Time == 0 || line.Channel > Highest) return null;
            if (line.Text == "") line.Text = SavedText.Read(part("rawMessage"));
            Match tag = line.Channel >= 12 && line.Channel <= 21 ? Tag.Match(SavedText.Read(part("rawLine"))) : Match.Empty;
            line.Guild = tag.Success ? tag.Groups[1].Value : "";
            return line;
        }
    }
}
