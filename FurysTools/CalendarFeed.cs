// Reads a sesh calendar feed (an .ics file) into the events between two times. Changed and deleted dates of a repeating
// event count, and repeats follow the event's own clock, so summer time stays right.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.RegularExpressions;

namespace FurysTools
{
    sealed class CalendarEvent
    {
        public long Start, End;     // seconds since 1970; End 0 when the feed gives none
        public string Title, About = "", Where = "", Link = "", Id = "";
        public bool AllDay;
        public List<SignUpRole> Roles;   // null when no sign-ups were read
    }

    static class CalendarFeed
    {
        // One property of an event: DTSTART;TZID=America/Chicago:20260101T190000
        sealed class Field
        {
            public string Value;
            public Dictionary<string, string> Options;
            public string Option(string name) { string v; return Options.TryGetValue(name, out v) ? v : ""; }
        }

        sealed class RawEvent
        {
            public readonly Dictionary<string, Field> Fields = new Dictionary<string, Field>();
            public readonly List<Field> Skipped = new List<Field>();

            public Field Get(string name) { Field f; return Fields.TryGetValue(name, out f) ? f : null; }
            public string Text(string name) { Field f = Get(name); return f == null ? "" : f.Value; }
            public bool Repeats { get { return Text("RRULE") != ""; } }
        }

        struct Moment
        {
            public DateTime Utc, Wall;      // Wall is the clock in Zone
            public TimeZoneInfo Zone;
            public bool AllDay;
        }

        // Calendar feeds use other time zone names than Windows.
        const string ZoneNames =
            "Eastern Standard Time=America/New_York,America/Detroit,America/Toronto;" +
            "Central Standard Time=America/Chicago,America/Winnipeg;" +
            "Mountain Standard Time=America/Denver,America/Edmonton;" +
            "US Mountain Standard Time=America/Phoenix;" +
            "Pacific Standard Time=America/Los_Angeles,America/Vancouver;" +
            "Alaskan Standard Time=America/Anchorage;" +
            "Hawaiian Standard Time=Pacific/Honolulu;" +
            "GMT Standard Time=Europe/London,Europe/Dublin,Europe/Lisbon;" +
            "W. Europe Standard Time=Europe/Berlin,Europe/Amsterdam,Europe/Vienna,Europe/Rome,Europe/Stockholm,Europe/Zurich;" +
            "Romance Standard Time=Europe/Paris,Europe/Brussels,Europe/Madrid,Europe/Copenhagen;" +
            "Central European Standard Time=Europe/Warsaw;" +
            "Central Europe Standard Time=Europe/Prague;" +
            "FLE Standard Time=Europe/Helsinki,Europe/Kiev,Europe/Kyiv;" +
            "GTB Standard Time=Europe/Athens;" +
            "Russian Standard Time=Europe/Moscow;" +
            "AUS Eastern Standard Time=Australia/Sydney,Australia/Melbourne;" +
            "E. Australia Standard Time=Australia/Brisbane;" +
            "W. Australia Standard Time=Australia/Perth;" +
            "New Zealand Standard Time=Pacific/Auckland;" +
            "Tokyo Standard Time=Asia/Tokyo;" +
            "China Standard Time=Asia/Shanghai;" +
            "UTC=UTC,Etc/UTC,GMT";

        static readonly Dictionary<string, string> WindowsZones = ZoneNames.Split(';').Select(line => line.Split('='))
            .SelectMany(p => p[1].Split(',').Select(name => new { name, windows = p[0] }))
            .ToDictionary(p => p.name, p => p.windows, StringComparer.OrdinalIgnoreCase);

        // The events that start between the two times, the first one first. unread counts the events whose dates make no sense.
        public static List<CalendarEvent> Read(string ics, DateTime fromUtc, DateTime toUtc, out int unread)
        {
            List<RawEvent> raw = Split(ics);
            HashSet<string> moved = MovedDates(raw);
            var events = new List<CalendarEvent>();
            unread = 0;
            foreach (RawEvent e in raw)
            {
                try { events.AddRange(Dates(e, moved, fromUtc, toUtc)); }
                catch (Exception x) when (x is FormatException || x is ArgumentException || x is OverflowException) { unread++; }
            }
            return events.OrderBy(e => e.Start).ToList();
        }

        public static long Unix(DateTime utc) { return (utc.Ticks - new DateTime(1970, 1, 1).Ticks) / TimeSpan.TicksPerSecond; }

