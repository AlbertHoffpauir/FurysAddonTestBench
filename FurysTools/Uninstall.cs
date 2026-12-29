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

        // Only these are deleted from the shared folder. Anything else in it stays, and then the folder does too.
        static readonly string[] OwnFiles = { Choices.FileName, ToolLog.Own, SyncWindow.LogFile, AutoExport.DoneName, Calendar.LogFile, NoGameReport.FileName, Updater.CheckedName };

        // Written at every start of the copy in the shared folder, so the version is right after an update.
        public static void Register()
        {
            string program = Places.SharedProgram;
            using (RegistryKey key = Registry.CurrentUser.CreateSubKey(Key))
            {
                key.SetValue("DisplayName", Program.Title);
                key.SetValue("DisplayVersion", Program.Version);
                key.SetValue("Publisher", "Furyous");
                key.SetValue("DisplayIcon", program);
                key.SetValue("InstallLocation", Places.Shared);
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
            string ask = "Remove Fury's Tools from this PC?\n\nThis turns off Auto Export and the Calendar Helper, forgets the sesh sign-in, and deletes the program, its shortcuts, choices and logs, and what the no-game test keeps.\n\n" +
                "Your Excel files, the character board and your Account Sync backups stay. So do your addons.";
            if (MessageBox.Show(ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) != DialogResult.OK) return 0;
            string copy = Path.Combine(Path.GetTempPath(), "FurysTools-uninstall.exe");
            File.Copy(Application.ExecutablePath, copy, true);
            using (Process.Start(new ProcessStartInfo(copy, Argument + " " + Go) { UseShellExecute = false, WorkingDirectory = Path.GetTempPath() })) { }
            return 0;
        }

        static int Remove()
        {
            bool waiting = AutoExport.Stop();
            if (!DeleteProgram())
            {
                if (waiting) AutoExport.Resume();
                Say("Fury's Tools or one of its tools is still open. Close it, then uninstall again. Nothing was removed.", MessageBoxIcon.Warning);
                return 1;
            }
            if (AutoExport.IsOn) AutoExport.Switch(false);
            Calendar.RunByItself(false);
            Calendar.DeleteData();
            NoGame.DeleteData();
            foreach (string file in OwnFiles) File.Delete(Path.Combine(Places.Shared, file));
            File.Delete(Shortcuts.StartMenu);
            File.Delete(Shortcuts.Desktop);
            if (Directory.Exists(Places.Shared) && !Directory.EnumerateFileSystemEntries(Places.Shared).Any()) Directory.Delete(Places.Shared);
            Registry.CurrentUser.DeleteSubKeyTree(Key, false);
            Say("Fury's Tools is off this PC.", MessageBoxIcon.Information);
            return 0;
        }

        // Windows refuses while it runs. The one that asked needs a moment to close.
        static bool DeleteProgram()
        {
            for (int i = 0; i < 20; i++)
            {
                try
                {
                    File.Delete(Places.SharedProgram);
                    File.Delete(Places.SharedProgram + Updater.OldEnding);
                    File.Delete(Places.SharedProgram + Updater.NewEnding);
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
