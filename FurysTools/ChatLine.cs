// One line of the combined file "Chat and events.txt": six parts with a tab between them.
//   time <tab> account <tab> kind <tab> where <tab> who <tab> text
// time:    2026-12-31T15:41:07-06:00, the PC's clock when it happened.
// account: "@Name" of the account that was playing, or empty when nothing noted it.
// kind:    a channel (say, yell, emote, zone, group, tell-in, tell-out, guild, officer, system, npc, other) or an
//          event (loot, gold, run, death, found, level, place, group-member, mail, mail-item, guild-member, quest, play).
// where:   the guild's name, or "#3" for the account's third guild when its name isn't known.
// who:     the speaker; for tell-out the one it went to.
// text:    chat as it was typed, links with their names in them; for an event its parts with ";" between them, as
//          Quality of Life notes them (that addon's docs/CODE-NOTES.md has the list). ChatWords.cs makes words of them.
// The file is only ever added to. A line that starts with "#" is a remark.
using System;
using System.Globalization;
using System.Text;

namespace FurysTools
{
    sealed class ChatLine
    {
        public const char Tab = '\t';
        public const int Parts = 6, TimeLength = 25;

        public long Time;        // seconds since 1970, UTC
        public int Offset;       // minutes the PC's clock was ahead of UTC then
        public string Account = "", Kind = "", Where = "", Who = "", Text = "";
        public int Source, Order;   // only while lines are put in order: which source, and its place there

        static readonly DateTime Start = new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc);

        public static DateTime Clock(long time, int offset) { return Start.AddSeconds(time).AddMinutes(offset); }
        public static long Seconds(DateTime utc) { return (long)(utc - Start).TotalSeconds; }

        // The PC's clock at that moment, for a source that only has UTC.
        public static int OffsetAt(long time) { return (int)TimeZoneInfo.Local.GetUtcOffset(Start.AddSeconds(time)).TotalMinutes; }

        public DateTime Local { get { return Clock(Time, Offset); } }

        public static string WriteTime(long time, int offset)
        {
            int minutes = Math.Abs(offset);
            return Clock(time, offset).ToString("yyyy-MM-dd'T'HH:mm:ss", CultureInfo.InvariantCulture) + (offset < 0 ? "-" : "+") +
                (minutes / 60).ToString("00") + ":" + (minutes % 60).ToString("00");
        }

        // False when the text doesn't start with a time as WriteTime makes it. Fractions of a second are passed over.
        public static bool ReadTime(string s, out long time, out int offset)
        {
            time = 0;
            offset = 0;
            if (s.Length < TimeLength || s[4] != '-' || s[10] != 'T') return false;
            int zone = s[19] == '.' ? s.IndexOfAny(new[] { '+', '-' }, 19) : 19;
            if (zone < 0 || zone + 6 > s.Length) return false;
            DateTime clock;
            int hours, minutes;
            if (!DateTime.TryParseExact(s.Substring(0, 19), "yyyy-MM-dd'T'HH:mm:ss", CultureInfo.InvariantCulture, DateTimeStyles.None, out clock)) return false;
            if (!int.TryParse(s.Substring(zone + 1, 2), out hours) || !int.TryParse(s.Substring(zone + 4, 2), out minutes)) return false;
            offset = (hours * 60 + minutes) * (s[zone] == '-' ? -1 : 1);
            time = Seconds(DateTime.SpecifyKind(clock, DateTimeKind.Utc)) - offset * 60;
            return true;
        }

        static string Clean(string part) { return part.Replace('\t', ' ').Replace('\r', ' ').Replace('\n', ' '); }

        public string Write()
        {
            var sb = new StringBuilder(WriteTime(Time, Offset));
            foreach (string part in new[] { Account, Kind, Where, Who, Text }) sb.Append(Tab).Append(Clean(part));
            return sb.ToString();
        }

        // Null for a remark or anything else that isn't a line.
        public static ChatLine Read(string line)
        {
            string[] p = line.Split(new[] { Tab }, Parts);
            var l = new ChatLine();
            if (p.Length < Parts || !ReadTime(p[0], out l.Time, out l.Offset)) return null;
            l.Account = p[1];
            l.Kind = p[2];
            l.Where = p[3];
            l.Who = p[4];
            l.Text = p[5];
            return l;
        }

        public bool IsTell { get { return Kind == "tell-in" || Kind == "tell-out"; } }
    }
}
