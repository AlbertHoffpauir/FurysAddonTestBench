// The main window: the list of tools, each turned on or off by the player, and what the last click did.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class ToolsWindow : Form
    {
        const int Side = 20, RowHeight = 66, RowGap = 6, ButtonHeight = 32;
        const AnchorStyles TopLeft = AnchorStyles.Top | AnchorStyles.Left;
        const AnchorStyles TopWide = TopLeft | AnchorStyles.Right;
        const AnchorStyles BottomLeft = AnchorStyles.Bottom | AnchorStyles.Left;

        public int Problems;

        readonly string selfTest;
        readonly Choices choices = Choices.Read();
        readonly Look look = Look.For(Helper.FindAddOns());
        readonly ToolTip tip;
        Panel list;
        TextBox logBox;
        Button update, desktop;
        bool personalHidden;   // until the window is opened again

        bool Testing { get { return selfTest != ""; } }

        public ToolsWindow(string selfTestFolder)
        {
            selfTest = selfTestFolder;
            tip = look.MakeTip();
            BuildWindow();
            Shown += (s, e) => Guard(Open);
        }

        // ---- the fixed parts, laid out at 900 x 700 ----

        T Place<T>(Control on, T part, AnchorStyles anchor, string tipText = null) where T : Control
        {
            part.Anchor = anchor;
            if (tipText != null) tip.SetToolTip(part, Look.Wrap(tipText, 80));
            on.Controls.Add(part);
            return part;
        }

        void BuildWindow()
        {
            Text = Program.Title + " " + Program.Version;
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.None;
            ClientSize = new Size(900, 700);
            MinimumSize = new Size(790, 520);
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = look.Panel;
            ForeColor = look.Text;
            Font = look.Body;

            Place(this, look.MakeLabel(Program.Title, new Rectangle(Side, 10, 480, 40), look.Text, look.Title), TopLeft);
            Place(this, new Panel { Bounds = new Rectangle(Side, 54, 860, 2), BackColor = look.Violet }, TopWide);
            list = Place(this, new Panel { Bounds = new Rectangle(Side, 68, 860, 460), AutoScroll = true, BackColor = look.Panel },
                TopWide | AnchorStyles.Bottom);
            Button folder = Place(this, look.MakeButton("Open the folder", new Rectangle(Side, 540, 150, ButtonHeight), look.Normal), BottomLeft,
                "Opens Documents\\Elder Scrolls Online\\Fury's Tools, the same folder for everyone.");
            folder.Click += (s, e) => Guard(OpenFolder);
            Button copy = Place(this, look.MakeButton("Copy details for help", new Rectangle(178, 540, 190, ButtonHeight), look.Normal), BottomLeft,
                "Copies the version, your folders, your tools and the newest log lines, without your Windows user name. Paste it where you ask for help.");
            copy.Click += (s, e) => Guard(CopyDetails);
            update = Place(this, look.MakeButton("Check for updates", new Rectangle(376, 540, 170, ButtonHeight), look.Normal), BottomLeft,
                "Asks toolset.furyous.me for the newest version. This is the only time the program goes online, and nothing is replaced until you say yes.");
            update.Click += (s, e) => CheckForUpdates();
            desktop = Place(this, look.MakeButton("", new Rectangle(554, 540, 200, ButtonHeight), look.Normal), BottomLeft);
            desktop.Click += (s, e) => Guard(SwitchDesktop);
            logBox = Place(this, new TextBox
            {
                Bounds = new Rectangle(Side, 584, 860, 100), Multiline = true, ScrollBars = ScrollBars.Vertical, ReadOnly = true,
                BackColor = look.Deep, ForeColor = look.Sub, BorderStyle = BorderStyle.FixedSingle
            }, BottomLeft | AnchorStyles.Right);
            // Room for every tool under two headings, where the screen has it.
            ClientSize = new Size(900, Math.Max(520, Math.Min(770, Screen.PrimaryScreen.WorkingArea.Height - 40)));
        }

        void Open()
        {
            Updater.CleanUp();
            if (InPlace && !Testing)
            {
                Uninstall.Register();
                if (!choices.StartMenuDone) AddToStartMenu();
            }
            FillList();
            ShowDesktopButton();
            Say(choices.On.Count == 0 ? "Turn on the tools you want. You can turn them off again any time." : "Click a tool to run it.");
            if (Testing) RunSelfTest();
        }

        // ---- the list ----

        // Builds the whole list again and keeps the scroll place.
        void FillList()
        {
            int scrolled = -list.AutoScrollPosition.Y;
            list.SuspendLayout();
            foreach (Control old in list.Controls.Cast<Control>().ToList()) old.Dispose();
            list.AutoScrollPosition = Point.Empty;
            int top = 0;
            if (OffersSetUp) SetUpRow(ref top);
            Tool[] on = Suite.Tools.Where(IsOn).ToArray(), off = Suite.Tools.Where(t => !IsOn(t)).ToArray();
            if (on.Length > 0) Heading("Your tools", ref top);
            foreach (Tool t in on) ToolRow(t, ref top);
            if (off.Length > 0) Heading(on.Length > 0 ? "More tools" : "Tools", ref top);
            foreach (Tool t in off) ToolRow(t, ref top);
            if (PersonalList.Exists && !personalHidden) PersonalRows(ref top);
            list.ResumeLayout(true);
            list.AutoScrollPosition = new Point(0, scrolled);
            list.Invalidate();   // nothing of the old rows stays on screen, least of all of a hidden section
        }

        bool IsOn(Tool t) { return t.IsOnNow != null ? t.IsOnNow() : t.NotYet == null && choices.On.Contains(t.Id); }

        void Heading(string text, ref int top)
        {
            if (top > 0) top += 6;
            Place(list, look.MakeLabel(text, new Rectangle(0, top, 400, 24), look.Blue, look.Bold), TopLeft);
            top += 28;
        }

        // A row: the name and a line about it on the left. Buttons are added from the right.
        Panel Row(string name, string about, bool dim, ref int top)
        {
            var row = Place(list, new Panel
            {
                Bounds = new Rectangle(0, top, list.ClientSize.Width - SystemInformation.VerticalScrollBarWidth, RowHeight), BackColor = look.Stripe
            }, TopWide);
            Place(row, look.MakeLabel(name, new Rectangle(14, 7, row.Width - 28, 20), dim ? look.Sub : look.Text, look.Bold), TopWide);
            Place(row, look.MakeLabel(about, new Rectangle(14, 27, row.Width - 28, 38), dim ? look.Muted : look.Sub, look.Body), TopWide);
            top += RowHeight + RowGap;
            return row;
        }

        // Puts the buttons in the top right corner, the last one at the edge; the line about the tool ends before them.
        void Buttons(Panel row, params Button[] buttons)
        {
            int right = row.Width - 12;
            foreach (Button b in buttons.Reverse())
            {
                b.Width = TextRenderer.MeasureText(b.Text, b.Font).Width + 28;
                right -= b.Width;
                b.Location = new Point(right, (RowHeight - ButtonHeight) / 2);
                b.Anchor = AnchorStyles.Top | AnchorStyles.Right;
                row.Controls.Add(b);
                right -= 8;
            }
            foreach (Label l in row.Controls.OfType<Label>()) l.Width = right - l.Left;
        }

        Button MakeButton(string text, ButtonLook style, string tipText, Action work)
        {
            Button b = look.MakeButton(text, new Rectangle(0, 0, 100, ButtonHeight), style);
            b.AccessibleDescription = tipText;
            tip.SetToolTip(b, Look.Wrap(tipText, 80));
            b.Click += (s, e) => Guard(work);
            return b;
        }

        void ToolRow(Tool t, ref int top)
        {
            if (t.NotYet != null)
            {
                Row(t.Name, t.About + "\n" + t.NotYet, true, ref top);
                return;
            }
            bool on = IsOn(t), missing = t.AddonMissing;
            Panel row = Row(t.Name, missing ? t.About + "\nNeeds the addon " + t.AddonName + ", which isn't on this PC." : t.About + t.Note(), !on, ref top);
            var buttons = new List<Button>();
            if (missing) buttons.Add(MakeButton("Get the addon", look.Normal, "Opens the addon's ESOUI page in your browser.", () => Places.Open(t.AddonPage)));
            else if (on) buttons.AddRange(t.Actions.Select(a => MakeButton(a.Button, look.Main, a.Tip, () => Run(t, a))));
            buttons.Add(on
                ? MakeButton("Turn off", look.Normal, "Moves the tool to More tools. The files it made stay.", () => Switch(t, false))
                : MakeButton("Turn on", look.Normal, "Puts the tool on your list.", () => Switch(t, true)));
            Buttons(row, buttons.ToArray());
        }

        void Switch(Tool t, bool on)
        {
            if (t.Switch != null) t.Switch(on);
            else if (on) choices.On.Add(t.Id);
            else choices.On.Remove(t.Id);
            SaveChoices();
            Later(FillList);   // the clicked button goes away with the old list, so its click has to end first
            Report(t.Name + (on ? " is on." : " is off. The files it made are still there."));
        }

        void Later(Action work) { BeginInvoke(new Action(() => Guard(work))); }

        void SaveChoices() { if (!Testing) choices.Save(); }

        // ---- running a tool ----

        void Run(Tool t, ToolAction a)
        {
            if (a.Window != null)
            {
                using (Process.Start(new ProcessStartInfo(Application.ExecutablePath, "-Tool " + a.Id) { UseShellExecute = false })) { }
                Report(t.Name + " opened.");
                return;
            }
            Outcome done;
            Cursor = Cursors.WaitCursor;
            try { done = a.Run(Places.Default()); }
            finally { Cursor = Cursors.Default; }
            Report(t.Name + ": " + done.Text);
            if (!done.Ok) Info(done.Text);
            else OpenResult(done.File);
        }

        void OpenResult(string file)
        {
            try { Places.Open(file); }
            catch (Win32Exception) { Report("Windows has no program set for this kind of file. It is here: " + ShowPath(file)); }
        }

        // ---- the shared folder ----

        // True when the program runs from somewhere else, such as Downloads, and was not told to stay there.
        bool OffersSetUp { get { return !choices.SetUpAsked && !InPlace; } }

        // True for the copy in the shared folder.
        static bool InPlace
        {
            get
            {
                return string.Equals(Path.GetFullPath(Application.ExecutablePath), Path.GetFullPath(Places.SharedProgram),
                    StringComparison.OrdinalIgnoreCase);
            }
        }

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

        void OpenFolder()
        {
            Directory.CreateDirectory(Places.Shared);
            Places.Open(Places.Shared);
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
                string ask = "Version " + newest.Version + " is out. You have " + Program.Version + ".\n\nUpdate now? Fury's Tools closes and opens again.";
                if (MessageBox.Show(this, ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) != DialogResult.OK) return;
                Say("Downloading version " + newest.Version + "...");
                await Task.Run(() => Updater.Download(newest));
                if (IsDisposed) return;
                Updater.Swap();
                if (AutoExport.Stop()) AutoExport.Resume();   // on the new version
                Report("Updated from " + Program.Version + " to " + newest.Version + ".");
                using (Process.Start(new ProcessStartInfo(Application.ExecutablePath) { UseShellExecute = false })) { }
                Close();
            }
            catch (UpdateProblem e) { if (!IsDisposed) Guard(() => OfferPage(e.Message)); }
            catch (Exception e) { if (!IsDisposed) Guard(() => { throw new InvalidOperationException(e.Message, e); }); }
            finally { if (!IsDisposed) update.Enabled = true; }
        }

        // When it can't update itself, the player downloads the same single file by hand.
        void OfferPage(string why)
        {
            Report("No update: " + why);
            string ask = why + " Nothing was changed.\n\nOpen toolset.furyous.me to download the newest version yourself?";
            if (MessageBox.Show(this, ask, Program.Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Information) == DialogResult.OK) Places.Open(Updater.Page);
        }

        // ---- messages, log, help ----

        void Say(string text) { logBox.AppendText(DateTime.Now.ToString("HH:mm:ss") + "  " + text + "\r\n"); }

        void Report(string text)
        {
            Say(text);
            if (!Testing) ToolLog.Add(text);
        }

        void Info(string text)
        {
            if (!Testing) MessageBox.Show(this, text, Program.Title, MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        // Runs one click's work. If anything goes wrong the reason is shown and logged instead of being lost.
        void Guard(Action work)
        {
            try { work(); }
            catch (ToolProblem e) { Info(e.Message); }
            catch (Exception e)
            {
                Problems++;
                Report("Something went wrong: " + ShowPath(e.Message));
                Info("Something went wrong: " + e.Message);
            }
        }

        // The Windows user name is left out of anything that may be shared.
        static string ShowPath(string text)
        {
            string home = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
            return home == "" ? text : Replace(text, home, "%USERPROFILE%");
        }

        static string Replace(string text, string what, string with)
        {
            int at = text.IndexOf(what, StringComparison.OrdinalIgnoreCase);
            return at < 0 ? text : text.Substring(0, at) + with + Replace(text.Substring(at + what.Length), what, with);
        }

        string Details()
        {
            var lines = new List<string>
            {
                Program.Title + " " + Program.Version,
                "Windows: " + Environment.OSVersion.Version,
                "Program: " + ShowPath(Application.ExecutablePath),
                "ESO folder: " + ShowPath(Places.Eso) + (Directory.Exists(Places.Eso) ? "" : " (not there)")
            };
            foreach (Tool t in Suite.Tools)
            {
                string addon = t.Addon == null ? "" : t.AddonMissing ? ", addon not installed" : ", addon installed";
                lines.Add(t.Name + ": " + (t.NotYet != null ? "not in this version" : IsOn(t) ? "on" : "off") + addon);
            }
            lines.Add("Newest log lines:");
            lines.AddRange(ToolLog.Newest(30).Select(ShowPath));
            return string.Join("\r\n", lines) + "\r\n";
        }

        void CopyDetails()
        {
            Clipboard.SetText(Details());
            Say("Copied. Paste it where you ask for help.");
        }

        // ---- self test ----

        void RunSelfTest()
        {
            Directory.CreateDirectory(selfTest);
            Guard(() =>
            {
                Picture("selftest-window-first.png");
                foreach (Tool t in Suite.Tools.Where(t => t.NotYet == null && t.Switch == null)) choices.On.Add(t.Id);
                FillList();
                var places = new Places { EsoFolder = selfTest, Desktop = selfTest };
                foreach (ToolAction a in Suite.Tools.SelectMany(t => t.Actions).Where(a => a.Run != null))
                {
                    Report(a.Id + ": " + a.Run(places).Text);
                }
                Picture("selftest-window.png");
            });
            File.WriteAllText(Path.Combine(selfTest, "selftest-log.txt"), Details() + ShowPath(logBox.Text));
            Close();
        }

        void Picture(string name)
        {
            Application.DoEvents();
            using (var picture = new Bitmap(Width, Height))
            {
                DrawToBitmap(picture, new Rectangle(0, 0, Width, Height));
                picture.Save(Path.Combine(selfTest, name), ImageFormat.Png);
            }
        }
    }
}