        static List<RawEvent> Split(string ics)
        {
            var events = new List<RawEvent>();
            RawEvent now = null;
            // A long line goes on in the next one, which then starts with a space.
            foreach (string line in Regex.Replace(ics.Replace("\r\n", "\n"), "\n[ \t]", "").Split('\n'))
            {
                if (line == "BEGIN:VEVENT") now = new RawEvent();
                else if (line == "END:VEVENT")
                {
                    if (now != null) events.Add(now);
                    now = null;
                }
                else if (now != null) AddField(now, line);
            }
            return events;
        }

        static void AddField(RawEvent e, string line)
        {
            int colon = line.IndexOf(':');
            if (colon < 1) return;
            string[] head = line.Substring(0, colon).Split(';');
            string name = head[0].ToUpperInvariant(), value = line.Substring(colon + 1);
            Dictionary<string, string> options = Pairs(head.Skip(1));
            if (name == "EXDATE") e.Skipped.AddRange(value.Split(',').Select(v => new Field { Value = v, Options = options }));
            else if (!e.Fields.ContainsKey(name)) e.Fields[name] = new Field { Value = value, Options = options };
        }

        static Dictionary<string, string> Pairs(IEnumerable<string> parts)
        {
            var pairs = new Dictionary<string, string>();
            foreach (string[] p in parts.Select(p => p.Split(new[] { '=' }, 2)).Where(p => p.Length == 2)) pairs[p[0].ToUpperInvariant()] = p[1];
            return pairs;
        }

        // Single dates of a repeating event that were changed come as events of their own. The repeat leaves them out.
        static HashSet<string> MovedDates(List<RawEvent> events)
        {
            var moved = new HashSet<string>();
            foreach (RawEvent e in events.Where(e => e.Get("RECURRENCE-ID") != null))
            {
                try { moved.Add(DateKey(e, Unix(ReadTime(e.Get("RECURRENCE-ID")).Utc))); }
                catch (Exception x) when (x is FormatException || x is ArgumentException) { }
            }
            return moved;
        }

        static string DateKey(RawEvent e, long start) { return e.Text("UID") + "|" + start; }

        static IEnumerable<CalendarEvent> Dates(RawEvent e, HashSet<string> moved, DateTime fromUtc, DateTime toUtc)
        {
            var found = new List<CalendarEvent>();
            Field startField = e.Get("DTSTART"), endField = e.Get("DTEND");
            if (startField == null || e.Text("STATUS").Trim() == "CANCELLED") return found;
            Moment start = ReadTime(startField);
            long first = Unix(start.Utc), length = endField == null ? 0 : Unix(ReadTime(endField).Utc) - first;
            var skip = new HashSet<long>(e.Skipped.Select(f => Unix(ReadTime(f).Utc)));
            IEnumerable<DateTime> starts = e.Repeats && e.Get("RECURRENCE-ID") == null
                ? Repeat(start, e.Text("RRULE"), fromUtc, toUtc)
                : new[] { start.Utc }.Where(t => t >= fromUtc && t <= toUtc);
            foreach (long at in starts.Select(Unix))
            {
                if (skip.Contains(at) || (e.Repeats && moved.Contains(DateKey(e, at)))) continue;
                found.Add(new CalendarEvent
                {
                    Start = at, End = length > 0 ? at + length : 0, AllDay = start.AllDay,
                    Title = e.Get("SUMMARY") == null ? "(no name)" : Plain(e.Text("SUMMARY")),
                    About = Plain(e.Text("DESCRIPTION")),
                    Where = Plain(e.Text(e.Get("LOCATION") != null ? "LOCATION" : "CATEGORIES")),
                    Link = e.Text("URL"),
                    // The sesh event id is the number in the sesh website's address. A repeating event carries the id of its next date only.
                    Id = Regex.IsMatch(e.Text("UID"), @"^[0-9]{15,22}$") && (!e.Repeats || at == first) ? e.Text("UID") : ""
                });
            }
            return found;
        }

        static string Plain(string text)
        {
            return Regex.Replace(text, @"\\[nN]", "\n").Replace("\\,", ",").Replace("\\;", ";").Replace("\\\\", "\\");
        }

        // ---- times ----

