// Writes Guild Toolset's Data\Calendar.lua, the file the game reads at login and at /reloadui.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using FurysAddonChecker;

namespace FurysTools
{
    // One guild's part of the file.
    sealed class GuildCalendar
    {
        public long Guild;
        public string Problem = "";
        public List<CalendarEvent> Events;
    }

    static class CalendarFile
    {
        const int PieceLength = 100, LineWidth = 140;   // the Addon Test Bench's widest line
        const int MaxTitle = 120, MaxAbout = 600, MaxWhere = 80, MaxLink = 300, MaxProblem = 200, MaxRole = 40, MaxName = 60;
        const string In = "                ";

        public static void Write(string file, DateTime nowUtc, string signIn, IEnumerable<GuildCalendar> guilds)
        {
            string text = "-- Fury's Guild Toolset: the Calendar tab's events from sesh. Written by Fury's Tools " + Program.Version + "\n" +
                "-- on " + DateTime.Now.ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture) +
                ". Every run writes it again: don't edit it by hand.\n" +
                "FurysGuildToolset.calendarFeed = {\n" +
                "    read = " + CalendarFeed.Unix(nowUtc) + ",\n" +
                "    helper = \"" + Program.Version + "\",\n" +
                "    signin = \"" + signIn + "\",\n" +
                "    guilds = {\n" + string.Join("\n", guilds.Select(Guild)) + "\n    },\n}";
            // The game never finds a half-written file: a finished one takes the old one's place.
            Helper.WriteFile(file + ".tmp", text);
            if (File.Exists(file)) File.Replace(file + ".tmp", file, null);
            else File.Move(file + ".tmp", file);
        }

        static string Guild(GuildCalendar g)
        {
            string problem = g.Problem == "" ? "" : ", err = " + Quote(g.Problem, MaxProblem, "");
            return "        [" + g.Guild + "] = { count = " + g.Events.Count + problem + ", events = {\n" +
                string.Join("\n", g.Events.Select(Event)) + "\n        } },";
        }

        static string Event(CalendarEvent e)
        {
            var parts = new List<string> { "s = " + e.Start + (e.End > 0 ? ", e = " + e.End : "") };
            parts.Add("t = " + Quote(e.Title, MaxTitle, In + "    "));
            if (e.About != "") parts.Add("d = " + Quote(e.About, MaxAbout, In + "    "));
            if (e.Where != "") parts.Add("w = " + Quote(e.Where, MaxWhere, In + "    "));
            if (e.Link != "") parts.Add("u = " + Quote(e.Link, MaxLink, In + "    "));
            if (e.AllDay) parts.Add("allDay = true");
            if (e.Id != "") parts.Add("id = \"" + e.Id + "\"");
            if (e.Roles != null) parts.Add("r = {\n" + string.Join("\n", e.Roles.Select(Role)) + "\n" + In + "}");
            return "            {\n" + string.Join("\n", parts.Select(p => In + p + ",")) + "\n            },";
        }

        static string Role(SignUpRole r)
        {
            string head = In + "    { n = " + Quote(r.Name, MaxRole, In + "        ") + ", l = " + r.Limit + ", p = {";
            if (r.People.Count == 0) return head + " } },";
            return head + "\n" + Pack(r.People.Select(p => Quote(p, MaxName, In + "            ")), In + "        ") + "\n" + In + "    } },";
        }

        // A Lua text the game can show: no emoji (its font has none), no color codes, cut at max. A long one is written as
        // pieces on lines of their own.
        static string Quote(string text, int max, string indent)
        {
            text = Regex.Replace(text, @"[\x00-\x08\x0B-\x1F\x7F\uD800-\uDFFF\uFE0F\u200D]", "");
            text = Regex.Replace(Regex.Replace(text, @"[ \t]{2,}", " "), "(?m)^ | $", "").Replace("|", "||");
            if (text.Length > max) text = text.Substring(0, max).TrimEnd() + "...";
            var pieces = new List<string>();
            var piece = new StringBuilder();
            foreach (char c in text)
            {
                string part = c == '\\' ? "\\\\" : c == '"' ? "\\\"" : c == '\n' ? "\\n" : c.ToString();
                if (piece.Length + part.Length > PieceLength)
                {
                    pieces.Add("\"" + piece + "\"");
                    piece.Clear();
                }
                piece.Append(part);
            }
            pieces.Add("\"" + piece + "\"");
            return string.Join(" ..\n" + indent, pieces);
        }

        // Items with commas between them, on lines no wider than the limit.
        static string Pack(IEnumerable<string> items, string indent)
        {
            var lines = new List<string>();
            string line = "";
            foreach (string item in items)
            {
                if (line != "" && indent.Length + line.Length + item.Length + 2 > LineWidth)
                {
                    lines.Add(indent + line.TrimEnd());
                    line = "";
                }
                line += item + ", ";
            }
            lines.Add(indent + line.TrimEnd());
            return string.Join("\n", lines);
        }

        // When the file was last written and how many events it has, for the window. Null when there is no such file yet.
        public static string Summary(string file)
        {
            if (!File.Exists(file)) return null;
            string text = File.ReadAllText(file, Encoding.UTF8);
            Match read = Regex.Match(text, @"^    read = ([0-9]+)", RegexOptions.Multiline);
            if (!read.Success) return null;
            int events = Regex.Matches(text, @"^        \[[0-9]+\] = \{ count = ([0-9]+)", RegexOptions.Multiline).Cast<Match>()
                .Sum(m => int.Parse(m.Groups[1].Value, CultureInfo.InvariantCulture));
            DateTime when = new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(long.Parse(read.Groups[1].Value, CultureInfo.InvariantCulture));
            return Calendar.Show(when) + ", " + Calendar.Count(events, "event");
        }
    }
}
