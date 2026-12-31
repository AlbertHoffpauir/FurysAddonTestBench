// Fury's Tools: every Windows tool for Fury's Elder Scrolls Online addons in one program.
// It goes online when you click Check for updates, or by itself once you turned on Update by itself (see Updater.cs), when the Calendar Helper reads sesh (see
// Calendar.cs) and when you let the no-game test get the game's interface code (see NoGame/GameCode.cs), and opens a web page in your browser only when you click a button that says so.
//
// Where things are (Places.cs):
//   The program: %LOCALAPPDATA%\Programs\Fury's Tools, where Windows keeps a user's own programs. Set it up puts it
//   there and adds a Start menu entry, a line in Windows' Installed apps, and a desktop shortcut if you say yes.
//   Everything it keeps for you: Documents\Elder Scrolls Online\Fury's Tools, with the folders
//     Settings         your choices, your Test Bench rules (my-rules.json), Account Sync's choices
//     Exports          "ESO Characters <date>.csv", "ESO Inventory <date>.csv", the character board, the no-game test's report
//     Backups          Account Sync's backups of the game's SavedVariables
//     Chat and events  kept for the chat and event file
//   and the logs beside them. Uninstall leaves all of that, and it can be copied to another PC.
//   Its own working files: %LOCALAPPDATA% (what runs by itself, the Calendar Helper's data and sesh sign-in, the
//   no-game test's download). Those go with the program.
// Account Sync changes the game's SavedVariables when you press Apply or restore a backup. The Calendar Helper writes
// Guild Toolset's Data\Calendar.lua. The no-game test runs addons in a Lua of its own, lua.exe, which can't start
// programs or delete files.
// Nothing is in Windows' Task Scheduler. Auto Export and the Calendar Helper's reading are done by one copy of this
// program without a window, which shows an icon by the clock (ByItself.cs, Background.cs). It runs once the program
// was opened, or from sign-in on when you turned on "Start when I sign in to Windows" (SignIn.cs).
// Versions until 2026.12.29 kept the program in Documents and used tasks: Migrate.cs moves all of that at the first start.
// (The Microsoft Store version, STORE in the code, does without Set it up, updates of its own and the personal list.
// See Store/README.md.)
//
//   -Tool <id>          runs one tool without the main window (for a shortcut): account-sync, bench, calendar,
//                       character-board, character-excel, inventory-excel or no-game-test
//   -Background         the copy without a window, for the tools that run by themselves
//   -Uninstall          what Uninstall in Windows' Installed apps starts (see Uninstall.cs)
//   -SelfTest <folder>  for troubleshooting: runs the exports into <folder>, opens nothing, and saves a log and
//                       pictures of the window there
using System;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Windows.Forms;

namespace FurysTools
{
    static class Program
    {
        // The program's own places take their names from these two: its folder under %LOCALAPPDATA%\Programs, its file,
        // its shortcuts. The shared folder in Documents has a fixed name (Places.FolderName).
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
#if !STORE
                if (args.Length > 0 && args[0] == Uninstall.Argument) return Uninstall.Run(args.Length > 1 ? args[1] : "");
#endif
                // Until 2026.12.31 a Windows task or the app's own start entry started one copy for each of these two.
                bool oldStart = tool == Calendar.ReadId || tool == AutoExport.WatchId;
                bool background = oldStart || args.Any(a => string.Equals(a, ByItself.Argument, StringComparison.OrdinalIgnoreCase));
                if (selfTest == "")
                {
#if !STORE
                    if (Migrate.FromOldPlace(background ? ByItself.Argument : Arguments(args))) return 0;
#endif
                    Migrate.Files();
#if !STORE
                    if (tool == "" || oldStart) Migrate.Tasks();   // not for a tool's own window: it asks Windows, which takes a moment
#endif
                }
#if STORE
                if (Path.GetFileNameWithoutExtension(Application.ExecutablePath) == SignIn.StarterName) return SignIn.StartAll();
#endif
                if (oldStart)
                {
                    ByItself.Ensure();
                    return 0;
                }
                if (background) return Background.Run();
                if (tool != "") return RunOne(tool);
                if (selfTest != "") selfTest = Path.GetFullPath(selfTest);
                else
                {
#if !STORE
                    Migrate.OldCopy();
#endif
                    ByItself.Ensure();
                }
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

        static string Arguments(string[] args) { return string.Join(" ", args.Select(a => "\"" + a + "\"")); }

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