        static Moment ReadTime(Field f)
        {
            string value = f.Value.Trim();
            if (f.Option("VALUE") == "DATE" || Regex.IsMatch(value, "^[0-9]{8}$"))
            {
                DateTime day = Parse(value.Substring(0, 8), "yyyyMMdd");
                return new Moment { Utc = ToUtc(day, TimeZoneInfo.Local), Wall = day, Zone = TimeZoneInfo.Local, AllDay = true };
            }
            if (value.EndsWith("Z", StringComparison.Ordinal))
            {
                DateTime utc = DateTime.SpecifyKind(Parse(value.TrimEnd('Z'), "yyyyMMdd'T'HHmmss"), DateTimeKind.Utc);
                // Repeats of a UTC start are counted on this PC's clock, the way sesh shows them.
                DateTime here = DateTime.SpecifyKind(TimeZoneInfo.ConvertTimeFromUtc(utc, TimeZoneInfo.Local), DateTimeKind.Unspecified);
                return new Moment { Utc = utc, Wall = here, Zone = TimeZoneInfo.Local };
            }
            TimeZoneInfo zone = FindZone(f.Option("TZID").Trim('"'));
            DateTime wall = Parse(value, "yyyyMMdd'T'HHmmss");
            return new Moment { Utc = ToUtc(wall, zone), Wall = wall, Zone = zone };
        }

        static DateTime Parse(string text, string format) { return DateTime.ParseExact(text, format, CultureInfo.InvariantCulture); }

        // A clock time that summer time jumps over counts as an hour later.
        static DateTime ToUtc(DateTime wall, TimeZoneInfo zone)
        {
            return TimeZoneInfo.ConvertTimeToUtc(zone.IsInvalidTime(wall) ? wall.AddHours(1) : wall, zone);
        }

        static TimeZoneInfo FindZone(string name)
        {
            string windows;
            WindowsZones.TryGetValue(name, out windows);
            foreach (string id in new[] { windows, name }.Where(id => !string.IsNullOrEmpty(id)))
            {
                try { return TimeZoneInfo.FindSystemTimeZoneById(id); }
                catch (TimeZoneNotFoundException) { }
                catch (InvalidTimeZoneException) { }
            }
            return TimeZoneInfo.Local;
        }

        // ---- repeats ----

        const string DayCodes = "SUMOTUWETHFRSA";

        // The starts of a repeating event: DAILY, WEEKLY with BYDAY, or MONTHLY on the same day; INTERVAL, COUNT and UNTIL.
        static IEnumerable<DateTime> Repeat(Moment start, string rule, DateTime fromUtc, DateTime toUtc)
        {
            const int MaxRounds = 2000;
            Dictionary<string, string> r = Pairs(rule.Split(';'));
            string text;
            int every = r.TryGetValue("INTERVAL", out text) ? Number(text) : 1;
            int count = r.TryGetValue("COUNT", out text) ? Number(text) : 0;
            DateTime last = toUtc;
            if (r.TryGetValue("UNTIL", out text))
            {
                DateTime until = ReadTime(new Field { Value = text, Options = new Dictionary<string, string>() }).Utc;
                if (until < last) last = until;
            }
            string how;
            r.TryGetValue("FREQ", out how);
            int[] days = r.TryGetValue("BYDAY", out text) ? WeekDays(text) : new int[0];
            if (days.Length == 0) days = new[] { (int)start.Wall.DayOfWeek };

            var starts = new List<DateTime>();
            int made = 0;
            for (int round = 0; round < MaxRounds; round++)
            {
                foreach (DateTime wall in Round(start.Wall, how, round * every, days))
                {
                    DateTime utc = ToUtc(wall, start.Zone);
                    made++;
                    if (utc > last || (count > 0 && made > count)) return starts;
                    if (utc >= fromUtc) starts.Add(utc);
                }
            }
            return starts;
        }

        static int Number(string text) { return int.Parse(text, CultureInfo.InvariantCulture); }

        static int[] WeekDays(string codes)
        {
            return codes.Split(',').Select(c => DayCodes.IndexOf(c.Substring(c.Length - 2).ToUpperInvariant(), StringComparison.Ordinal))
                .Where(at => at >= 0 && at % 2 == 0).Select(at => at / 2).OrderBy(d => d).ToArray();
        }

        // The dates one round of the rule gives: a day, a week's days, or a month's day when that month has it.
        static IEnumerable<DateTime> Round(DateTime first, string how, int steps, int[] days)
        {
            if (how == "DAILY") return new[] { first.AddDays(steps) };
            if (how == "WEEKLY")
            {
                DateTime sunday = first.AddDays(7 * steps - (int)first.DayOfWeek);
                return days.Select(d => sunday.AddDays(d)).Where(d => d >= first);
            }
            if (how == "MONTHLY") return new[] { first.AddMonths(steps) }.Where(d => d.Day == first.Day);
            return new DateTime[0];
        }
    }
}
