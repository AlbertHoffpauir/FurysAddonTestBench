// Fury's Tools: every Windows tool for Fury's Elder Scrolls Online addons in one program.
// It goes online when you click Check for updates, or by itself once you turned on Update by itself (see Updater.cs), when the Calendar Helper reads sesh (see
// Calendar.cs) and when you let the no-game test get the game's interface code (see NoGame/GameCode.cs), and opens a web page in your browser only when you click a button that says so.
//
// Files it writes: its own folder Documents\Elder Scrolls Online\Fury's Tools (choices and logs), and what each
// tool makes: "ESO Characters <date>.csv" and "Fury's Character Tracker.html" in Documents\Elder Scrolls Online,
// "ESO Inventory <date>.csv" on the Desktop, and the Addon Test Bench's own files
// (your rules file, my-rules.json, sits in the shared folder). Account Sync changes the game's
// SavedVariables when you press Apply or restore a backup, and keeps its backups and choices next to that folder.
// Auto Export, while on, saves "ESO Characters.csv" there and has a task in Windows' Task Scheduler.
// The Calendar Helper writes Guild Toolset's Data\Calendar.lua, keeps its own data in %LOCALAPPDATA%\Fury's Guild
// Toolset Calendar, and has a task there too while it runs by itself.
// (The Microsoft Store version, STORE in the code, does without tasks, Set it up, updates of its own and the personal
// list. See Store/README.md.)
// The no-game test keeps its files in %LOCALAPPDATA%\Fury's Tools no-game test and its last report, "No-game test.html",
// in the shared folder. It runs addons in a Lua of its own, lua.exe, which can't start programs or delete files.
// Set it up adds a Start menu entry, a line in Windows' Installed apps, and a desktop shortcut if you say yes.
//
//   -Tool <id>          runs one tool without the main window (for a shortcut): account-sync, bench, calendar,
//                       character-board, character-excel, inventory-excel or no-game-test
//                       (auto-export-watch and calendar-read are what the Windows tasks start)
//   -Uninstall          what Uninstall in Windows' Installed apps starts (see Uninstall.cs)
//   -SelfTest <folder>  for troubleshooting: runs the exports into <folder>, opens nothing, and saves a log and
//                       pictures of the window there
using System;
using System.Globalization;
using System.IO;
using System.Windows.Forms;

namespace FurysTools
{
    static class Program
    {
        // The shared folder and the program in it take their names from these two.
        public const string Title = "Fury's Tools", FileName = "FurysTools.exe";
        public static readonly string Version = Dated(typeof(Program).Assembly.GetName().Version);

        // Versions look like the addons': 2026.12.29.01. Windows drops the zeros in front, so they are put back here.
        public static string Dated(Version v)
        {
            return string.Format(CultureInfo.InvariantCulture, "{0}.{1:00}.{2:00}.{3:00}", v.Major, v.Minor, v.Build, v.Revision);
        }

        [STAThread]
        static int Main(string[] args)
        {
            string tool = "", selfTest = "";
            for (int i = 0; i + 1 < args.Length; i += 2)
            {
                if (string.Equals(args[i], "-Tool", StringComparison.OrdinalIgnoreCase)) tool = args[i + 1];
                else if (string.Equals(args[i], "-SelfTest", StringComparison.OrdinalIgnoreCase)) selfTest = args[i + 1];
            }
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            try
            {
#if STORE
                if (Path.GetFileNameWithoutExtension(Application.ExecutablePath) == OwnTask.StarterName) return OwnTask.StartAll();
                if (tool == Calendar.ReadId) return OwnTask.Repeat(tool, Calendar.EveryMinutes, Calendar.ReadByItself);
#else
                if (args.Length > 0 && args[0] == Uninstall.Argument) return Uninstall.Run(args.Length > 1 ? args[1] : "");
                if (tool == Calendar.ReadId) return Calendar.ReadByItself();
#endif
                if (tool == AutoExport.WatchId) return AutoExport.Watch();
                if (tool != "") return RunOne(tool);
                if (selfTest != "") selfTest = Path.GetFullPath(selfTest);
#if STORE
                else OwnTask.StartMissing();
#endif
                using (var window = new ToolsWindow(selfTest))
                {
                    Application.Run(window);
                    return window.Problems > 0 ? 1 : 0;
                }
            }
            catch (Exception e)
            {
                if (selfTest == "") MessageBox.Show("Something went wrong.\n\n" + e.Message, Title);
                else File.WriteAllText(Path.Combine(selfTest, "selftest-crash.txt"), e.ToString());
                return 1;
            }
        }

        static int RunOne(string id)
        {
            ToolAction action = Suite.FindAction(id);
            if (action == null) throw new ArgumentException("There is no tool called \"" + id + "\".");
            if (action.Window != null)
            {
                // A tool with its own window runs beside the list, so a long job never holds the list up.
                using (Form window = action.Window()) Application.Run(window);
                return 0;
            }
            Outcome done = action.Run(Places.Default());
            ToolLog.Add(done.Text);
            if (done.Ok) Places.Open(done.File);
            else MessageBox.Show(done.Text, Title, MessageBoxButtons.OK, MessageBoxIcon.Information);
            return done.Ok ? 0 : 1;
        }
    }
}
