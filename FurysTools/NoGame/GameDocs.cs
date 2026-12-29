// What the game's documentation and its own code say about functions, constants, events and window parts, written as
// one Lua table for the bench's engine. The same as documentation() and write_documentation() in ../../bench/game.py,
// which says why each part is there; Check/ compares the two.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace FurysTools
{
    sealed class GameDocs
    {
        sealed class Call { public List<string> Takes, Gives = new List<string>(); }

        readonly Dictionary<string, Call> api = new Dictionary<string, Call>();
        readonly Dictionary<string, Dictionary<string, Call>> methods = new Dictionary<string, Dictionary<string, Call>>();
        readonly Dictionary<string, List<string>> events = new Dictionary<string, List<string>>();
        readonly Dictionary<string, List<string>> layout = new Dictionary<string, List<string>>();
        readonly Dictionary<string, List<string>> enums = new Dictionary<string, List<string>>();
        readonly Dictionary<string, string> parents = new Dictionary<string, string>();
        readonly Dictionary<string, string> access = new Dictionary<string, string>();
        readonly Dictionary<string, string> handlers = new Dictionary<string, string>();
        readonly Dictionary<string, long> constants = new Dictionary<string, long>();
        readonly Dictionary<string, List<long>> enumValues = new Dictionary<string, List<long>>();
        readonly List<string> lua, windows;   // the game's own files, read once

        public GameDocs(string code, IEnumerable<GameFile> files)
        {
            var all = files.ToList();
            lua = all.Where(f => f.Is(".lua")).Select(f => NoGame.Read(f.Path)).ToList();
            windows = all.Where(f => f.Is(".xml")).Select(f => NoGame.Read(f.Path)).ToList();
            ReadDocumentation(NoGame.Read(Path.Combine(code, "ESOUIDocumentation.txt")).Split('\n'));
            ReadConstants(NoGame.Read(Path.Combine(code, "esoui", "ingamelocalization", "localizegeneratedstrings.lua")));
        }

        // ---- the documentation ----

        static List<string> Kinds(string s)
        {
            var kinds = new List<string>();
            foreach (Match m in Regex.Matches(s, @"(?:\*([^*]+)\*|(\[[^\]]+\]:nilable))\s*_([A-Za-z0-9_]+)_"))
            {
                string kind = m.Groups[1].Success ? m.Groups[1].Value : m.Groups[2].Value;
                Match e = Regex.Match(kind, @"^\[([^|\]]+)\|");
                kinds.Add((e.Success ? "E:" + e.Groups[1].Value : kind.Split(':')[0].Trim()) + (kind.Contains(":nilable") ? "?" : ""));
            }
            return kinds;
        }

        static T Under<T>(Dictionary<string, T> d, string key) where T : new()
        {
            T value;
            if (!d.TryGetValue(key, out value)) d[key] = value = new T();
            return value;
        }

        void ReadDocumentation(string[] lines)
        {
            string section = null, sub = null;
            Call last = null;
            foreach (string l in lines)
            {
                if (l.StartsWith("h2. ", StringComparison.Ordinal)) { section = l.Substring(4).Trim(); last = null; continue; }
                if (l.StartsWith("h3. ", StringComparison.Ordinal) || l.StartsWith("h5. ", StringComparison.Ordinal)) { sub = l.Substring(4).Trim(); last = null; continue; }
                if (section == "Object API" && l.Contains("[") && !l.StartsWith("*", StringComparison.Ordinal))
                {
                    foreach (Match m in Regex.Matches(l, @"\[(\w+)\|")) parents[m.Groups[1].Value] = sub;
                }
                if (section == "UI XML Layout")
                {
                    Match m = Regex.Match(l, @"^\* ScriptArguments: local (.*) = \.\.\.");
                    if (m.Success) handlers[sub] = m.Groups[1].Value;
                    m = Regex.Match(l, @"^\* \[(Child|Inherits): (\w+)\|");
                    if (m.Success && !string.IsNullOrEmpty(sub)) Under(layout, sub).Add(m.Groups[2].Value);
                    continue;
                }
                Match item = Regex.Match(l, @"^\* ([A-Za-z_]\w*)(.*)$");
                if (item.Success)
                {
                    Item(section, sub, item.Groups[1].Value, item.Groups[2].Value, ref last);
                    continue;
                }
                Match gives = Regex.Match(l, @"^\*\* _Returns:_ (.*)$");
                if (gives.Success && last != null) last.Gives = Kinds(gives.Groups[1].Value);
            }
        }

        void Item(string section, string sub, string name, string rest, ref Call last)
        {
            switch (section)
            {
                case "Global Variables": Under(enums, sub).Add(name); break;
                case "Game API":
                case "VM Functions":
                    last = api[name] = new Call { Takes = Kinds(Regex.Replace(rest, @"\*(private|protected)\*", "")) };
                    Match kept = Regex.Match(rest, @"\*(private|protected)\*");
                    if (kept.Success) access[name] = kept.Groups[1].Value;
                    break;
                case "Object API":
                    last = Under(methods, sub)[name] = new Call { Takes = Kinds(Regex.Replace(rest, @"\*(private|protected[\w-]*)\*", "")) };
                    break;
                case "Events": events[name] = Kinds(rest); break;
            }
        }

        // ---- the numbers behind the constants' names ----

        // The table of known values stands in game.py, which is in this program for it.
        static Dictionary<string, long> KnownValues()
        {
            string table = Regex.Match(NoGame.FromProgram("game.py"), "for line in \"\"\"(.*?)\"\"\"", RegexOptions.Singleline).Groups[1].Value;
            var values = new Dictionary<string, long>();
            foreach (string pair in table.Split(new[] { '|', '\n', '\r' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string[] parts = pair.Split(' ');
                values[parts[0]] = long.Parse(parts[1], CultureInfo.InvariantCulture);
            }
            if (values.Count == 0) throw new InvalidOperationException("game.py has no table of values.");
            return values;
        }

        static string Letters(string s) { return Regex.Replace(s.ToLowerInvariant(), "[^a-z0-9]", ""); }

        static string CommonStart(List<string> names)
        {
            List<string> sorted = names.OrderBy(n => n, StringComparer.Ordinal).ToList();
            string min = sorted.First(), max = sorted.Last();
            int i = 0;
            while (i < min.Length && i < max.Length && min[i] == max[i]) i++;
            return min.Substring(0, i);
        }

        // ITEMTYPE_FOOD is 4 because the game's text SI_ITEMTYPE4 is "Food".
        static Dictionary<string, long> ByText(string family, List<string> names, Dictionary<string, Dictionary<long, string>> texts)
        {
            var got = new Dictionary<string, long>();
            Dictionary<long, string> rows;
            if (!texts.TryGetValue(Regex.Replace(family.ToUpperInvariant(), "[^A-Z]", ""), out rows)) return got;
            ILookup<string, long> numbers = rows.ToLookup(r => Letters(r.Value), r => r.Key);
            string start = CommonStart(names);
            int cut = start.LastIndexOf('_') + 1;
            foreach (string n in names)
            {
                List<long> hits = numbers[Letters(n.Substring(cut))].ToList();
                if (hits.Count == 1) got[n] = hits[0];
            }
            return got;
        }

        // Values the game's own code states: assert(20 == BAG_MAX_VALUE). A name with two values is left out.
        Dictionary<string, long> Asserted()
        {
            var got = new Dictionary<string, long>();
            var twice = new HashSet<string>();
            foreach (string text in lua)
            {
                foreach (Match m in Regex.Matches(text, @"assert\(\s*([A-Z][A-Z0-9_]+|-?\d+)\s*==\s*([A-Z][A-Z0-9_]+|-?\d+)\s*[,)]"))
                {
                    long a, b, was;
                    bool first = long.TryParse(m.Groups[1].Value, out a), second = long.TryParse(m.Groups[2].Value, out b);
                    if (first == second) continue;
                    string name = m.Groups[second ? 1 : 2].Value;
                    long value = second ? b : a;
                    if (!got.TryGetValue(name, out was)) got[name] = value;
                    else if (was != value) twice.Add(name);
                }
            }
            foreach (string name in twice) got.Remove(name);
            return got;
        }

        void ReadConstants(string strings)
        {
            var texts = new Dictionary<string, Dictionary<long, string>>();
            foreach (Match m in Regex.Matches(strings, @"^\s*""(.*)"", -- SI_([A-Z_]+?)(\d+)\s*$", RegexOptions.Multiline))
            {
                Under(texts, m.Groups[2].Value.Replace("_", ""))[long.Parse(m.Groups[3].Value, CultureInfo.InvariantCulture)] = m.Groups[1].Value;
            }
            Dictionary<string, long> values = KnownValues();
            foreach (var family in enums)
            {
                Dictionary<string, long> known = Number(family.Value, values, ByText(family.Key, family.Value, texts));
                foreach (var c in known) constants[c.Key] = c.Value;
                enumValues[family.Key] = known.Values.Distinct().OrderBy(v => v).ToList();
            }
            foreach (var c in values) if (!constants.ContainsKey(c.Key)) constants[c.Key] = c.Value;
            foreach (var c in Asserted()) constants[c.Key] = c.Value;
        }

        // One family's numbers: known ones first, the rest counted through, its first and last names from the others.
        static Dictionary<string, long> Number(List<string> names, Dictionary<string, long> values, Dictionary<string, long> byText)
        {
            var known = new Dictionary<string, long>();
            foreach (string n in names.Where(values.ContainsKey)) known[n] = values[n];
            foreach (var t in byText) if (!known.ContainsKey(t.Key)) known[t.Key] = t.Value;
            var ends = names.Where(n => Regex.IsMatch(n, "_(ITERATION_BEGIN|MIN_VALUE|ITERATION_END|MAX_VALUE)$")).ToList();
            var used = new HashSet<long>(known.Values);
            long free = 1;
            foreach (string n in names)
            {
                if (known.ContainsKey(n) || ends.Contains(n)) continue;
                if (IsNone(n) && !used.Contains(0)) known[n] = 0;
                else
                {
                    while (used.Contains(free)) free++;
                    known[n] = free;
                }
                used.Add(known[n]);
            }
            foreach (string n in ends)
            {
                List<long> real = known.Where(k => !ends.Contains(k.Key)).Select(k => k.Value).DefaultIfEmpty(0).ToList();
                if (n.EndsWith("_ITERATION_BEGIN", StringComparison.Ordinal))
                {
                    List<long> some = known.Where(k => !ends.Contains(k.Key) && !IsNone(k.Key)).Select(k => k.Value).ToList();
                    if (some.Count > 0) real = some;
                }
                known[n] = Regex.IsMatch(n, "(BEGIN|MIN_VALUE)$") ? real.Min() : real.Max();
            }
            return known;
        }

        static bool IsNone(string name) { return Regex.IsMatch(name, "_(NONE|INVALID)$"); }

        // ---- names the game's own files use ----

        static HashSet<string> Names(IEnumerable<string> texts, string pattern, RegexOptions options = RegexOptions.None)
        {
            var find = new Regex(pattern, options);
            return new HashSet<string>(texts.SelectMany(t => find.Matches(t).Cast<Match>()).Select(m => m.Groups[1].Value));
        }

        // Names a window file gives where a number belongs, that nothing defines: the real game has a value for each.
        Dictionary<string, string> WindowNumbers(HashSet<string> given)
        {
            const string Where = "maxInputCharacters|offsetX|offsetY|x|y|minX|minY|maxX|maxY|width|height";
            var numbers = new Dictionary<string, string>();
            foreach (string text in windows)
            {
                foreach (Match m in Regex.Matches(text, @"\b(" + Where + @")=""([A-Z][A-Z0-9_]{3,})"""))
                {
                    string n = m.Groups[2].Value;
                    if (!constants.ContainsKey(n) && !given.Contains(n) && !n.StartsWith("ZO_", StringComparison.Ordinal)) numbers[n] = m.Groups[1].Value;
                }
            }
            return numbers;
        }

        // ---- the table ----

        public string Lua()
        {
            var o = new StringBuilder("local D={api={},methods={},parents={},events={},enums={},const={},access={},handlers={},layout={}}\n");
            Part(o, api, (k, v) => "D.api[" + k + "]=" + Line(v), 800);
            Part(o, events, (k, v) => "D.events[" + k + "]=" + List(v));
            Part(o, constants, (k, v) => "D.const[" + k + "]=" + v);
            Part(o, enumValues, (k, v) => "D.enums[" + k + "]={" + string.Join(",", v) + "}");
            Part(o, parents, (k, v) => "D.parents[" + k + "]=" + Plan.Text(v));
            Part(o, handlers, (k, v) => "D.handlers[" + k + "]=" + Plan.Text(v));
            Part(o, layout, (k, v) => "D.layout[" + k + "]=" + List(v));
            Part(o, access, (k, v) => "D.access[" + k + "]=" + Plan.Text(v));
            foreach (var kind in methods.OrderBy(m => m.Key, StringComparer.Ordinal))
            {
                string name = "D.methods[" + Plan.Text(kind.Key) + "]";
                o.Append(name + "={}\n");
                Part(o, kind.Value, (k, v) => name + "[" + k + "]=" + Line(v), 800);
            }
            HashSet<string> given = Names(lua, @"^\s*([A-Z][A-Z0-9_]{3,}) = ", RegexOptions.Multiline);
            Set(o, "gameNames", given);
            HashSet<string> calls = Names(lua, @"(?<![.:\w])((?:Get|Is|Has|Can|Does|Are|Should|Set|Request|Convert)[A-Z][A-Za-z0-9]+)\s*\(");
            calls.ExceptWith(Names(lua, @"\b([A-Za-z_][A-Za-z0-9_]*)\s*="));
            calls.ExceptWith(Names(lua, @"function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\("));
            calls.ExceptWith(api.Keys);
            Set(o, "gameCalls", calls);
            Set(o, "gameWords", Names(lua.Concat(windows), @"\b([A-Z][A-Z0-9_]{3,})\b"));
            HashSet<string> keys = Names(lua, @"\[([A-Z][A-Z0-9_]{3,})\]\s*=[^=]");
            keys.ExceptWith(given);
            keys.ExceptWith(Names(lua, @"\blocal\s+([A-Z][A-Z0-9_]{3,})\b"));
            keys.ExceptWith(constants.Keys);
            o.Append("D.keyNames={}\n");
            Part(o, keys.ToDictionary(k => k, k => ""), (k, v) => "D.keyNames[#D.keyNames+1]=" + k);
            o.Append("D.xmlNames={}\n");
            Part(o, WindowNumbers(given), (k, v) => "D.xmlNames[" + k + "]=" + Plan.Text(v));
            return o.Append("return D\n").ToString();
        }

        static string List(IEnumerable<string> items) { return "{" + string.Join(",", items.Select(Plan.Text)) + "}"; }

        static string Line(Call c) { return "{a=" + List(c.Takes) + ",r=" + List(c.Gives) + "}"; }

        static void Set(StringBuilder o, string table, IEnumerable<string> names)
        {
            o.Append("D." + table + "={}\n");
            Part(o, names.ToDictionary(n => n, n => ""), (k, v) => "D." + table + "[" + k + "]=true");
        }

        // A to Z, cut into functions, because one Lua function can hold only so many values.
        static void Part<T>(StringBuilder o, Dictionary<string, T> items, Func<string, T, string> line, int size = 1500)
        {
            List<string> lines = items.OrderBy(i => i.Key, StringComparer.Ordinal).Select(i => line(Plan.Text(i.Key), i.Value) + "\n").ToList();
            for (int i = 0; i < lines.Count; i += size) o.Append("(function()\n" + string.Concat(lines.Skip(i).Take(size)) + "end)();\n");
        }
    }
}
