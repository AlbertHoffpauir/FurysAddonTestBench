// Runs an addon through the bench step by step and sorts what it finds. The same steps, words and rules as
// ../../bench/testbench.py: what is the addon's, what belongs to an addon loaded along with it, and what the bench
// itself could not follow, which is never held against the addon.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

namespace FurysTools
{
    sealed class Finding
    {
        public string Kind, Addon, File, Line, Text, Trace;
        public string[] Via = new string[0];   // the addons whose call led here
        public string By = "";                 // the tested addon it counts for, when it is inside a library that addon called
        public int Times;

        public string Where
        {
            get
            {
                string spot = File == "" ? Addon : Line == "" ? File : File + ":" + Line;
                return By == "" ? spot : "in " + Addon + (File == "" ? "" : ", " + spot) + ", called by " + By;
            }
        }
    }

    // How a kind of finding is told. Sure: an error or a refusal, proven by the run. The rest needs a person to look.
    sealed class FindingKind
    {
        public string Id, Tag, Meaning;
        public bool Sure;
    }

    sealed class Step
    {
        public string Title, What, Script;
    }

    // What one step found.
    sealed class StepResult
    {
        public Step Step;
        public string Stopped;                                        // why it did not finish, or null
        public string Skipped;                                        // why it was not run, or null
        public List<Finding> Found = new List<Finding>();             // in the tested addon
        public List<Finding> Along = new List<Finding>();             // in addons that were only loaded with it
        public List<string> Did = new List<string>();
        public List<string> NotTested = new List<string>();           // the bench's own gaps
        public int Quiet;                                             // small things the bench could not follow
    }

    sealed class RunResult
    {
        public string Addon;
        public string TooBig;                                         // a file the bench's Lua can't hold, or null
        public List<string> With = new List<string>(), LostFiles = new List<string>();
        public List<StepResult> Steps = new List<StepResult>();

        public IEnumerable<Finding> Found { get { return Steps.SelectMany(s => s.Found); } }
        public int Sure { get { return Found.Count(f => NoGameRun.KindOf(f).Sure); } }
        public int ToLookAt { get { return Found.Count(f => !NoGameRun.KindOf(f).Sure); } }
        public bool Whole { get { return TooBig == null && Steps.All(s => s.Stopped == null && s.NotTested.Count == 0); } }

        public string Summary
        {
            get
            {
                if (TooBig != null) return "Not tested: a file is larger than this test can hold. The game loads it, so it is not the addon's fault.";
                string found = Sure + ToLookAt == 0 ? "Nothing found"
                    : string.Join(", ", new[] { Sure > 0 ? Sure + " to fix" : "", ToLookAt > 0 ? ToLookAt + " for you to look at" : "" }.Where(t => t != ""));
                return found + (Whole ? "." : ", but not everything could be tested.");
            }
        }
    }

    static class NoGameRun
    {
        public static readonly FindingKind[] Kinds =
        {
            new FindingKind { Id = "error", Tag = "Error", Meaning = "a Lua error a player would see", Sure = true },
            new FindingKind { Id = "setup", Tag = "Not loaded", Meaning = "the game would not load it", Sure = true },
            new FindingKind { Id = "fail", Tag = "Errors while used", Meaning = "errors came up while this was used", Sure = true },
            new FindingKind { Id = "misuse", Tag = "Refused by the game", Meaning = "the game would refuse or ignore this", Sure = true },
            new FindingKind { Id = "fit", Tag = "Text may not fit", Meaning = "a text is wider than its room" },
            new FindingKind { Id = "over", Tag = "Text over text", Meaning = "a text lies over another text or a button" },
            new FindingKind { Id = "empty", Tag = "Nothing to read", Meaning = "a button or a choice shows no text" },
            new FindingKind { Id = "look", Tag = "Worth a look", Meaning = "yours to judge" }
        };
        static readonly string[] Quiet = { "engine", "game", "blind", "unknown", "madeup" };   // the bench's own limits

        static readonly Step[] Steps =
        {
            new Step { Title = "Login", What = "the addon loads and the player logs in" },
            new Step { Title = "Settings", What = "every control on its settings pages is used once", Script = "play/settings_click.lua" },
            new Step { Title = "Windows", What = "its chat commands are typed and its windows clicked through", Script = "play/windows.lua" }
        };
        const int StepMinutes = 5;

        public static FindingKind KindOf(Finding f) { return Kinds.FirstOrDefault(k => k.Id == f.Kind); }

