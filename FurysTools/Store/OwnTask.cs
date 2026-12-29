// The Microsoft Store version of a tool that runs by itself. Windows removes everything a Store app added, but not tasks in
// the Task Scheduler, so this version has none. Instead Windows starts FurysToolsStart.exe at sign-in, the "Fury's Tools"
// line under Settings > Apps > Startup, and that starts a copy of the program without a window for each tool that is on.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using FurysAddonChecker;
using Windows.ApplicationModel;
using Windows.Foundation;

namespace FurysTools
{
    sealed class OwnTask
    {
        public const string StarterName = "FurysToolsStart";   // the same program under a second name
        const string StartupId = "FurysToolsStartup";          // as in AppxManifest.xml
        const string ListName = "runs-by-itself.txt";

        public string Name, About, ToolId;
        public string Every = "", Limit = "";                  // only the Task Scheduler needs these

        // In the app's own folder, so it goes when Windows removes the app: a new install starts with nothing on.
        static string ListFile { get { return Path.Combine(Calendar.DataRoot, ListName); } }
        static string StopName(string id) { return "FurysToolsStop-" + id; }

        static List<string> On { get { return File.Exists(ListFile) ? File.ReadAllLines(ListFile).Where(id => id != "").ToList() : new List<string>(); } }

        static void Write(IEnumerable<string> ids) { Helper.WriteFile(ListFile, string.Concat(ids.Select(id => id + "\r\n"))); }

        public bool IsOurs
        {
            get
            {
                if (!On.Contains(ToolId)) return false;
                if (Scheduler.Starts(Name) == null) return true;
                Forget();   // Save took every older task away, so the version from the website was turned on after this one
                return false;
            }
        }

        // A task of the script version or of the version from the website, under the same name.
        public bool IsOlder { get { return !IsOurs && Scheduler.Starts(Name) != null; } }

        public static void NeedsSharedProgram(string tool) { }   // Windows has put the program in its place

        public void Save()
        {
            StartAtSignIn(true);
            Scheduler.Delete(Name);
            Write(On.Union(new[] { ToolId }));
        }

        public void Start() { Start(ToolId); }

        static void Start(string id)
        {
            string program = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "FurysTools.exe");
            using (Process.Start(new ProcessStartInfo(program, "-Tool " + id) { UseShellExecute = false })) { }
        }

        public void WaitUntilEnded() { }

        public void Delete()
        {
            Scheduler.Delete(Name);
            Forget();
        }

        void Forget()
        {
            Write(On.Where(id => id != ToolId));
            EventWaitHandle stop;
            if (EventWaitHandle.TryOpenExisting(StopName(ToolId), out stop)) using (stop) stop.Set();
            if (On.Count == 0) StartAtSignIn(false);
        }

        // What FurysToolsStart.exe does at sign-in.
        public static int StartAll()
        {
            foreach (string id in On) Start(id);
            return 0;
        }

        // Windows closes every copy when it updates the app, and sign-in is the only other moment they start. So the
        // program's window starts the ones that are on and not running.
        public static void StartMissing()
        {
            foreach (string id in On.Where(id => !Running(id))) Start(id);
        }

        static string OnlyOne(string id) { return "FurysTools-" + id; }

        static bool Running(string id)
        {
            if (id == AutoExport.WatchId) return AutoExport.Watching();
            Mutex other;
            if (!Mutex.TryOpenExisting(OnlyOne(id), out other)) return false;
            other.Dispose();
            return true;
        }

        // A copy without a window asks Windows to start it again after an update of the app. Not after a restart of
        // the PC: sign-in does that.
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        static extern int RegisterApplicationRestart(string arguments, int flags);

        public static void ComeBackAfterUpdate(string id)
        {
            const int NotAfterCrash = 1, NotAfterHang = 2, NotAfterReboot = 8;
            RegisterApplicationRestart("-Tool " + id, NotAfterCrash | NotAfterHang | NotAfterReboot);
        }

        // Repeats a job until the tool is turned off. Only one copy at a time does it.
        public static int Repeat(string id, int minutes, Func<int> job)
        {
            bool first;
            using (new Mutex(false, OnlyOne(id), out first))
            using (var stop = new EventWaitHandle(false, EventResetMode.AutoReset, StopName(id)))
            {
                if (!first) return 0;
                ComeBackAfterUpdate(id);
                do job();
                while (!stop.WaitOne(TimeSpan.FromMinutes(minutes)));
            }
            return 0;
        }

        // Windows lets the player say no under Settings > Apps > Startup, and that always wins.
        static void StartAtSignIn(bool on)
        {
            StartupTask task = Wait(StartupTask.GetAsync(StartupId));
            if (!on)
            {
                task.Disable();
                return;
            }
            StartupTaskState state = task.State == StartupTaskState.Disabled ? Wait(task.RequestEnableAsync()) : task.State;
            if (state == StartupTaskState.Enabled || state == StartupTaskState.EnabledByPolicy) return;
            throw new ToolProblem("Windows is set to not start Fury's Tools at sign-in. Turn it on in Windows' Settings > Apps > Startup, then try again.");
        }

        static T Wait<T>(IAsyncOperation<T> work)
        {
            for (int i = 0; i < 1000 && work.Status == AsyncStatus.Started; i++) Thread.Sleep(10);
            if (work.Status == AsyncStatus.Started) throw new TimeoutException("Windows didn't answer. Try again.");
            return work.GetResults();   // throws the reason when it failed
        }
    }
}
