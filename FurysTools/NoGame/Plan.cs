// What one run loads: the game's files, then the addon and what it needs, in the game's order. Written as the Lua table
// the bench's engine starts from. The same as the rest of ../../bench/game.py and the addon search in testbench.py.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Xml;
using System.Xml.Linq;

namespace FurysTools
{
    // An addon's folder and what its manifest says.
    sealed class Addon
    {
        public readonly string Name, Folder;
        public readonly Dictionary<string, string> Head = new Dictionary<string, string>();
        public readonly List<string> Entries = new List<string>();
        public readonly List<string> Lost = new List<string>();   // files it names that aren't there

        public Addon(string folder, string name = null)
        {
            Folder = folder.TrimEnd('/', '\\');
            Name = name ?? Path.GetFileName(Folder);
            string file = ManifestOf(Folder, Name);
            if (file == null) throw new FileNotFoundException("There is no manifest in " + Folder);
            foreach (string line in NoGame.Read(file).Split('\n').Select(l => l.Trim()))
            {
                Match m = Regex.Match(line, @"^##\s*(\w+):\s*(.*)");
                if (m.Success)
                {
                    if (!Head.ContainsKey(m.Groups[1].Value)) Head[m.Groups[1].Value] = m.Groups[2].Value.Trim();
                }
                else if (line != "" && line[0] != ';' && line[0] != '#')
                {
                    // The game on a PC skips what is in a console folder (measured: see bench/game.py).
                    string entry = line.Replace('\\', '/');
                    string[] parts = entry.Split('/');
                    if (!parts.Take(parts.Length - 1).Any(p => p.Equals("console", StringComparison.OrdinalIgnoreCase))) Entries.Add(entry);
                }
            }
        }

        public static string ManifestOf(string folder, string name = null)
        {
            name = name ?? Path.GetFileName(folder.TrimEnd('/', '\\'));
            return new[] { ".addon", ".txt" }.Select(e => Path.Combine(folder, name + e)).FirstOrDefault(File.Exists);
        }

        // The names under these lines, without their version numbers.
        public IEnumerable<string> Names(params string[] keys)
        {
            return keys.Where(Head.ContainsKey).SelectMany(k => Head[k].Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries))
                .Select(d => Regex.Split(d, "[<>=]")[0]);
        }

        public IEnumerable<string> Needs { get { return Names("DependsOn", "PCDependsOn"); } }
        public IEnumerable<string> Likes { get { return Names("OptionalDependsOn", "PCOptionalDependsOn"); } }

