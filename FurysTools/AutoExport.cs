// Auto Export: saves "ESO Characters.csv" a few seconds after you click Export to Excel in game. While it is on, the
// copy of this program without a window waits for that (ByItself.cs). The script version had a task in Windows' Task
// Scheduler under the name below, and so did this program until 2026.12.31. Turning it on here takes that one away.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Management;
using System.Text.RegularExpressions;
using System.Threading;

namespace FurysTools
{
    static class AutoExport
    {
        public const string WatchId = "auto-export-watch", DoneName = "auto-export-done.txt";
        const string OnlyOne = "FurysCharacterTrackerAutoExport";   // the script version uses this name too, so never both run
        const string StopName = "FurysToolsAutoExportStop";
        const int LookEvery = 3000, LetGameFinish = 2000;

        public const string TaskName = "Fury's Character Toolset Auto Export";

        public static bool IsOn { get { return ByItself.IsOn(WatchId); } }

        // A task under that name is the script version's, or a Fury's Tools from before 2026.12.31 that wasn't opened since.
        public static string Note { get { return Scheduler.Starts(TaskName) == null ? (IsOn && !ByItself.Always ? "\nWorks" + ByItself.OnceOpened + ". For always, see Settings below." : "")
                    : Scheduler.StartsFurysTools(TaskName) ? "\nYour other Fury's Tools has Auto Export on now. Turn on puts this one in its place."
                    : "\nYour older Auto Export is on now. Turn on puts this one in its place."; } }

        public static void Switch(bool on)
        {
            if (on) ByItself.NeedsProgram("Auto Export");
            Remove();
            if (on) ByItself.Add(WatchId);
        }

        // Turns it off here, takes an older task away, and stops what that started.
        static void Remove()
        {
            ByItself.Remove(WatchId);
            Scheduler.Delete(TaskName);
            StopScripts();
            // The first script versions started from this file.
            File.Delete(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Startup), "Fury's Character Tracker Auto Export.vbs"));
        }

        static void StopScripts()
        {
            using (var search = new ManagementObjectSearcher("SELECT * FROM Win32_Process WHERE Name = 'powershell.exe'"))
            using (ManagementObjectCollection found = search.Get())
            {
                foreach (ManagementObject p in found)
                {
                    if (Regex.IsMatch(p["CommandLine"] as string ?? "", @"AutoExport\.ps1.*-Watch", RegexOptions.IgnoreCase)) p.InvokeMethod("Terminate", null);
                }
            }
        }

        // ---- stopping the waiting ----

        // True when it was waiting.
        public static bool Stop()
        {
            if (!Named.Set(StopName)) return false;
            for (int i = 0; i < 50 && Watching(); i++) Thread.Sleep(100);
            return true;
        }

        public static bool Watching() { return Named.Held(OnlyOne); }

        // ---- waiting for exports ----

        public static int Watch()
        {
            for (int i = 0; i < 100 && Watching(); i++) Thread.Sleep(100);   // the one before this may still be ending
            bool first;
            using (Named.Hold(OnlyOne, out first))
            using (var stop = new Signal(StopName))
            {
                if (!first)
                {
                    ToolLog.Add("Auto Export is already running, so this one closed.");
                    return 0;
                }
                ToolLog.Add("Auto Export is waiting for exports.");
                var seen = new Dictionary<string, DateTime>();
                while (!stop.Wait(LookEvery))
                {
                    if (!Changed(seen)) continue;
                    if (stop.Wait(LetGameFinish)) break;
                    try { ExportNew(); }
                    catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { ToolLog.Add("Auto Export: " + e.Message); }
                }
            }
            return 0;
        }

        static bool Changed(Dictionary<string, DateTime> seen)
        {
            bool changed = false;
            foreach (string file in CharacterTools.SavedFiles)
            {
                DateTime now = File.GetLastWriteTimeUtc(file), before;
                if (seen.TryGetValue(file, out before) && before == now) continue;
                seen[file] = now;
                changed = true;
            }
            return changed;
        }

        static string DoneFile { get { return Path.Combine(Places.Own, DoneName); } }

        // The Export button in game saves the time of the click. Only a click newer than the last export counts.
        static void ExportNew()
        {
            long asked = CharacterTools.SavedFiles.SelectMany(f => Times(File.ReadAllText(f))).DefaultIfEmpty(0).Max(), done = 0;
            if (File.Exists(DoneFile)) long.TryParse(File.ReadAllText(DoneFile).Trim(), out done);
            if (asked <= done) return;
            Outcome result = CharacterTools.SaveAlways(Places.Default());
            ToolLog.Add("Auto Export: " + result.Text);
            if (result.Ok) FurysAddonChecker.Helper.WriteFile(DoneFile, asked.ToString());   // a failed one is tried again at the next change
        }

        static IEnumerable<long> Times(string text)
        {
            long time = 0;
            return Regex.Matches(text, @"\[""exportRequestedAt""\]\s*=\s*(\d+)").Cast<Match>()
                .Where(m => long.TryParse(m.Groups[1].Value, out time)).Select(m => time);
        }
    }
}
