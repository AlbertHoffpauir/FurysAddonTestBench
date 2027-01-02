// The line in Windows' Installed apps, and what Uninstall there does. It is kept for this Windows user only, so no
// administrator is needed.
using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace FurysTools
{
    static class Uninstall
    {
        public const string Argument = "-Uninstall";
        const string Go = "go", Key = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\FurysTools";

        // The program's own working files. The shared folder in Documents stays as it is: settings, exports, backups, logs.
        static readonly string[] OwnFiles = { ByItself.ListName, AutoExport.DoneName, Updater.CheckedName, Migrate.DoneName, Migrate.ToldName };

        // Written at every start of the copy that is set up, so the version is right after an update.
        public static void Register()
        {
            string program = Places.InstalledProgram;
            using (RegistryKey key = Registry.CurrentUser.CreateSubKey(Key))
            {
                key.SetValue("DisplayName", Program.Title);
                key.SetValue("DisplayVersion", Program.Version);
                key.SetValue("Publisher", "Furyous");
                key.SetValue("DisplayIcon", program);
                key.SetValue("InstallLocation", Places.ProgramFolder);
                key.SetValue("UninstallString", "\"" + program + "\" " + Argument);
                key.SetValue("EstimatedSize", (int)(new FileInfo(program).Length / 1024));
                key.SetValue("NoModify", 1);
                key.SetValue("NoRepair", 1);
            }
        }

        // A program can't delete itself while it runs. After the yes, a copy in the Temp folder does the work.
        public static int Run(string step)
        {
            if (step == Go) return Remove();
            string ask = "Remove Fury's Tools from this PC?\n\nThis removes the program, its shortcuts and its start at sign-in. Auto Export, the Calendar Helper and Chat and events stop, and the sesh sign-in and what the no-game test downloaded are deleted.\n\n" +
                "Everything in Documents\\Elder Scrolls Online\\" + Places.FolderName + " stays: your settings, exports, backups and logs. So do your addons.";
            if (MessageBox.Show(ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) != DialogResult.OK) return 0;
            string copy = Path.Combine(Path.GetTempPath(), "FurysTools-uninstall.exe");
            File.Copy(Application.ExecutablePath, copy, true);
            using (Process.Start(new ProcessStartInfo(copy, Argument + " " + Go) { UseShellExecute = false, WorkingDirectory = Path.GetTempPath() })) { }
            return 0;
        }

        static int Remove()
        {
            bool waiting = ByItself.Stop();
            if (!DeleteProgram())
            {
                if (waiting) ByItself.Ensure();
                Say("Fury's Tools or one of its tools is still open. Close it, then uninstall again. Nothing was removed.", MessageBoxIcon.Warning);
                return 1;
            }
            SignIn.Switch(false);
            // A task of a version from before 2026.12.31 that was never opened since. A script version's task stays.
            foreach (string task in new[] { AutoExport.TaskName, Calendar.TaskName }.Where(Scheduler.StartsFurysTools)) Scheduler.Delete(task);
            Calendar.DeleteData();
            NoGame.DeleteData();
            if (Directory.Exists(Places.Own)) foreach (string file in OwnFiles) File.Delete(Path.Combine(Places.Own, file));
            File.Delete(Shortcuts.StartMenu);
            File.Delete(Shortcuts.Desktop);
            foreach (string folder in new[] { Places.Own, Places.ProgramFolder }) DeleteIfEmpty(folder);
            Registry.CurrentUser.DeleteSubKeyTree(Key, false);
            Say("Fury's Tools is off this PC. Your files are still in Documents\\Elder Scrolls Online\\" + Places.FolderName + ".", MessageBoxIcon.Information);
            return 0;
        }

        static void DeleteIfEmpty(string folder)
        {
            try { if (Directory.Exists(folder) && !Directory.EnumerateFileSystemEntries(folder).Any()) Directory.Delete(folder); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        // Windows refuses while it runs. The one that asked needs a moment to close. The copy in Documents is one that
        // a version from before 2026.12.31 left.
        static bool DeleteProgram()
        {
            for (int i = 0; i < 20; i++)
            {
                try
                {
                    foreach (string program in new[] { Places.InstalledProgram, Places.OldProgram })
                    {
                        File.Delete(program);
                        File.Delete(program + Updater.OldEnding);
                        File.Delete(program + Updater.NewEnding);
                    }
                    return true;
                }
                catch (IOException) { }
                catch (UnauthorizedAccessException) { }
                Thread.Sleep(250);
            }
            return false;
        }

        static void Say(string text, MessageBoxIcon icon) { MessageBox.Show(text, Program.Title, MessageBoxButtons.OK, icon); }
    }
}
