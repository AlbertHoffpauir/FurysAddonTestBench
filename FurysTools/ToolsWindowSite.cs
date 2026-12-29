// The parts of the main window that only the version from toolset.furyous.me has: Set it up, the shortcuts, the personal
// list and Check for updates. In the Microsoft Store version Windows installs, updates and removes the program.
using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed partial class ToolsWindow
    {
        Button update, desktop;
        bool personalHidden;   // until the window is opened again
        string startedAs;      // the program file as it was when this window opened
        string updatedTo;      // the version this window put in place, for the restart question
        bool restartAsked;     // once is enough: after a No the new version waits for the next start
        System.Windows.Forms.Timer watch;

        partial void AddOwnButtons()
        {
            update = Place(this, look.MakeButton("Check for updates", new Rectangle(376, 540, 170, ButtonHeight), look.Normal), BottomLeft,
                "Asks toolset.furyous.me for the newest version. Nothing is replaced until you say yes.");
            update.Click += (s, e) => CheckForUpdates();
            desktop = Place(this, look.MakeButton("", new Rectangle(554, 540, 200, ButtonHeight), look.Normal), BottomLeft);
            desktop.Click += (s, e) => Guard(SwitchDesktop);
        }

        partial void Opened()
        {
            Updater.CleanUp();
            if (InPlace && !Testing)
            {
                Uninstall.Register();
                if (!choices.StartMenuDone) AddToStartMenu();
            }
            ShowDesktopButton();
            startedAs = Updater.Stamp();
            if (Testing) return;
            // A tool that runs by itself can bring a new version in while this window is open.
            watch = new System.Windows.Forms.Timer { Interval = 15000 };
            watch.Tick += (s, e) => Guard(OfferRestart);
            watch.Start();
            Disposed += (s, e) => watch.Dispose();
            UpdateByItself();
        }

        partial void AddFirstRows(ref int top) { if (OffersSetUp) SetUpRow(ref top); }

        partial void AddLastRows(ref int top)
        {
            if (InPlace) UpdateRow(ref top);
            if (PersonalList.Exists && !personalHidden) PersonalRows(ref top);
        }

        // ---- set it up, and the shortcuts ----

        // True when the program runs from somewhere else, such as Downloads, and was not told to stay there.
        bool OffersSetUp { get { return !choices.SetUpAsked && !InPlace; } }

        // True for the copy in the shared folder.
        static bool InPlace { get { return Updater.InPlace; } }

        void SetUpRow(ref int top)
        {
            Panel row = Row("Put Fury's Tools in its own folder",
                "Copies it to Documents\\Elder Scrolls Online\\Fury's Tools and adds it to your Start menu.", false, ref top);
            Buttons(row,
                MakeButton("Set it up", look.Main, "Copies the program, adds it to your Start menu and opens the copy. You can delete the downloaded file after that.", SetUp),
                MakeButton("Not now", look.Normal, "Hides this. The program runs from where it is.", () =>
                {
                    choices.SetUpAsked = true;
                    SaveChoices();
                    Later(FillList);
                }));
        }

        void SetUp()
        {
            string target = Places.SharedProgram;
            Directory.CreateDirectory(Places.Shared);
            bool waiting = AutoExport.Stop();
            bool copied;
            Cursor = Cursors.WaitCursor;
            try { copied = CopyTo(target); }
            finally
            {
                Cursor = Cursors.Default;
                if (waiting) AutoExport.Resume();
            }
            if (!copied)
            {
                Info("The Fury's Tools in that folder is open. Close it, then click Set it up again.");
                return;
            }
            Report("Fury's Tools " + Program.Version + " is in its folder.");
            AddToStartMenu();
            if (File.Exists(Shortcuts.Desktop))
            {
                AddShortcut(Shortcuts.Desktop, "desktop");   // written again, so an older one gets today's icon
                Info("Fury's Tools " + Program.Version + " is set up. Your desktop shortcut opens it. It starts now.");
            }
            else if (MessageBox.Show(this, "Put a shortcut on your desktop too?", Program.Title,
                MessageBoxButtons.YesNo, MessageBoxIcon.Question) == DialogResult.Yes) AddShortcut(Shortcuts.Desktop, "desktop");
            using (Process.Start(new ProcessStartInfo(target) { UseShellExecute = false })) { }
            Close();
        }

        // A copy that was just told to stop needs a moment until Windows lets go of its file.
        static bool CopyTo(string target)
        {
            const int Tries = 24, Wait = 250;
            for (int i = 1; ; i++)
            {
                try
                {
                    File.Copy(Application.ExecutablePath, target, true);
                    return true;
                }
                catch (Exception e) when (File.Exists(target) && (e is IOException || e is UnauthorizedAccessException))
                {
                    if (i == Tries) return false;
                }
                Thread.Sleep(Wait);
            }
        }

        // Once only: someone who takes it off the Start menu doesn't get it back.
        void AddToStartMenu()
        {
            AddShortcut(Shortcuts.StartMenu, "Start menu");
            choices.StartMenuDone = true;
            SaveChoices();
        }

        // The program works without a shortcut, so a PC that refuses one only gets a line about it.
        void AddShortcut(string file, string where)
        {
            try
            {
                Shortcuts.Add(file);
                Report("Fury's Tools is on your " + where + ".");
            }
            catch (Exception e) { Report("Windows didn't let me add it to your " + where + ": " + ShowPath(e.Message)); }
        }

        void ShowDesktopButton()
        {
            bool there = File.Exists(Shortcuts.Desktop);
            string tipText = there ? "Takes Fury's Tools off your desktop. The program stays."
                : InPlace ? "Puts Fury's Tools on your desktop." : "Click Set it up first. The shortcut starts the copy in the shared folder.";
            desktop.Text = there ? "Remove desktop shortcut" : "Add desktop shortcut";
            desktop.Enabled = there || InPlace || File.Exists(Places.SharedProgram);
            tip.SetToolTip(desktop, Look.Wrap(tipText, 80));
        }

        void SwitchDesktop()
        {
            if (File.Exists(Shortcuts.Desktop))
            {
                File.Delete(Shortcuts.Desktop);
                Report("Fury's Tools is off your desktop.");
            }
            else AddShortcut(Shortcuts.Desktop, "desktop");
            ShowDesktopButton();
        }

        // ---- the personal list ----

        void PersonalRows(ref int top)
        {
            Heading("My programs", ref top);
            foreach (PersonalProgram p in PersonalList.Read())
            {
                PersonalProgram mine = p;
                bool there = File.Exists(p.Path) || Directory.Exists(p.Path);
                Panel row = Row(p.Name, there ? p.Path : "Not there any more: " + p.Path, !there, ref top);
                Button remove = MakeButton("Remove", look.Normal, "Takes it off this list. The program itself stays on your PC.", () => RemovePersonal(mine));
                if (there) Buttons(row, MakeButton("Open", look.Main, "Opens it the way Windows does.", () => OpenPersonal(mine)), remove);
                else Buttons(row, remove);
            }
            Button add = MakeButton("Add a program...", look.Normal, "Pick a program, script or shortcut to put on this list.", AddPersonal);
            Button hide = MakeButton("Hide my programs", look.Normal, "Hides this section until you open Fury's Tools again.", () =>
            {
                personalHidden = true;
                Later(FillList);
            });
            add.Location = new Point(0, top);
            add.Width = 160;
            hide.Location = new Point(168, top);
            hide.Width = 170;
            list.Controls.Add(add);
            list.Controls.Add(hide);
            top += ButtonHeight + RowGap;
        }

        // Nothing here is logged: a problem shows in a message only.
        void OpenPersonal(PersonalProgram p)
        {
            try
            {
                string folder = Path.GetDirectoryName(p.Path) ?? "";
                using (Process.Start(new ProcessStartInfo(p.Path) { UseShellExecute = true, WorkingDirectory = folder })) { }
            }
            catch (Win32Exception e) { Info(p.Name + " didn't open: " + e.Message); }
        }

        void AddPersonal()
        {
            using (var dlg = new OpenFileDialog { Title = "Pick a program", Filter = "All files|*.*", DereferenceLinks = false })
            {
                if (dlg.ShowDialog(this) != DialogResult.OK) return;
                var programs = PersonalList.Read();
                programs.Add(new PersonalProgram { Name = Path.GetFileNameWithoutExtension(dlg.FileName), Path = dlg.FileName });
                PersonalList.Write(programs);
            }
            Later(FillList);
        }

        void RemovePersonal(PersonalProgram p)
        {
            string ask = "Take " + p.Name + " off this list? The program itself stays on your PC.";
            if (MessageBox.Show(this, ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) != DialogResult.OK) return;
            PersonalList.Write(PersonalList.Read().Where(o => o.Name != p.Name || o.Path != p.Path));
            Later(FillList);
        }

        // ---- updates ----

        // Going online happens away from the window, so a slow connection never freezes it.
        async void CheckForUpdates()
        {
            if (Replaced)
            {
                restartAsked = false;
                Guard(OfferRestart);
                return;
            }
            update.Enabled = false;
            try
            {
                Say("Asking toolset.furyous.me for the newest version...");
                Release newest = await Task.Run(() => Updater.Newest());
                if (IsDisposed) return;
                if (!newest.IsNewer)
                {
                    Report("You have the newest version, " + Program.Version + ".");
                    return;
                }
                string ask = "Version " + Program.Dated(newest.Version) + " is out. You have " + Program.Version + ".\n\nUpdate now? Fury's Tools closes and opens again.";
                if (MessageBox.Show(this, ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) != DialogResult.OK) return;
                Say("Downloading version " + Program.Dated(newest.Version) + "...");
                await Task.Run(() => Updater.Download(newest));
                if (IsDisposed) return;
                Updater.Swap();
                if (AutoExport.Stop()) AutoExport.Resume();   // on the new version
                Report("Updated from " + Program.Version + " to " + Program.Dated(newest.Version) + ".");
                Updater.Restart();
                Close();
            }
            catch (UpdateProblem e) { if (!IsDisposed) Guard(() => OfferPage(e.Message)); }
            catch (Exception e) { if (!IsDisposed) Guard(() => { throw new InvalidOperationException(e.Message, e); }); }
            finally { if (!IsDisposed) update.Enabled = true; }
        }

        // ---- update by itself ----

        void UpdateRow(ref int top)
        {
            bool on = choices.UpdateByItself;
            Heading("Updates", ref top);
            Panel row = Row("Update by itself", on
                ? "On. Looks for a new version when you open Fury's Tools, and once a day while a tool runs by itself."
                : "Gets new versions from toolset.furyous.me without a click. While it is off, you click Check for updates.", !on, ref top);
            Buttons(row, on
                ? MakeButton("Turn off", look.Normal, "New versions wait until you click Check for updates.", () => SwitchUpdates(false))
                : MakeButton("Turn on", look.Normal, "Looks for a new version now and from then on. Each download is checked against the site's checksum before it is used.",
                    () => SwitchUpdates(true)));
        }

        void SwitchUpdates(bool on)
        {
            choices.UpdateByItself = on;
            SaveChoices();
            Later(FillList);
            Report("Update by itself is " + (on ? "on." : "off."));
            if (on && !Testing) UpdateByItself();
        }

        // Away from the window, and without a question before it: a problem is a line in the log, and this copy works
        // on as it is. Once the new version is in place the window asks whether to restart.
        async void UpdateByItself()
        {
            if (!InPlace || !choices.UpdateByItself) return;
            if (Replaced)
            {
                restartAsked = false;
                OfferRestart();
                return;
            }
            try
            {
                string version = await Task.Run(() => Updater.ByItself(false));
                if (IsDisposed || version == null) return;
                if (AutoExport.Stop()) AutoExport.Resume();   // on the new version
                Report("Updated by itself from " + Program.Version + " to " + version + ".");
                updatedTo = version;
                OfferRestart();
            }
            catch (UpdateProblem e) { if (!IsDisposed) Report("No update by itself: " + e.Message); }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { if (!IsDisposed) Report("No update by itself: " + ShowPath(e.Message)); }
        }

        // True once a newer program file has taken the place of the one this window runs from.
        bool Replaced
        {
            get
            {
                string now = Updater.Stamp();
                return now != null && startedAs != null && now != startedAs;
            }
        }

        // Asked once the window is free: the timer comes back while another question or a file picker is open, and a
        // tool that makes a file keeps the window busy until it is done. Windows that tools opened are programs of
        // their own and stay as they are.
        void OfferRestart()
        {
            if (restartAsked || IsDisposed || !CanFocus || !Replaced) return;
            restartAsked = true;
            string version = updatedTo ?? Updater.InPlaceVersion();   // a tool running by itself may have brought it in
            string ask = (version == null ? "A newer version of Fury's Tools is ready." : "Fury's Tools was updated to " + version + ".") +
                "\n\nRestart it now?\n\nWith No this window stays as it is, and the new version opens the next time you start Fury's Tools.";
            if (MessageBox.Show(this, ask, Program.Title, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
            {
                Report("The new version opens the next time you start Fury's Tools.");
                return;
            }
            Updater.Restart();
            Close();
        }

        // When it can't update itself, the player downloads the same single file by hand.
        void OfferPage(string why)
        {
            Report("No update: " + why);
            string ask = why + " Nothing was changed.\n\nOpen toolset.furyous.me to download the newest version yourself?";
            if (MessageBox.Show(this, ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Information) == DialogResult.OK) Places.Open(Updater.Page);
        }
    }
}