        // Tests one addon. Needs the game's code on this PC (NoGame.GetCode).
        public static RunResult Test(string folder, string addOns, Action<string> say, CancellationToken stop)
        {
            folder = Path.GetFullPath(folder);
            string lua = NoGame.Unpack();
            if (Directory.Exists(NoGame.Work)) Directory.Delete(NoGame.Work, true);
            Directory.CreateDirectory(NoGame.Work);
            var missing = new Dictionary<string, string>();
            var search = new[] { Path.GetDirectoryName(folder), addOns }.Where(f => !string.IsNullOrEmpty(f)).Distinct();
            List<Addon> load = Plan.WithNeeds(folder, search, missing);
            if (missing.Count > 0)
            {
                throw new ToolProblem("It needs addons that aren't on this PC, so the game would not load it either:\n\n"
                    + string.Join("\n", missing.OrderBy(m => m.Key).Select(m => m.Key + " (needed by " + m.Value + ")")));
            }
            string name = Path.GetFileName(folder);
            Addon tested = load.First(a => a.Name == name);
            tested.Files();
            var result = new RunResult { Addon = name, LostFiles = tested.Lost.ToList(), With = load.Where(a => a != tested).Select(a => a.Name).ToList() };
            var sort = new Sorter { Tested = name, Loaded = load.Select(a => a.Name).ToList(), Named = Plan.NamedBy(tested, load) };
            foreach (Step step in Steps)
            {
                stop.ThrowIfCancellationRequested();
                var done = new StepResult { Step = step };
                result.Steps.Add(done);
                if (step.Title == "Settings" && load.All(a => a.Name != "LibAddonMenu-2.0"))
                {
                    done.Skipped = "It has no settings page that LibAddonMenu made.";
                    continue;
                }
                say(step.Title + ": " + step.What + " ...");
                string report = Path.Combine(NoGame.Work, step.Title.ToLowerInvariant() + ".lua");
                string plan = Plan.Write(load, step.Script, report);
                List<Finding> found = Run(lua, plan, report, done, stop);
                if (found == null) continue;
                result.TooBig = found.Select(f => f.Text.Trim()).FirstOrDefault(IsTooBig);
                if (result.TooBig != null)
                {
                    result.Steps.Clear();   // the file leaves holes everywhere after it, so nothing found then counts
                    return result;
                }
                if (step.Script != null) found.RemoveAll(f => f.Text.Contains(" writes into the chat window at login"));   // told under Login
                sort.Into(done, found);
            }
            return result;
        }

        static bool IsTooBig(string text)
        {
            return Regex.IsMatch(text, @"does not compile: .*(has more than \d+ (local variables|upvalues)|too complex|too many syntax levels|overflow)");
        }

        // ---- the bench's Lua ----

        static List<Finding> Run(string lua, string plan, string report, StepResult done, CancellationToken stop)
        {
            string output;
            if (!Start(lua, new[] { Path.Combine(NoGame.Bench, "engine", "boot.lua"), plan }, stop, out output))
            {
                done.Stopped = "It was stopped after " + StepMinutes + " minutes. Either the addon loops here for ever, which would freeze the game, or it does more than this test has time for.";
                return null;
            }
            if (!File.Exists(report))
            {
                done.Stopped = "The test itself broke off. This is not the addon's fault.\n" + Tail(output);
                return null;
            }
            Start(lua, new[] { Path.Combine(NoGame.Bench, "play", "report_lines.lua"), report }, stop, out output);
            List<Finding> found = output.Split('\n').Select(l => l.TrimEnd('\r').Split('\t')).Where(c => c.Length >= 7).Select(Read).ToList();
            Finding broken = found.FirstOrDefault(f => f.Kind == "engine" && f.Text.StartsWith("the bench's own script stopped", StringComparison.Ordinal));
            if (broken == null) return found;
            done.Stopped = "The test itself broke off part way, so nothing can be said about what came after. This is not the addon's fault.\n" + broken.Text;
            return null;
        }

        static string Tail(string text) { return text.Length > 1500 ? text.Substring(text.Length - 1500) : text; }

        static Finding Read(string[] cells)
        {
            string[] c = cells.Select(t => Regex.Replace(t, @"\\(.)", m => m.Groups[1].Value == "n" ? "\n" : m.Groups[1].Value == "t" ? "\t" : m.Groups[1].Value)).ToArray();
            int times;
            return new Finding { Kind = c[0], Times = int.TryParse(c[1], out times) ? times : 1, Addon = c[2], File = c[3], Line = c[4], Text = Own(c[5]), Trace = Own(c[6]),
                Via = c.Length > 7 ? c[7].Split(new[] { ',' }, StringSplitOptions.RemoveEmptyEntries) : new string[0] };
        }

