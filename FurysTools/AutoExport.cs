// Auto Export: saves "ESO Characters.csv" a few seconds after you click Export to Excel in game. While it is on, a
// second copy of this program waits in the background without a window. It starts from a task you can see in Windows'
// Task Scheduler, under the same name as the script version's, so turning it on here replaces that one.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Management;
using System.Security;
using System.Text.RegularExpressions;
using System.Threading;

namespace FurysTools
{
    static class AutoExport
    {
        public const string WatchId = "auto-export-watch", DoneName = "auto-export-done.txt";
        const string TaskName = "Fury's Character Toolset Auto Export";
        const string OnlyOne = "FurysCharacterTrackerAutoExport";   // the script version uses this name too, so never both run
        const string StopName = "FurysToolsAutoExportStop";
        const int LookEvery = 3000, LetGameFinish = 2000;

        // ---- the task ----

        static dynamic Folder()
        {
            dynamic service = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service", true));
            service.Connect();
            return service.GetFolder("\\");
        }

        // The task's program, or null when there is no task.
        static string TaskProgram()
        {
            try { return (string)Folder().GetTask(TaskName).Definition.Actions[1].Path; }
            catch (Exception) { return null; }
        }

        public static bool IsOn { get { return SyncFolder.Same(TaskProgram(), Places.SharedProgram); } }

        public static string Note
        {
            get
            {
                string program = TaskProgram();
                if (program == null || SyncFolder.Same(program, Places.SharedProgram)) return "";
                return "\nYour older Auto Export is on now. Turn on puts this one in its place.";
            }
        }

        public static void Switch(bool on)
        {
            if (on && !File.Exists(Places.SharedProgram))
            {
                throw new ToolProblem("Auto Export starts the copy of Fury's Tools in its own folder. Click Set it up first.");
            }
            Remove();
            if (!on) return;
            const int CreateOrUpdate = 6, SignedInUser = 3;
            Folder().RegisterTask(TaskName, TaskText(), CreateOrUpdate, null, null, SignedInUser, null);
            Start();
        }

        static void Start() { Folder().GetTask(TaskName).Run(null); }

        // For this Windows user only, at sign-in, without a time limit.
        static string TaskText()
        {
            string user = SecurityElement.Escape(Environment.UserDomainName + "\\" + Environment.UserName);
            return "<Task version=\"1.2\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\">" +
                "<RegistrationInfo><Description>Saves ESO Characters.csv after Export to Excel in game.</Description></RegistrationInfo>" +
                "<Triggers><LogonTrigger><UserId>" + user + "</UserId></LogonTrigger></Triggers>" +
                "<Principals><Principal id=\"Author\"><UserId>" + user + "</UserId><LogonType>InteractiveToken</LogonType>" +
                "<RunLevel>LeastPrivilege</RunLevel></Principal></Principals>" +
                "<Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>" +
                "<DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries><StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>" +
                "<ExecutionTimeLimit>PT0S</ExecutionTimeLimit></Settings>" +
                "<Actions Context=\"Author\"><Exec><Command>" + SecurityElement.Escape(Places.SharedProgram) + "</Command>" +
                "<Arguments>-Tool " + WatchId + "</Arguments>" +
                "<WorkingDirectory>" + SecurityElement.Escape(Places.Shared) + "</WorkingDirectory></Exec></Actions></Task>";
        }

        // Takes the task away, this program's or the script version's, and stops what it started.
        static void Remove()
        {
            Stop();
            if (TaskProgram() != null)
            {
                dynamic folder = Folder();
                folder.GetTask(TaskName).Stop(0);
                folder.DeleteTask(TaskName, 0);
            }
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

        static bool Watching()
        {
            Mutex other;
            if (!Mutex.TryOpenExisting(OnlyOne, out other)) return false;
            other.Dispose();
            return true;
        }

        // After Stop: the task starts it again, with the program that is there now.
        public static void Resume()
        {
            const int Running = 4;
            try
            {
                // Windows takes a moment to notice that the copy ended, and starts no second one before that.
                for (int i = 0; i < 50 && (int)Folder().GetTask(TaskName).State == Running; i++) Thread.Sleep(100);
                Start();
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
                ToolLog.Add("Auto Export is waiting for exports.");
                var seen = new Dictionary<string, DateTime>();
                while (!stop.WaitOne(LookEvery))
                {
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
