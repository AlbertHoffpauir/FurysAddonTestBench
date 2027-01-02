// The move of 2026.12.31. Until then the program sat in Documents beside its files, the tools' files were spread over
// the game's folder and the Desktop, and Auto Export and the Calendar Helper had tasks in Windows' Task Scheduler.
// The first start of this version puts all of that in its new place (Places.cs, ByItself.cs). Nothing is overwritten:
// a file that is already in the new place stays, and so does the older one where it was.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    static class Migrate
    {
        public const string DoneName = "files-moved.txt";

        // What this start moved, for the window to show. The log has the same lines.
        public static readonly List<string> Told = new List<string>();

        // Two copies can start in the same moment: the window, and the one that waits by the clock. Only one at a time
        // moves things, and the window tells what either of them did: the lines wait in a small file, and the window
        // that opens within a minute shows them once.
        public const string ToldName = "moved-told.txt";
        const string LockName = "FurysToolsMove";
        const int LockWait = 10000;

        static string ToldFile { get { return Path.Combine(Places.Own, ToldName); } }

        static bool ToldIsOld { get { return (DateTime.UtcNow - File.GetLastWriteTimeUtc(ToldFile)).TotalMinutes > 1; } }

        static void Tell(string text)
        {
            Told.Add(text);
            ToolLog.Add(text);
            try
            {
                Directory.CreateDirectory(Places.Own);
                if (File.Exists(ToldFile) && ToldIsOld) File.Delete(ToldFile);
                File.AppendAllText(ToldFile, text + "\r\n", Helper.Utf8);
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        // What this start moved and, when another copy started in the same moment, what that one moved.
        public static List<string> ToldByAll()
        {
            var all = new List<string>();
            try
            {
                if (File.Exists(ToldFile) && !ToldIsOld) all.AddRange(File.ReadAllLines(ToldFile).Where(line => line != ""));
                File.Delete(ToldFile);   // told once: the next window doesn't repeat it
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            all.AddRange(Told.Where(line => !all.Contains(line)));
            return all;
        }

        // Only files these tools made: the name, then the date and time the way SavedRows.Stamp writes them.
        static readonly Regex Dated = new Regex(@"^ESO (Characters|Inventory) \d{4}-\d{2}-\d{2} \d{4}\.csv$", RegexOptions.IgnoreCase);

        // ---- the files ----

        // Makes the shared folder's four folders and, once, brings the older files into them. A file that is open
        // somewhere can't be moved: then the next start tries again.
        public static void Files()
        {
            try
            {
                using (Named.Lock(LockName, LockWait)) MoveFiles();
            }
            catch (IOException) { }                    // the tools work without the move; the next start tries again
            catch (UnauthorizedAccessException) { }
        }

        static void MoveFiles()
        {
            Places.MakeFolders();
            string done = Path.Combine(Places.Own, DoneName);
            if (File.Exists(done)) return;
            int moved = 0, left = 0;
            Action<string, string> move = (from, to) => Move(from, to, ref moved, ref left);
            string old = Places.OldFolder, eso = Places.Eso;
            string desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);

            // The list comes first: the next lines of this start read it.
            move(Path.Combine(Calendar.DataRoot, ByItself.ListName), ByItself.ListFile);
            move(Path.Combine(old, AutoExport.DoneName), Path.Combine(Places.Own, AutoExport.DoneName));
            move(Path.Combine(old, UpdateChecked), Path.Combine(Places.Own, UpdateChecked));
            move(Path.Combine(old, Choices.FileName), Path.Combine(Places.Settings, Choices.FileName));
            move(Path.Combine(old, RulesName), Path.Combine(Places.Settings, RulesName));
            move(Path.Combine(old, NoGameReport.FileName), Path.Combine(Places.ExportsFolder, NoGameReport.FileName));
            if (!Places.Same(old, Places.Shared))
            {
                foreach (string log in new[] { ToolLog.Own, SyncWindow.LogFile, Calendar.LogFile }) move(Path.Combine(old, log), Path.Combine(Places.Shared, log));
            }
            foreach (string tag in new[] { "", " EU" })
            {
                move(Path.Combine(eso, "Fury's Account Sync choices" + tag + ".json"), Path.Combine(Places.Settings, "Account Sync choices" + tag + ".json"));
                MoveFolder(Path.Combine(eso, "Fury's Account Sync Backups" + tag), Path.Combine(Places.Backups, "Account Sync" + tag), ref moved, ref left);
            }
            move(Path.Combine(eso, CharacterTools.Always), Path.Combine(Places.ExportsFolder, CharacterTools.Always));
            move(Path.Combine(eso, CharacterTools.BoardName), Path.Combine(Places.ExportsFolder, CharacterTools.BoardName));
            foreach (string folder in new[] { eso, desktop }.Where(Directory.Exists))
            {
                foreach (string file in Directory.GetFiles(folder, "ESO *.csv").Where(f => Dated.IsMatch(Path.GetFileName(f))))
                {
                    move(file, Path.Combine(Places.ExportsFolder, Path.GetFileName(file)));
                }
            }

            if (moved > 0) Tell("Moved " + moved + (moved == 1 ? " older file" : " older files") + " into the folders of Documents\\Elder Scrolls Online\\" + Places.FolderName + "."
                + (left > 0 ? " " + left + " could not be moved yet, the next start tries again." : ""));
            if (left == 0) Helper.WriteFile(done, DateTime.UtcNow.ToString("yyyy-MM-dd HH:mm") + " UTC\r\n");
        }

        const string UpdateChecked = "update-checked.txt", RulesName = "my-rules.json";

        static void Move(string from, string to, ref int moved, ref int left)
        {
            if (!File.Exists(from) || Places.Same(from, to)) return;
            if (File.Exists(to)) return;   // the newer place wins, and the older file stays where it was
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(to));
                File.Move(from, to);
                moved++;
            }
            catch (IOException) { if (File.Exists(from)) left++; }   // gone: another copy of the program moved it just now
            catch (UnauthorizedAccessException) { left++; }
        }

        static void MoveFolder(string from, string to, ref int moved, ref int left)
        {
            if (!Directory.Exists(from)) return;
            foreach (string file in Directory.GetFiles(from)) Move(file, Path.Combine(to, Path.GetFileName(file)), ref moved, ref left);
            try { if (!Directory.EnumerateFileSystemEntries(from).Any()) Directory.Delete(from); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

#if !STORE
        // ---- the program ----

        // A copy that still starts from the old place in Documents (an update of an older version put it there, and its
        // shortcuts and tasks point there) puts itself in the new place and lets that copy go on. True when it did.
        public static bool FromOldPlace(string arguments)
        {
            string me = Application.ExecutablePath, target = Places.InstalledProgram;
            if (!Places.Same(me, Places.OldProgram)) return false;
            try
            {
                Directory.CreateDirectory(Places.ProgramFolder);
                if (!SameOrNewer(target))
                {
                    ByItself.Stop();   // Windows can't replace a program that runs
                    try { File.Copy(me, target, true); }
                    catch (Exception e) when ((e is IOException || e is UnauthorizedAccessException) && PutThereByAnother(target)) { }
                }
                using (Process.Start(new ProcessStartInfo(target, arguments) { UseShellExecute = false })) { }
                return true;
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is Win32Exception)
            {
                ToolLog.Add(Program.Title + " couldn't move to its new place and runs from the old one: " + e.Message);
                return false;
            }
        }

        // After an update two copies can start from the old place in the same moment: the window, and the one an older
        // task starts. Both put the program in its new place, and Windows lets only one write it. The other waits here
        // until the file is whole.
        static bool PutThereByAnother(string program)
        {
            for (int i = 0; i < 20; i++)
            {
                if (SameOrNewer(program)) return true;
                Thread.Sleep(250);
            }
            return false;
        }

        static bool SameOrNewer(string program)
        {
            try { return File.Exists(program) && AssemblyName.GetAssemblyName(program).Version >= typeof(Migrate).Assembly.GetName().Version; }
            catch (Exception e) when (e is IOException || e is BadImageFormatException || e is UnauthorizedAccessException) { return false; }
        }

        // The copy in the new place, when its window opens: the Start menu entry, the desktop shortcut and the line in
        // Windows' Installed apps point at it from now on, and the copy in Documents goes.
        public static void OldCopy()
        {
            string old = Places.OldProgram;
            string[] files = { old, old + Updater.OldEnding, old + Updater.NewEnding };
            if (!Updater.InPlace || !files.Any(File.Exists)) return;
            try
            {
                Uninstall.Register();
                foreach (string shortcut in new[] { Shortcuts.StartMenu, Shortcuts.Desktop }.Where(File.Exists)) Shortcuts.Add(shortcut);
            }
            catch (Exception e) { ToolLog.Add("The shortcuts couldn't be pointed at the new place: " + e.Message); }
            bool gone = false;
            for (int i = 0; i < 8 && !gone; i++)   // the copy that handed over needs a moment to end
            {
                if (i > 0) Thread.Sleep(250);
                gone = files.Count(TryDelete) == files.Length;
            }
            if (!File.Exists(old)) Tell(Program.Title + " moved out of Documents to where Windows keeps your programs. Your files stayed in Documents.");
        }

        static bool TryDelete(string file)
        {
            try
            {
                File.Delete(file);
                return true;
            }
            catch (IOException) { return false; }
            catch (UnauthorizedAccessException) { return false; }
        }

        // ---- the tasks ----

        // A task of an older version of this program becomes a line in the list of what runs by itself, and the task
        // goes. Whoever had one keeps what it gave them: the tool also runs after a restart of the PC, so "Start when I
        // sign in to Windows" is turned on for them. A script version's task is left alone, as before.
        public static void Tasks()
        {
            if (!Updater.InPlace) return;
            try
            {
                using (Named.Lock(LockName, LockWait)) TakeTasks();
            }
            catch (Exception e) { ToolLog.Add("An older Windows task couldn't be taken over: " + e.Message); }
        }

        static void TakeTasks()
        {
            bool autoExport = Take(AutoExport.TaskName, AutoExport.WatchId, "Auto Export");
            bool calendar = Take(Calendar.TaskName, Calendar.ReadId, "The Calendar Helper");
            if (!autoExport && !calendar) return;
            if (autoExport) AutoExport.Stop();   // the older version's copy that was waiting
            SignIn.Switch(true);
            Tell("Start when I sign in to Windows is on, so they run after a restart of your PC as before. You can turn it off under Settings.");
        }

        static bool Take(string task, string id, string name)
        {
            string program = (Scheduler.Starts(task) ?? "").Trim('"');
            if (program == "" || !(Places.Same(program, Places.OldProgram) || Places.Same(program, Places.InstalledProgram))) return false;
            ByItself.Keep(id);
            try { Scheduler.Remove(task); }
            catch (Exception) when (Scheduler.Starts(task) == null) { }   // another copy of the program took it away just now
            Tell(name + " runs inside " + Program.Title + " now. Its task in Windows' Task Scheduler is gone.");
            return true;
        }
#endif
    }
}
