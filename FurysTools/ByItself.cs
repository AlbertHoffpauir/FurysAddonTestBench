// Tools that run by themselves: Auto Export, the Calendar Helper's reading, and Chat and events. No task in Windows' Task Scheduler does
// that. One copy of this program without a window, with an icon by the clock (Background.cs), does their work for as
// long as it runs. It starts when the program's window opens and a tool is on, and at sign-in when "Start when I sign
// in to Windows" is on (SignIn.cs). Exit on the icon ends it.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    static class ByItself
    {
        public const string Argument = "-Background";
        public const string ListName = "runs-by-itself.txt";
        public const string HostName = "FurysToolsBackground", RefreshName = "FurysToolsBackgroundRefresh", ExitName = "FurysToolsBackgroundExit";

        // With the program's own files, so it goes when the program is removed: a new install starts with nothing on.
        public static string ListFile { get { return Path.Combine(Places.Own, ListName); } }

        // Each tool's work. It returns when the tool is turned off or the background copy ends.
        public static readonly Dictionary<string, Func<int>> Jobs = new Dictionary<string, Func<int>>
        {
            { AutoExport.WatchId, AutoExport.Watch },
            { Calendar.ReadId, () => Repeat(Calendar.ReadId, TimeSpan.FromMinutes(Calendar.EveryMinutes), Calendar.ReadByItself) },
            { Chat.JobId, () => Repeat(Chat.JobId, Chat.LookEvery, Chat.Look) }
        };

        public static List<string> On
        {
            get
            {
                try { return File.Exists(ListFile) ? File.ReadAllLines(ListFile).Where(id => id != "").ToList() : new List<string>(); }
                catch (IOException) { return new List<string>(); }
            }
        }

        public static bool IsOn(string id) { return On.Contains(id); }

        static void Write(IEnumerable<string> ids) { Helper.WriteFile(ListFile, string.Concat(ids.Select(id => id + "\r\n"))); }

        // Only the list: for the first start after an update from a version with tasks.
        public static void Keep(string id) { Write(On.Union(new[] { id })); }

        public static void Add(string id)
        {
            Keep(id);
            Ensure();
        }

        public static void Remove(string id)
        {
            Write(On.Where(o => o != id));
            StopJob(id);
            Named.Set(RefreshName);   // with nothing left to do, the background copy ends
        }

        public static void StopJob(string id)
        {
            if (id == AutoExport.WatchId) AutoExport.Stop();
            else Named.Set(StopName(id));
        }

        // The program the background copy runs from.
        static string HostProgram
        {
            get
            {
#if STORE
                return Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), Program.FileName);   // also when the starter asks
#else
                return Places.InstalledProgram;
#endif
            }
        }

        public static void NeedsProgram(string what)
        {
            if (File.Exists(HostProgram)) return;
            throw new ToolProblem(what + " needs " + Program.Title + " set up on this PC. Click Set it up first.");
        }

        public static bool Running { get { return Named.Held(HostName); } }

        // Starts the background copy when a tool is on and none runs. A running one looks at the list again.
        public static void Ensure()
        {
            if (On.Count == 0) return;
            if (Running) Named.Set(RefreshName);
            else if (File.Exists(HostProgram)) using (Process.Start(new ProcessStartInfo(HostProgram, Argument) { UseShellExecute = false })) { }
        }

        // After an update: the background copy starts again, as the new version.
        public static void Restart() { if (Stop()) Ensure(); }

        // False while the program doesn't start at sign-in: then a tool's row says that it works once the program was opened.
        public static bool Always
        {
            get
            {
                try { return SignIn.IsOn; }
                catch (Exception) { return true; }   // Windows didn't answer: the row says nothing extra
            }
        }

        public const string OnceOpened = " once Fury's Tools was opened";

        // Ends the background copy, as Exit on its icon does. Windows can't replace a program that runs. True when there was one.
        public static bool Stop()
        {
            if (!Running) return false;
            Named.Set(ExitName);
            for (int i = 0; i < 100 && Running; i++) Thread.Sleep(100);
            return true;
        }

        static string StopName(string id) { return "FurysToolsStop-" + id; }
        static string OnlyOne(string id) { return "FurysTools-" + id; }

        // Repeats a job until the tool is turned off. Only one copy at a time does it.
        public static int Repeat(string id, TimeSpan every, Func<int> job)
        {
            bool first;
            using (Named.Hold(OnlyOne(id), out first))
            using (var stop = new Signal(StopName(id)))
            {
                if (!first) return 0;
                do job();
                while (!stop.Wait(every));
            }
            return 0;
        }
    }
}
