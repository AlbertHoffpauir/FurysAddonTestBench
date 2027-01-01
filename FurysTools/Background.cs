// The copy without a window that does the work of the tools that run by themselves (ByItself.cs). It shows an icon by
// the clock, so you can see that it runs and end it. It ends by itself when the last tool is turned off.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Linq;
using System.Threading;
using System.Windows.Forms;

namespace FurysTools
{
    static class Background
    {
        // What "-Background" does. Only one runs at a time; a second one tells the first to look at the list again.
        public static int Run()
        {
            bool first, again;
            using (Named.Hold(ByItself.HostName, out first))
            {
                if (!first)
                {
                    Named.Set(ByItself.RefreshName);
                    return 0;
                }
                if (!ByItself.On.Any(ByItself.Jobs.ContainsKey)) return 0;
#if STORE
                SignIn.ComeBackAfterUpdate();
#else
                Updater.CleanUp();
#endif
                using (var tray = new Tray())
                {
                    Application.Run(tray);
                    again = tray.StartAgain;
                }
            }
            if (again) ByItself.Ensure();   // on the new version, after an update by itself
            return 0;
        }
    }

    sealed class Tray : ApplicationContext
    {
        const int LookEvery = 1000, UpdateEvery = 3600;   // a second; and the seconds between two looks for a new version

        public bool StartAgain;

        readonly NotifyIcon icon;
        readonly System.Windows.Forms.Timer look;
        readonly Signal refresh = new Signal(ByItself.RefreshName), exit = new Signal(ByItself.ExitName);
        readonly Dictionary<string, Thread> jobs = new Dictionary<string, Thread>();
        readonly ToolStripMenuItem signIn;
        readonly Control marshal = new Control();   // brings a result from another thread back to this one
#if !STORE
        int untilUpdate = 60;
        bool updating;
#endif

        public Tray()
        {
            var menu = new ContextMenuStrip();
            menu.Items.Add("Open " + Program.Title, null, (s, e) => Guard(OpenWindow));
            signIn = new ToolStripMenuItem("Start when I sign in to Windows", null, (s, e) => Guard(SwitchSignIn));
            menu.Items.Add(signIn);
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add("Exit", null, (s, e) => End(false));
            menu.Opening += (s, e) => Guard(() => signIn.Checked = SignIn.IsOn);
            icon = new NotifyIcon { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath), ContextMenuStrip = menu, Visible = true };
            icon.DoubleClick += (s, e) => Guard(OpenWindow);
            marshal.CreateControl();
            IntPtr made = marshal.Handle;
            look = new System.Windows.Forms.Timer { Interval = LookEvery };
            look.Tick += (s, e) => Look();
            StartMissing();
            look.Start();
        }

        // The tools that are on and have no work running get theirs started. With none on, this copy ends.
        void StartMissing()
        {
            List<string> on = ByItself.On.Where(ByItself.Jobs.ContainsKey).ToList();
            if (on.Count == 0)
            {
                if (look.Enabled) End(false);   // never before the icon's own start is over
                return;
            }
            foreach (string id in on)
            {
                Thread running;
                if (jobs.TryGetValue(id, out running) && running.IsAlive) continue;
                Func<int> job = ByItself.Jobs[id];
                var work = new Thread(() => Run(id, job)) { IsBackground = true, Name = id };
                jobs[id] = work;
                work.Start();
            }
            icon.Text = Short(Program.Title + ": " + string.Join(", ", on.Select(Name)));
        }

        static void Run(string id, Func<int> job)
        {
            try { job(); }
            catch (Exception e) { ToolLog.Add(Name(id) + " stopped: " + e.Message); }
        }

        static string Name(string id) { return id == AutoExport.WatchId ? "Auto Export" : id == Calendar.ReadId ? "Calendar Helper" : id == Chat.JobId ? Chat.ToolName : id; }

        // Windows allows 63 characters beside the icon.
        static string Short(string text) { return text.Length <= 63 ? text : text.Substring(0, 60) + "..."; }

        void Look()
        {
            if (exit.Wait(TimeSpan.Zero) || jobs.Count == 0)
            {
                End(false);
                return;
            }
            if (refresh.Wait(TimeSpan.Zero)) StartMissing();
#if !STORE
            if (--untilUpdate > 0 || updating) return;
            untilUpdate = UpdateEvery;
            updating = true;
            // Away from the icon, so a slow connection never freezes its menu. Once a day at most (Updater.cs).
            var work = new Thread(() =>
            {
                bool updated = Updater.ByItselfQuietly();
                try { marshal.BeginInvoke(new Action(() => { updating = false; if (updated) End(true); })); }
                catch (InvalidOperationException) { }   // ended meanwhile
            }) { IsBackground = true };
            work.Start();
#endif
        }

        void OpenWindow()
        {
            using (Process.Start(new ProcessStartInfo(Application.ExecutablePath) { UseShellExecute = false })) { }
        }

        void SwitchSignIn() { SignIn.Switch(!SignIn.IsOn); }

        void Guard(Action work)
        {
            try { work(); }
            catch (Exception e) { MessageBox.Show(e.Message, Program.Title, MessageBoxButtons.OK, MessageBoxIcon.Information); }
        }

        // Every tool's work gets its stop signal and a moment to finish what it is writing.
        void End(bool startAgain)
        {
            StartAgain = startAgain;
            look.Stop();
            foreach (string id in jobs.Keys) ByItself.StopJob(id);
            foreach (Thread work in jobs.Values) work.Join(5000);
            icon.Visible = false;
            ExitThread();
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                look.Dispose();
                icon.Dispose();
                marshal.Dispose();
                refresh.Dispose();
                exit.Dispose();
            }
            base.Dispose(disposing);
        }
    }
}
