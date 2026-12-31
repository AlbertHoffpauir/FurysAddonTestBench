// The Microsoft Store version of "Start when I sign in to Windows". Windows starts FurysToolsStart.exe at sign-in, the
// "Fury's Tools" line under Settings > Apps > Startup, and that starts the copy without a window (Background.cs).
// Windows removes it with the app.
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Windows.ApplicationModel;
using Windows.Foundation;

namespace FurysTools
{
    static class SignIn
    {
        public const string StarterName = "FurysToolsStart";   // the same program under a second name
        const string StartupId = "FurysToolsStartup";          // as in AppxManifest.xml

        // What FurysToolsStart.exe does at sign-in.
        public static int StartAll()
        {
            ByItself.Ensure();
            return 0;
        }

        public static bool IsOn
        {
            get
            {
                StartupTaskState state = Wait(StartupTask.GetAsync(StartupId)).State;
                return state == StartupTaskState.Enabled || state == StartupTaskState.EnabledByPolicy;
            }
        }

        // Windows lets the player say no under Settings > Apps > Startup, and that always wins.
        public static void Switch(bool on)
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

        // The copy without a window asks Windows to start it again after an update of the app. Not after a restart of
        // the PC: sign-in does that.
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        static extern int RegisterApplicationRestart(string arguments, int flags);

        public static void ComeBackAfterUpdate()
        {
            const int NotAfterCrash = 1, NotAfterHang = 2, NotAfterReboot = 8;
            RegisterApplicationRestart(ByItself.Argument, NotAfterCrash | NotAfterHang | NotAfterReboot);
        }

        static T Wait<T>(IAsyncOperation<T> work)
        {
            for (int i = 0; i < 1000 && work.Status == AsyncStatus.Started; i++) Thread.Sleep(10);
            if (work.Status == AsyncStatus.Started) throw new TimeoutException("Windows didn't answer. Try again.");
            return work.GetResults();   // throws the reason when it failed
        }
    }
}
