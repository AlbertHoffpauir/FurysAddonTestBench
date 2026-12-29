// Auto Export: saves "ESO Characters.csv" a few seconds after you click Export to Excel in game. While it is on, a
// second copy of this program waits in the background without a window. It starts from a task you can see in Windows'
// Task Scheduler, under the same name as the script version's, so turning it on here replaces that one.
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

        // ---- the task ----

        static readonly OwnTask Task = new OwnTask
        {
            Name = "Fury's Character Toolset Auto Export", About = "Saves ESO Characters.csv after Export to Excel in game.", ToolId = WatchId
        };

        public static bool IsOn { get { return Task.IsOurs; } }

        public static string Note { get { return !Task.IsOlder ? ""
                    : Scheduler.StartsFurysTools(Task.Name) ? "\nYour other Fury's Tools has Auto Export on now. Turn on puts this one in its place."
                    : "\nYour older Auto Export is on now. Turn on puts this one in its place."; } }

        public static void Switch(bool on)
        {
            if (on) OwnTask.NeedsSharedProgram("Auto Export");
            Remove();
            if (!on) return;
            Task.Save();
            Task.Start();
        }

        // Takes the task away, this program's or the script version's, and stops what it started.
        static void Remove()
        {
            Stop();
            Task.Delete();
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

        // ---- stopping and starting the copy that waits ----

        // Windows can't replace a program that runs, so the waiting copy ends first. True when there was one.
        public static bool Stop()
        {
            EventWaitHandle stop;
            if (!EventWaitHandle.TryOpenExisting(StopName, out stop)) return false;
            using (stop) stop.Set();
            for (int i = 0; i < 50 && Watching(); i++) Thread.Sleep(100);
            return true;
        }

        public static bool Watching()
        {
            Mutex other;
            if (!Mutex.TryOpenExisting(OnlyOne, out other)) return false;
            other.Dispose();
            return true;
        }

        // After Stop: the task starts it again, with the program that is there now.
        public static void Resume()
        {
            try
            {
                Task.WaitUntilEnded();   // Windows starts no second one before that
                Task.Start();
            }
            catch (Exception e) { ToolLog.Add("Auto Export starts again when you next sign in to Windows: " + e.Message); }
        }

        // ---- waiting for exports ----

        public static int Watch()
        {
            for (int i = 0; i < 100 && Watching(); i++) Thread.Sleep(100);   // the one before this may still be ending
            bool first;
            using (new Mutex(false, OnlyOne, out first))
            using (var stop = new EventWaitHandle(false, EventResetMode.AutoReset, StopName))
            {
                if (!first)
                {
                    ToolLog.Add("Auto Export is already running, so this one closed.");
                    return 0;
                }
#if STORE
                OwnTask.ComeBackAfterUpdate(WatchId);
#endif
                ToolLog.Add("Auto Export is waiting for exports.");
                var seen = new Dictionary<string, DateTime>();
#if !STORE
                DateTime lookForUpdate = DateTime.UtcNow;
#endif
                while (!stop.WaitOne(LookEvery))
                {
#if !STORE
                    // This copy waits on as it is; the new version starts at the next sign-in.
                    if (DateTime.UtcNow >= lookForUpdate)
                    {
                        lookForUpdate = DateTime.UtcNow.AddHours(1);
                        Updater.ByItselfQuietly(false);
                    }
#endif
                    if (!Changed(seen)) continue;
                    if (stop.WaitOne(LetGameFinish)) break;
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

        static string DoneFile { get { return Path.Combine(Places.Shared, DoneName); } }

        // The Export button in game saves the time of the click. Only a click newer than the last export counts.
        static void ExportNew()
        {
            long asked = CharacterTools.SavedFiles.SelectMany(f => Times(File.ReadAllText(f))).DefaultIfEmpty(0).Max(), done = 0;
            if (File.Exists(DoneFile)) long.TryParse(File.ReadAllText(DoneFile).Trim(), out done);
            if (asked <= done) return;
            Outcome result = CharacterTools.SaveAlways(Places.Default());
            ToolLog.Add("Auto Export: " + result.Text);
            if (result.Ok) File.WriteAllText(DoneFile, asked.ToString());   // a failed one is tried again at the next change
        }

        static IEnumerable<long> Times(string text)
        {
            long time = 0;
            return Regex.Matches(text, @"\[""exportRequestedAt""\]\s*=\s*(\d+)").Cast<Match>()
                .Where(m => long.TryParse(m.Groups[1].Value, out time)).Select(m => time);
        }
    }
}
