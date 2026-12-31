// The Inventory and Character tools: they read what the addons saved and write a file. The same results as
// ExportToExcel.ps1 and OfflineViewer.ps1 in the addons' own WindowsTools folders.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using FurysAddonChecker;

namespace FurysTools
{
    static class SavedRows
    {
        // Every "<mark>|..." text in a saved file, however the game laid the file out. The game writes a list's rows in any
        // order ([2] can stand above [1]), so each list is put back in the order of its numbers: its header row is [1].
        public static IEnumerable<string> Find(string text, string mark)
        {
            var list = new List<KeyValuePair<int, string>>();
            int end = 0;
            foreach (Match m in Regex.Matches(text, @"(?:\[(\d+)\]\s*=\s*)?""" + mark + @"\|((?:[^""\\]|\\.)*)"""))
            {
                // Anything but a comma between two rows: another list starts here.
                if (list.Count > 0 && text.Substring(end, m.Index - end).Trim(' ', '\t', '\r', '\n', ',').Length > 0)
                {
                    foreach (var row in list.OrderBy(r => r.Key)) yield return row.Value;
                    list.Clear();
                }
                int number = m.Groups[1].Success ? int.Parse(m.Groups[1].Value) : list.Count + 1;
                list.Add(new KeyValuePair<int, string>(number, Regex.Replace(m.Groups[2].Value, @"\\(.)", Unescape)));
                end = m.Index + m.Length;
            }
            foreach (var row in list.OrderBy(r => r.Key)) yield return row.Value;
        }

        // Text inside a saved file is written the Lua way: \t is a tab, \" a quote, \\ a backslash.
        static string Unescape(Match m)
        {
            switch (m.Groups[1].Value)
            {
                case "t": return "\t";
                case "n":
                case "r": return " ";
                default: return m.Groups[1].Value;
            }
        }

        public static string Csv(string row)
        {
            return string.Join(",", row.Split('\t').Select(f => "\"" + f.Replace("\"", "\"\"") + "\""));
        }

        // Excel needs the mark at the start of the file (BOM) to read the letters right.
        public static void WriteCsv(string path, IEnumerable<string> lines)
        {
            File.WriteAllLines(path, lines, new UTF8Encoding(true));
        }

        public static string Stamp { get { return DateTime.Now.ToString("yyyy-MM-dd HHmm"); } }

        // The saved files that are there, or none.
        public static List<string> Existing(string addon) { return Places.SavedData(addon).Where(File.Exists).ToList(); }

        public static string Count(int n, string one, string many) { return n.ToString("N0") + " " + (n == 1 ? one : many); }
    }

    static class InventoryTools
    {
        const string Addon = "FurysInventoryLedger";

        public static Outcome Excel(Places places)
        {
            // The newest list wins when both the NA and the EU game folder have one.
            string file = null, text = null;
            long newest = -1;
            foreach (string path in SavedRows.Existing(Addon))
            {
                string found = File.ReadAllText(path);
                if (SavedRows.Find(found, "FIL").Take(2).Count() < 2) continue;
                long built = Built(found);
                if (built <= newest) continue;
                newest = built;
                file = path;
                text = found;
            }
            if (file == null)
            {
                return Outcome.Failed("There is no item list yet. In game, open Settings > Addons > Fury's Inventory Toolset and click "
                    + "Prepare the Excel file. Then click Export to Excel here again.");
            }
            List<string> rows = SavedRows.Find(text, "FIL").Select(SavedRows.Csv).ToList();
            string target = places.Export("ESO Inventory " + SavedRows.Stamp + ".csv");
            SavedRows.WriteCsv(target, rows);
            string when = newest > 0
                ? DateTimeOffset.FromUnixTimeSeconds(newest).LocalDateTime.ToString(" 'The list was prepared in game on' yyyy-MM-dd 'at' HH:mm'.'")
                : "";
            return Outcome.Done("Saved " + SavedRows.Count(rows.Count - 1, "item", "items") + " in your Exports folder: "
                + Path.GetFileName(target) + "." + when, target);
        }

        static long Built(string text)
        {
            Match m = Regex.Match(text, @"\[""exportBuilt""\]\s*=\s*(\d+)");
            long built;
            return m.Success && long.TryParse(m.Groups[1].Value, out built) ? built : 0;
        }
    }

    static class CharacterTools
    {
        const string Addon = "FurysCharacterTracker";
        const string NoData = "There is no saved character data yet. Log in with Fury's Character Toolset on, then log out or "
            + "type /reloadui, and click again.";

        // ---- Excel ----

        public const string Always = "ESO Characters.csv", BoardName = "Fury's Character Tracker.html";

        public static List<string> SavedFiles { get { return SavedRows.Existing(Addon); } }

