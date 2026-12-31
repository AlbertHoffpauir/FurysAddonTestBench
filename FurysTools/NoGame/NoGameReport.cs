// The no-game test's report as a page for the browser: the same as the window tells, with the call stacks.
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    static class NoGameReport
    {
        public const string FileName = "No-game test.html";
        public const string Meaning = "A clean step means the addon's own code ran without an error on the game's own interface code, with no game running. "
            + "It does not replace a test in the game: the game's engine, the world and the fights are stood in for.";
        const string Style = "body{font:15px/1.5 system-ui,sans-serif;max-width:60em;margin:2em auto;padding:0 1em;color:#222}h1{font-size:1.5em}"
            + "h2{font-size:1.15em;margin-top:2em;border-top:1px solid #ccc;padding-top:.8em}.what,i,summary{color:#666}summary{cursor:pointer}"
            + ".f{border-left:3px solid #999;padding:.2em .8em;margin:.8em 0}.sure{border-color:#b42318}p{margin:.3em 0;white-space:pre-wrap}"
            + "pre{background:#f4f4f4;padding:.6em;overflow:auto;font-size:.85em}"
            + "@media(prefers-color-scheme:dark){body{background:#161616;color:#ddd}pre{background:#222}h2{border-color:#444}.what,i,summary{color:#999}}";

        public static string Save(RunResult r)
        {
            string file = Path.Combine(Places.ExportsFolder, FileName);
            Helper.WriteFile(file, Page(r));
            return file;
        }

        static string H(string text) { return WebUtility.HtmlEncode(text); }

        static string Quiet(string text) { return "<p class=what>" + H(text) + "</p>"; }

        static string Page(RunResult r)
        {
            var o = new StringBuilder("<!DOCTYPE html><html lang=en><meta charset=utf-8><title>No-game test</title><style>" + Style + "</style>");
            o.Append("<h1>" + H(r.Addon) + ": test without the game (experimental)</h1><p><b>" + H(r.Summary) + "</b></p>" + Quiet(Meaning));
            if (r.TooBig != null) o.Append("<pre>" + H(r.TooBig) + "</pre>");
            if (r.With.Count > 0) o.Append(Quiet("Loaded with it: " + string.Join(", ", r.With) + "."));
            if (r.LostFiles.Count > 0) o.Append(Quiet("Its manifest names files that aren't there. The game skips them without a word: " + string.Join(", ", r.LostFiles) + "."));
            foreach (StepResult s in r.Steps) AddStep(o, s);
            return o.Append("</html>\n").ToString();
        }

        static void AddStep(StringBuilder o, StepResult s)
        {
            o.Append("<h2>" + H(s.Step.Title) + "</h2>" + Quiet(s.Step.What));
            if (s.Skipped != null) o.Append(Quiet("Skipped. " + s.Skipped));
            if (s.Stopped != null) o.Append("<p>" + H(s.Stopped) + "</p>");
            if (s.Skipped != null || s.Stopped != null) return;
            if (s.Found.Count == 0) o.Append("<p>Nothing found.</p>");
            foreach (Finding f in s.Found) o.Append(One(f));
            foreach (string did in s.Did) o.Append(Quiet("Did: " + did));
            foreach (string gap in s.NotTested) o.Append(Quiet("Not fully tested. The test does not know enough of the game here, which is not the addon's fault: " + gap));
            if (s.Quiet > 0) o.Append(Quiet("Small things the test itself could not follow: " + s.Quiet + "."));
            if (s.Along.Count == 0) return;
            o.Append("<details><summary>Not counted: " + s.Along.Count + " in addons that were only loaded with it</summary>" + string.Concat(s.Along.Select(One)) + "</details>");
        }

        static string One(Finding f)
        {
            FindingKind kind = NoGameRun.KindOf(f);
            return "<div class='f" + (kind.Sure ? " sure" : "") + "'><b>" + kind.Tag + "</b>" + (f.Times > 1 ? " &times;" + f.Times : "") + " <i>" + H(kind.Meaning)
                + (f.Where == "" ? "" : ", " + H(f.Where)) + "</i><p>" + H(f.Text) + "</p>"
                + (f.Trace.Trim() == "" ? "" : "<details><summary>Where it happened</summary><pre>" + H(f.Trace) + "</pre></details>") + "</div>";
        }
    }
}