        public List<GameFile> Files()
        {
            var files = new List<GameFile>();
            Lost.Clear();
            foreach (string entry in Entries)
            {
                string shown = Plan.Expand(entry), path = Plan.SameFile(Folder, shown);
                if (File.Exists(path)) files.Add(new GameFile { Shown = Name + "/" + shown, Path = path });
                else if (!entry.Contains("$(")) Lost.Add(shown);   // a language file that isn't there is fine, as in the game
            }
            return files;
        }
    }

    static class Plan
    {
        // The parts of the interface an addon can reach, in the order the game loads them.
        static readonly string[] Parts =
        {
            "fontstrings", "fontdefs", "ingamelocalization", "libraries", "common", "publicallingames", "pregameandingame", "appandingame", "ingame"
        };
        const string Fonts = "EsoUI/FontStrings/western/defaultfontstrings_western.xml";

        public static string Text(string s)
        {
            return "\"" + s.Replace("\\", "\\\\").Replace("\"", "\\\"").Replace("\r", "").Replace("\n", "\\n") + "\"";
        }

        static string PathText(string path) { return Text(path.Replace('\\', '/')); }

        // A manifest's line for a player with the English game on a PC.
        public static string Expand(string entry)
        {
            return Regex.Replace(entry, @"\s*\[Platform.*\]$", "").Replace("$(languageDirectory)", "esoui").Replace("$(officialLanguage)", "en")
                .Replace("$(language)", "en").Replace("$(APIVersion)", "101052");
        }

        // Windows takes Lang/EN.lua for lang/en.lua. Other systems, where this is built and tried, need the look.
        public static string SameFile(string folder, string shown)
        {
            string path = Path.Combine(folder, shown.Replace('/', Path.DirectorySeparatorChar));
            if (Path.DirectorySeparatorChar == '\\' || File.Exists(path)) return path;
            string at = folder;
            foreach (string part in shown.Split('/'))
            {
                string hit = Directory.Exists(at) ? Directory.GetFileSystemEntries(at).FirstOrDefault(e => Path.GetFileName(e).Equals(part, StringComparison.OrdinalIgnoreCase)) : null;
                if (hit == null) return path;
                at = hit;
            }
            return at;
        }

        public static List<GameFile> GameFiles()
        {
            var files = new List<GameFile>();
            foreach (string part in Parts)
            {
                var entries = part == "fontstrings" ? new List<string> { Fonts } : new Addon(Path.Combine(NoGame.Code, "esoui", part), part).Entries;
                foreach (string shown in entries.Select(Expand).Where(e => !e.EndsWith(".str", StringComparison.Ordinal)))
                {
                    string path = SameFile(NoGame.Code, shown);
                    if (File.Exists(path)) files.Add(new GameFile { Shown = shown, Path = path });
                }
            }
            return files;
        }

        // ---- window files ----

        static string Element(XElement e)
        {
            string attributes = string.Join(",", e.Attributes().Where(a => !a.IsNamespaceDeclaration).Select(a => "[" + Text(a.Name.ToString()) + "]=" + Text(a.Value)));
            string inside = string.Join(",", e.Elements().Select(Element));
            string text = string.Concat(e.Nodes().TakeWhile(n => !(n is XElement)).OfType<XText>().Select(t => t.Value)).Trim();
            return "{" + Text(e.Name.ToString()) + ",{" + attributes + "},{" + inside + "}" + (text == "" ? "" : "," + Text(text)) + "}";
        }

        public static string Window(string xml, out string problem)
        {
            problem = null;
            xml = new Regex("<GuiXml[^>]*>").Replace(xml, "<GuiXml>", 1);
            try
            {
                var settings = new XmlReaderSettings { DtdProcessing = DtdProcessing.Ignore, XmlResolver = null };
                using (XmlReader r = XmlReader.Create(new StringReader(xml), settings)) return "return " + Element(XDocument.Load(r, LoadOptions.PreserveWhitespace).Root);
            }
            catch (XmlException e)
            {
                problem = e.Message;
                return "return {}";
            }
        }

        // The engine's list of these files. Window files are written into the folder as Lua first.
        static string Rows(IEnumerable<GameFile> files, string made)
        {
            Directory.CreateDirectory(made);
            var rows = new List<string>();
            foreach (GameFile f in files)
            {
                if (f.Is(".lua")) rows.Add("{\"lua\"," + Text(f.Shown) + "," + PathText(f.Path) + "}");
                if (!f.Is(".xml")) continue;
                string to = Path.Combine(made, Short(f.Path) + ".lua"), problem;
                File.WriteAllText(to, Window(NoGame.Read(f.Path), out problem));
                rows.Add("{\"xml\"," + Text(f.Shown) + "," + PathText(to) + "}");
                if (problem != null) rows.Add("{\"bad\"," + Text(f.Shown + ": " + problem) + ",\"\"}");
            }
            return "{" + string.Join(",", rows) + "}";
        }

        static string Short(string text)
        {
            using (SHA256 sha = SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(Encoding.UTF8.GetBytes(text)), 0, 8).Replace("-", "").ToLowerInvariant();
        }

        // ---- the addon and what it needs ----

        // name -> folder, for every addon in these folders and the ones packed inside others (the game looks 3 deep).
        static Dictionary<string, string> Known(IEnumerable<string> folders)
        {
            var known = new Dictionary<string, string>();
            foreach (string f in folders) Look(f, 1, known);
            return known;
        }

        static void Look(string folder, int depth, Dictionary<string, string> known)
        {
            string[] inside;
            try { inside = Directory.GetDirectories(folder); }
            catch (IOException) { return; }
            catch (UnauthorizedAccessException) { return; }
            foreach (string path in inside.OrderBy(p => p, StringComparer.Ordinal))
            {
                string name = Path.GetFileName(path);
                if (name.StartsWith(".", StringComparison.Ordinal)) continue;
                if (Addon.ManifestOf(path) != null && !known.ContainsKey(name)) known[name] = path;
                if (depth < 3) Look(path, depth + 1, known);
            }
        }

        // The addon, everything it needs, and the optional addons it names itself. missing: name -> who needs it.
        public static List<Addon> WithNeeds(string folder, IEnumerable<string> search, Dictionary<string, string> missing)
        {
            var asked = new Addon(folder);
            Dictionary<string, string> known = Known(search);
            known[asked.Name] = asked.Folder;
            var chosen = new Dictionary<string, Addon>();
            Action<string, string> choose = null;
            choose = (name, by) =>
            {
                if (chosen.ContainsKey(name)) return;
                if (!known.ContainsKey(name))
                {
                    if (by != null && !missing.ContainsKey(name)) missing[name] = by;
                    return;
                }
                Addon a = chosen[name] = new Addon(known[name]);
                foreach (string need in a.Needs) choose(need, by == null && name != asked.Name ? null : name);   // what only an optional addon needs may be missing
                if (name == asked.Name) foreach (string like in a.Likes) choose(like, null);
            };
            choose(asked.Name, null);
            return InOrder(chosen);
        }

        // Every loaded addon that this one names in its manifest, optional or not, and what those name in turn.
        public static HashSet<string> NamedBy(Addon addon, List<Addon> load)
        {
            var reach = new HashSet<string>();
            var todo = new Stack<string>(addon.Names(Named));
            while (todo.Count > 0)
            {
                string name = todo.Pop();
                if (!reach.Add(name)) continue;
                Addon next = load.FirstOrDefault(a => a.Name == name);
                if (next != null) foreach (string dep in next.Names(Named)) todo.Push(dep);
            }
            return reach;
        }

        static readonly string[] Named = { "DependsOn", "PCDependsOn", "OptionalDependsOn", "PCOptionalDependsOn" };

        // As the game does: an addon after everything it names, optional or not.
        static List<Addon> InOrder(Dictionary<string, Addon> addons)
        {
            var done = new HashSet<string>();
            var order = new List<Addon>();
            Action<string> visit = null;
            visit = name =>
            {
                if (!addons.ContainsKey(name) || !done.Add(name)) return;
                foreach (string dep in addons[name].Names(Named)) visit(dep);
                order.Add(addons[name]);
            };
            foreach (string name in addons.Keys.OrderBy(n => n, StringComparer.Ordinal)) visit(name);
            return order;
        }

        // ---- the plan ----

        // The game's part is the same for every run on the same game code and program, so it is made once.
        static string GamePart()
        {
            string made = Path.Combine(NoGame.Folder, "made"), key = NoGame.Commit + " " + Program.Version;
            string note = Path.Combine(made, "for.txt"), rows = Path.Combine(made, "game.txt"), docs = Path.Combine(made, "docs.lua");
            if (!File.Exists(note) || File.ReadAllText(note) != key)
            {
                if (Directory.Exists(made)) Directory.Delete(made, true);
                List<GameFile> files = GameFiles();
                string list = Rows(files, Path.Combine(made, "windows"));
                File.WriteAllText(docs, new GameDocs(NoGame.Code, files).Lua());
                File.WriteAllText(rows, list);
                File.WriteAllText(note, key);
            }
            return "docs=" + PathText(docs) + ",language=\"en\",game=" + File.ReadAllText(rows);
        }

        // Writes the plan for one step; script is null for the plain login. result: where the engine writes its findings.
        public static string Write(List<Addon> addons, string script, string result)
        {
            string windows = Path.Combine(NoGame.Work, "windows");
            IEnumerable<string> list = addons.Select(a => "{name=" + Text(a.Name) + ",folder=" + PathText(a.Folder) + ",head={"
                + string.Join(",", a.Head.OrderBy(h => h.Key, StringComparer.Ordinal).Select(h => "[" + Text(h.Key) + "]=" + Text(h.Value)))
                + "},savedFile=nil,files=" + Rows(a.Files(), windows) + "}");
            string file = result + ".plan.lua";
            File.WriteAllText(file, string.Format(CultureInfo.InvariantCulture, "return {{{0},out={1},addons={{{2}}}{3},cautious=true}}\n",
                GamePart(), PathText(result), string.Join(",", list), script == null ? "" : ",script=" + PathText(Path.Combine(NoGame.Bench, script))));
            return file;
        }
    }
}