        public static Outcome Excel(Places places) { return Save(Dated(places)); }

        // Always the same file. While Excel has it open it can't be replaced, and a dated one is saved beside it.
        public static Outcome SaveAlways(Places places)
        {
            try { return Save(places.Export(Always)); }
            catch (IOException) { return Save(Dated(places)); }
        }

        static string Dated(Places places) { return places.Export("ESO Characters " + SavedRows.Stamp + ".csv"); }

        static Outcome Save(string target)
        {
            int leftOut;
            List<string> rows = Rows(SavedFiles, out leftOut);
            if (rows.Count <= 1) return Outcome.Failed(NoData);
            SavedRows.WriteCsv(target, rows);
            string note = leftOut == 0 ? "" : " Left out " + SavedRows.Count(leftOut, "account", "accounts")
                + " saved by another version of the addon: log in on each once to add them.";
            return Outcome.Done("Saved " + SavedRows.Count(rows.Count - 1, "character", "characters") + ": "
                + Path.GetFileName(target) + "." + note, target);
        }

        // One header row, then every account's characters whose columns match it. The rows of an account follow its
        // own header row; other columns mean another addon version, and those rows are left out.
        static List<string> Rows(IEnumerable<string> files, out int leftOut)
        {
            var rows = new List<string>();
            string header = null;
            bool skip = false;
            leftOut = 0;
            foreach (string line in files.SelectMany(f => SavedRows.Find(File.ReadAllText(f), "FCT")))
            {
                string first = line.Split('\t')[0];
                if (first == "Name")   // a header from before addon version 1.5.0
                {
                    skip = true;
                    leftOut++;
                    continue;
                }
                if (first == "Account")
                {
                    skip = header != null && line != header;
                    if (skip) leftOut++;
                    if (header != null) continue;
                    header = line;
                }
                if (!skip) rows.Add(SavedRows.Csv(line));
            }
            return rows;
        }

        // ---- the board ----

        // The page holds the saved files as text and reads the Lua inside by itself.
        public static Outcome Board(Places places)
        {
            List<string> files = SavedRows.Existing(Addon);
            if (files.Count == 0) return Outcome.Failed(NoData);
            string html;
            using (var r = new StreamReader(typeof(CharacterTools).Assembly.GetManifestResourceStream("viewer.html"), Encoding.UTF8))
            {
                html = r.ReadToEnd();
            }
            html = html.Replace("\"__FCT_FILES__\"", "[" + string.Join(",", files.Select(Entry)) + "]");
            if (UsesGameLook(files[0])) html = html.Replace("<body>", "<body class=\"eso\">");
            string target = places.Export(BoardName);
            File.WriteAllText(target, html, Helper.Utf8);
            return Outcome.Done("Built the character board: " + Path.GetFileName(target) + ".", target);
        }

        static string Entry(string file)
        {
            string server = Path.GetFileName(Path.GetDirectoryName(Path.GetDirectoryName(file)));
            long time = new DateTimeOffset(File.GetLastWriteTimeUtc(file)).ToUnixTimeSeconds();
            return "{\"folder\":" + Script(server) + ",\"time\":" + time + ",\"text\":" + Script(File.ReadAllText(file)) + "}";
        }

        // A text for the page's own script: "<" is written as a code, so nothing in it can end the script.
        static string Script(string text)
        {
            var b = new StringBuilder(text.Length + text.Length / 8);
            b.Append('"');
            foreach (char c in text)
            {
                if (c == '"' || c == '\\') b.Append('\\').Append(c);
                else if (c == '\n') b.Append("\\n");
                else if (c == '\r') b.Append("\\r");
                else if (c == '\t') b.Append("\\t");
                else if (c < ' ' || c == '<' || c == '\u2028' || c == '\u2029') b.Append("\\u").Append(((int)c).ToString("x4"));
                else b.Append(c);
            }
            return b.Append('"').ToString();
        }

        // The page follows the addon's Theme box, kept in LibFury's saved data: Character Toolset's own pick first,
        // then the one for all addons.
        static bool UsesGameLook(string savedFile)
        {
            string saved = Path.Combine(Path.GetDirectoryName(savedFile), "LibFury.lua");
            if (!File.Exists(saved)) return false;
            Match look = Regex.Match(File.ReadAllText(saved), @"\[""look""\]\s*=\s*\{(?<body>(?:[^{}]|\{[^{}]*\})*)\}");
            string body = look.Groups["body"].Value;
            Match own = Regex.Match(body, @"\[""Fury's Character (?:Toolset|Tracker)""\]\s*=\s*""(?<t>fury|eso)""");
            return own.Success ? own.Groups["t"].Value == "eso" : Regex.IsMatch(body, @"\[""all""\]\s*=\s*""eso""");
        }
    }
}
