// The main window: the list of tools, each turned on or off by the player, and what the last click did.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    // ToolsWindowSite.cs has the parts the Microsoft Store version doesn't need, because Windows does them there.
    sealed partial class ToolsWindow : Form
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
        string shown;   // what the rows said when the list was last built

        bool Testing { get { return selfTest != ""; } }

        public ToolsWindow(string selfTestFolder)
        {
            selfTest = selfTestFolder;
            tip = look.MakeTip();
            BuildWindow();
            Shown += (s, e) => Guard(Open);
            Activated += (s, e) => Refill();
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
                "Opens Documents\\Elder Scrolls Online\\Fury's Tools: your settings, exports, backups and logs, in the same place for everyone.");
            folder.Click += (s, e) => Guard(OpenFolder);
            Button copy = Place(this, look.MakeButton("Copy details for help", new Rectangle(178, 540, 190, ButtonHeight), look.Normal), BottomLeft,
                "Copies the version, your folders, your tools and the newest log lines, without your Windows user name. Paste it where you ask for help.");
            copy.Click += (s, e) => Guard(CopyDetails);
            AddOwnButtons();
            logBox = Place(this, new TextBox
            {
                Bounds = new Rectangle(Side, 584, 860, 100), Multiline = true, ScrollBars = ScrollBars.Vertical, ReadOnly = true,
                BackColor = look.Deep, ForeColor = look.Sub, BorderStyle = BorderStyle.FixedSingle
            }, BottomLeft | AnchorStyles.Right);
            // Room for every tool under two headings, where the screen has it.
            ClientSize = new Size(900, Math.Max(520, Math.Min(770, Screen.PrimaryScreen.WorkingArea.Height - 40)));
            if (!Testing) WindowPlace.Keep(this, "tools");
        }

        void Open()
        {
            Opened();
            FillList();
            if (!Testing) foreach (string line in Migrate.ToldByAll()) Say(line);
            Say(choices.On.Count == 0 ? "Turn on the tools you want. You can turn them off again any time." : "Click a tool to run it.");
            if (Testing) RunSelfTest();
        }

        partial void AddOwnButtons();
        partial void Opened();
        partial void AddFirstRows(ref int top);
        partial void AddSettingRows(ref int top);
        partial void AddLastRows(ref int top);

        // True for the copy that is set up on this PC. The Microsoft Store version always is.
        static bool InPlace
        {
            get
            {
#if STORE
                return true;
#else
                return Updater.InPlace;
#endif
            }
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
            AddFirstRows(ref top);
            Tool[] on = Suite.Tools.Where(IsOn).ToArray(), off = Suite.Tools.Where(t => !IsOn(t)).ToArray();
            if (on.Length > 0) Heading("Your tools", ref top);
            foreach (Tool t in on) ToolRow(t, ref top);
            if (off.Length > 0) Heading(on.Length > 0 ? "More tools" : "Tools", ref top);
            foreach (Tool t in off) ToolRow(t, ref top);
            if (InPlace)
            {
                Heading("Settings", ref top);
                SignInRow(ref top);
                AddSettingRows(ref top);
            }
            AddLastRows(ref top);
            list.ResumeLayout(true);
            list.AutoScrollPosition = new Point(0, scrolled);
            list.Invalidate();   // nothing of the old rows stays on screen, least of all of a hidden section
            shown = RowState();
        }

        // What the rows say depends on things a tool's own window can change, such as Run by itself. Coming back to
        // this window, or closing the tool's window, builds the list again when any of that is different now.
        string RowState()
        {
            return string.Join("|", Suite.Tools.Select(t => (IsOn(t) ? "on" : "off") + (t.AddonMissing ? " missing" : "") + t.Note())) + (InPlace && SignIn.IsOn);
        }

        // ---- start when I sign in to Windows ----

        void SignInRow(ref int top)
        {
            bool on = SignIn.IsOn;
            Panel row = Row("Start when I sign in to Windows", on
                ? "On. Fury's Tools waits by the clock from sign-in on, without a window, so the tools that run by themselves always work."
                : "Off. The tools that run by themselves work once you opened Fury's Tools, until you sign out or click Exit on its icon by the clock.", !on, ref top);
            Buttons(row, on
                ? MakeButton("Turn off", Lit, "Fury's Tools no longer starts with Windows.", () => SwitchSignIn(false))
                : MakeButton("Turn on", look.Normal, "Starts Fury's Tools without a window when you sign in to Windows. It shows an icon by the clock and only does the work of the tools you let run by themselves.",
                    () => SwitchSignIn(true)));
        }

        void SwitchSignIn(bool on)
        {
            SignIn.Switch(on);
            Later(FillList);
            Report("Start when I sign in to Windows is " + (on ? "on." : "off."));
        }

        void Refill()
        {
            if (shown == null || Testing || IsDisposed) return;
            string now;
            try { now = RowState(); }
            catch (Exception) { return; }   // the next click on a row says what is wrong
            if (now != shown) Later(FillList);
        }

        bool IsOn(Tool t) { return t.IsOnNow != null ? t.IsOnNow() : choices.On.Contains(t.Id); }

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

        // The button of something that is on ("Turn off") is lit: a bright edge and text on a half-bright fill, so on and
        // off tell apart at a glance. The filled look stays with the buttons that run something.
        ButtonLook lit;
        ButtonLook Lit
        {
            get
            {
                return lit ?? (lit = new ButtonLook
                {
                    Fill = Mix(look.Select, look.Violet, 0.3), FillOn = Mix(look.Select, look.Violet, 0.45), Edge = look.Violet, EdgeOn = look.Violet,
                    Text = look.Text, TextOn = look.Text
                });
            }
        }

        static Color Mix(Color a, Color b, double part)
        {
            return Color.FromArgb((int)(a.R + (b.R - a.R) * part), (int)(a.G + (b.G - a.G) * part), (int)(a.B + (b.B - a.B) * part));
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
            bool on = IsOn(t), missing = t.AddonMissing;
            Panel row = Row(t.Name, missing ? t.About + "\nNeeds the addon " + t.AddonName + ", which isn't on this PC." : t.About + t.Note(), !on, ref top);
            var buttons = new List<Button>();
            if (missing) buttons.Add(MakeButton("Get the addon", look.Normal, "Opens the addon's ESOUI page in your browser.", () => Places.Open(t.AddonPage)));
            else if (on) buttons.AddRange(t.Actions.Select(a => MakeButton(a.Button, look.Main, a.Tip, () => Run(t, a))));
            buttons.Add(on
                ? MakeButton("Turn off", Lit, "Moves the tool to More tools. The files it made stay.", () => Switch(t, false))
                : MakeButton("Turn on", look.Normal, "Puts the tool on your list.", () => Switch(t, true)));
            Buttons(row, buttons.ToArray());
        }

        void Switch(Tool t, bool on)
        {
            if (t.Switch != null) t.Switch(on);
            else if (on) choices.On.Add(t.Id);
            else
            {
                if (t.TurnOff != null) t.TurnOff();
                choices.On.Remove(t.Id);
            }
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
                // The tool's window is a program of its own. When it closes, the rows here are looked at again.
                Process window = Process.Start(new ProcessStartInfo(Application.ExecutablePath, "-Tool " + a.Id) { UseShellExecute = false });
                window.EnableRaisingEvents = true;
                window.Exited += (s, e) =>
                {
                    window.Dispose();
                    try { BeginInvoke(new Action(Refill)); }
                    catch (InvalidOperationException) { }   // this window closed first
                };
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

        void OpenFolder()
        {
            Directory.CreateDirectory(Places.Shared);
            Places.Open(Places.Shared);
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
            catch (OperationCanceledException) { }   // the player closed a tool's question: nothing changes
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
                lines.Add(t.Name + ": " + (IsOn(t) ? "on" : "off") + addon);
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
                foreach (Tool t in Suite.Tools.Where(t => t.Switch == null)) choices.On.Add(t.Id);
                FillList();
                var places = new Places { Exports = selfTest };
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