        // Without this PC's folders, which hold the Windows user name: the report may be shared.
        static string Own(string text) { return text.Replace(NoGame.Folder.Replace('\\', '/') + "/", ""); }

        // False when it ran out of time.
        static bool Start(string lua, string[] files, CancellationToken stop, out string output)
        {
            var info = new ProcessStartInfo(lua, string.Join(" ", files.Select(f => "\"" + f.Replace('\\', '/') + "\"")))
            {
                UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true,
                StandardOutputEncoding = Encoding.UTF8, StandardErrorEncoding = Encoding.UTF8, WorkingDirectory = NoGame.Work
            };
            foreach (string name in new[] { "LUA_INIT", "LUA_PATH", "LUA_CPATH", "BENCH_REAL", "BENCH_SETTINGS" }) info.EnvironmentVariables.Remove(name);
            info.EnvironmentVariables["BENCH_CACHE"] = NoGame.Folder.Replace('\\', '/');
            using (var p = Process.Start(info))
            using (stop.Register(() => Kill(p)))
            {
                Task<string> errors = p.StandardError.ReadToEndAsync(), words = p.StandardOutput.ReadToEndAsync();
                bool ended = p.WaitForExit(StepMinutes * 60000);
                if (!ended) Kill(p);
                output = words.Result + errors.Result;
                stop.ThrowIfCancellationRequested();
                return ended;
            }
        }

        static void Kill(Process p)
        {
            try { p.Kill(); }
            catch (InvalidOperationException) { }                    // it ended just now
            catch (System.ComponentModel.Win32Exception) { }
        }

        // ---- whose is it ----

        sealed class Sorter
        {
            readonly HashSet<string> told = new HashSet<string>();
            public string Tested;
            public List<string> Loaded;
            public HashSet<string> Named;   // every addon the tested one names in its manifest, and what those name in turn

            // Inside a library, on a call from the tested addon: the line ran because that addon called it, so it
            // counts for that addon. Only down the line of what the addon names in its manifest: a library that calls
            // back into an addon which then fails is the other way round, and stays that addon's.
            bool Called(Finding f)
            {
                return f.Addon != "" && f.Addon != Tested && f.Via.Contains(Tested) && Named.Contains(f.Addon);
            }

            // It belongs to an addon that was only loaded along.
            bool Others(Finding f)
            {
                if (f.Addon != "") return f.Addon != Tested && !Called(f);
                string named = Loaded.Where(n => f.Text.IndexOf(n, StringComparison.OrdinalIgnoreCase) >= 0).OrderByDescending(n => n.Length).FirstOrDefault();
                return named != null && named != Tested;
            }

            // The journeys' own line about what they did.
            static bool Did(Finding f)
            {
                return f.Kind == "look" && (f.Text.StartsWith("Used: ", StringComparison.Ordinal) || f.Text.Contains(" chat commands typed, "));
            }

            // The journeys' own count of errors. The errors themselves are findings too, unless they were the bench's.
            static bool Counted(Finding f)
            {
                return f.Kind == "fail" && (f.Text.Contains(" errors while ") || f.Text.Contains(" errors when typed"));
            }

            public void Into(StepResult done, List<Finding> found)
            {
                bool own = found.Any(f => f.Kind == "error" && !Others(f));
                foreach (Finding f in found)
                {
                    if (Called(f)) f.By = Tested;
                    // The bench is stricter with a window file than the game may be, so that one is not proven.
                    if (f.Text.StartsWith("The window file cannot be read", StringComparison.Ordinal)) f.Kind = "look";
                    if (Did(f)) done.Did.Add(f.Text.Replace(" Left alone: .", "").Trim());
                    else if (Counted(f))
                    {
                        if (!own && !Others(f)) done.NotTested.Add(f.Text.Split(':')[0]);
                    }
                    else if (KindOf(f) != null && told.Add(f.Kind + f.Where + f.Text))   // each step logs in again and finds the same: told once
                    {
                        f.Text = f.Text.Replace(" Run again with --saved to see what an everyday login writes.", "").Trim();
                        (Others(f) ? done.Along : done.Found).Add(f);
                    }
                    if (Quiet.Contains(f.Kind)) done.Quiet += f.Times;
                    if ((f.Kind == "madeup" || f.Kind == "engine" && f.Text.StartsWith("cannot read ", StringComparison.Ordinal)) && !Others(f)) done.NotTested.Add((f.Where == "" ? "" : f.Where + ": ") + f.Text.Trim());
                }
                Func<Finding, int> rank = f => Array.FindIndex(Kinds, k => k.Id == f.Kind);
                done.Found = done.Found.OrderBy(rank).ToList();
                done.Along = done.Along.OrderBy(rank).ToList();
            }
        }
    }
}
