// Fury's Tools: every Windows tool for Fury's Elder Scrolls Online addons in one program.
// It goes online only when you click Check for updates (see Updater.cs), and opens a web page in your browser only
// when you click a button that says so.
//
// Files it writes: its own folder Documents\Elder Scrolls Online\Fury's Tools (choices and log), and what each
// tool makes: "ESO Characters <date>.csv" and "Fury's Character Tracker.html" in Documents\Elder Scrolls Online,
// "ESO Inventory <date>.csv" on the Desktop, and the Addon Test Bench's own files. Set it up adds a Start menu entry, and
// a desktop shortcut if you say yes.
//
//   -Tool <id>          runs one tool without the main window (for a shortcut): bench, character-board,
//                       character-excel or inventory-excel
//   -SelfTest <folder>  for troubleshooting: runs the exports into <folder>, opens nothing, and saves a log and
//                       pictures of the window there
using System;
using System.IO;
using System.Windows.Forms;

namespace FurysTools
{
    static class Program
    {
        public const string Title = "Fury's Tools";
        public static readonly string Version = typeof(Program).Assembly.GetName().Version.ToString(3);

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
                if (tool == Suite.Bench) return RunBench();
                if (tool != "") return RunOne(tool);
                if (selfTest != "") selfTest = Path.GetFullPath(selfTest);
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

        // The Test Bench has a window of its own and runs beside this one, so a long check never holds the list up.
        static int RunBench()
        {
            using (var window = new FurysAddonChecker.MainWindow("", "")) Application.Run(window);
            return 0;
        }

        static int RunOne(string id)
        {
            ToolAction action = Suite.FindAction(id);
            if (action == null) throw new ArgumentException("There is no tool called \"" + id + "\".");
            Outcome done = action.Run(Places.Default());
            ToolLog.Add(done.Text);
            if (done.Ok) Places.Open(done.File);
            else MessageBox.Show(done.Text, Title, MessageBoxButtons.OK, MessageBoxIcon.Information);
            return done.Ok ? 0 : 1;
        }
    }
}
