// The window of the no-game test: pick an addon, press one button, read what was found.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class NoGameWindow : Form
    {
        const string Title = "Test an addon without the game";
        const int Side = 20, ListWidth = 270, Middle = Side + ListWidth + 16, PageWidth = 940, PageHeight = 640, Wide = PageWidth - Middle - Side;
        const AnchorStyles TopLeft = AnchorStyles.Top | AnchorStyles.Left, TopWide = TopLeft | AnchorStyles.Right;

        readonly string addOns = Helper.FindAddOns();
        readonly Look look;
        readonly ToolTip tip;
        readonly List<AddonEntry> addons;
        readonly TextBox filter;
        readonly ListBox list;
        readonly Button test, stop, report, folder, code;
        readonly Label status;
        readonly RichTextBox answer;
        CancellationTokenSource running;   // while a test runs
        string reportFile;

        public NoGameWindow()
        {
            look = Look.For(addOns);
            tip = look.MakeTip();
            addons = Helper.Addons(addOns);
            Text = Title;
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.None;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = look.Panel;
            ForeColor = look.Text;
            Font = look.Body;
            ClientSize = new Size(PageWidth, PageHeight);
            MinimumSize = new Size(860, 480);

            Put(look.MakeLabel(Title, new Rectangle(Side, 10, 500, 40), look.Text, look.Title), TopLeft);
            Label mark = Put(look.MakeLabel("Experimental", new Rectangle(PageWidth - Side - 120, 22, 120, 24), look.Warn, look.Bold), AnchorStyles.Top | AnchorStyles.Right);
            mark.TextAlign = ContentAlignment.TopRight;
            Put(new Panel { Bounds = new Rectangle(Side, 54, PageWidth - 2 * Side, 2), BackColor = look.Violet }, TopWide);
            Put(look.MakeLabel("Logs in with your addon on the game's own interface code, uses its settings, chat commands and windows, and tells what went wrong. "
                + "The game stays closed and your addon isn't changed.", new Rectangle(Side, 64, PageWidth - 2 * Side, 42), look.Sub, look.Body), TopWide);

            Put(look.MakeLabel("Find:", new Rectangle(Side, 115, 44, 24), look.Blue, look.Bold), TopLeft);
            filter = Put(new TextBox { Bounds = new Rectangle(Side + 46, 112, ListWidth - 46, 26), BackColor = look.Deep, ForeColor = look.Text, BorderStyle = BorderStyle.FixedSingle }, TopLeft);
            filter.TextChanged += (s, e) => FillList();
            list = Put(new ListBox
            {
                Bounds = new Rectangle(Side, 146, ListWidth, PageHeight - 146 - 64), BackColor = look.Deep, ForeColor = look.Text,
                BorderStyle = BorderStyle.FixedSingle, IntegralHeight = false
            }, TopLeft | AnchorStyles.Bottom);
            list.SelectedIndexChanged += (s, e) => ShowState();
            list.DoubleClick += (s, e) => { if (test.Enabled) Guard(TestPicked); };
            folder = Push("Another folder...", new Rectangle(Side, PageHeight - 48, 150, 32), look.Normal, TopLeft & ~AnchorStyles.Top | AnchorStyles.Bottom,
                "Tests an addon that isn't in the game's AddOns folder. Pick the folder that holds its .txt or .addon file.", TestOther);

            test = Push("Test this addon", new Rectangle(Middle, 110, 150, 34), look.Main, TopLeft, "Takes from a few seconds to a few minutes.", TestPicked);
            stop = Push("Stop", new Rectangle(Middle + 158, 110, 80, 34), look.Normal, TopLeft, "Ends the test.", StopTest);
            report = Push("Open the report", new Rectangle(Middle + 246, 110, 150, 34), look.Normal, TopLeft,
                "Opens the last test as a page in your browser, with the exact place of each error.", () => Places.Open(reportFile));
            status = Put(look.MakeLabel("", new Rectangle(Middle, 152, Wide, 24), look.Blue, look.Bold), TopWide);
            answer = Put(new RichTextBox
            {
                Bounds = new Rectangle(Middle, 180, Wide, PageHeight - 180 - 64), BackColor = look.Deep, ForeColor = look.Text, BorderStyle = BorderStyle.FixedSingle,
                ReadOnly = true, DetectUrls = false, Font = look.Body
            }, TopWide | AnchorStyles.Bottom);
            code = Push("Get the game's code again", new Rectangle(Middle, PageHeight - 48, 220, 32), look.Normal, AnchorStyles.Bottom | AnchorStyles.Left,
                "The test runs on the game's own interface code from github.com/esoui/esoui. Get it again after a game update.", () => Work(null));

            FillList();
            Say(addons.Count > 0 ? "Pick an addon on the left." : "No addons were found. Use Another folder.", look.Sub);
            FormClosing += (s, e) => { if (running != null) running.Cancel(); };
        }

        // ---- parts ----

        T Put<T>(T part, AnchorStyles anchor) where T : Control
        {
            part.Anchor = anchor;
            Controls.Add(part);
            return part;
        }

        Button Push(string text, Rectangle place, ButtonLook style, AnchorStyles anchor, string tipText, Action work)
        {
            Button b = Put(look.MakeButton(text, place, style), anchor);
            tip.SetToolTip(b, Look.Wrap(tipText, 80));
            b.Click += (s, e) => Guard(work);
            return b;
        }

        void FillList()
        {
            var picked = list.SelectedItem;
            list.BeginUpdate();
            list.Items.Clear();
            list.Items.AddRange(addons.Select(a => a.Name).Where(n => n.IndexOf(filter.Text.Trim(), StringComparison.OrdinalIgnoreCase) >= 0).ToArray());
            list.SelectedItem = picked != null && list.Items.Contains(picked) ? picked : list.Items.Count == 1 ? list.Items[0] : null;
            list.EndUpdate();
            ShowState();
        }

        void ShowState()
        {
            bool busy = running != null;
            test.Enabled = !busy && list.SelectedItem != null;
            stop.Enabled = busy;
            report.Enabled = !busy && reportFile != null;
            folder.Enabled = !busy;
            code.Enabled = !busy && NoGame.HasCode;
        }

        // ---- the buttons ----

        void TestPicked()
        {
            var picked = (string)list.SelectedItem;
            if (picked != null) Work(addons.First(a => a.Name == picked).Folder);
        }

        void StopTest()
        {
            if (running == null) return;
            Status("Stopping ...", look.Sub);
            running.Cancel();
        }

        void TestOther()
        {
            using (var ask = new FolderBrowserDialog { Description = "Pick the addon's folder, the one with its .txt or .addon file in it.", ShowNewFolderButton = false })
            {
                if (ask.ShowDialog(this) != DialogResult.OK) return;
                string picked = ask.SelectedPath.TrimEnd('/', '\\');
                if (Addon.ManifestOf(picked) == null)
                {
                    throw new ToolProblem("That folder isn't an addon: there is no " + Path.GetFileName(picked) + ".txt or .addon in it.");
                }
                Work(picked);
            }
        }

        // Tests the addon in this folder, or with no folder only gets the game's code again. One at a time, beside the window.
        async void Work(string addon)
        {
            bool get = addon == null || !NoGame.HasCode;
            if (get && !Ask("The test runs on the game's own interface code. It belongs to ZeniMax, so it isn't part of this program.\n\n"
                + "Get it now from its public home, github.com/esoui/esoui? It is about 9 MB, and 55 MB on this PC.")) return;
            running = new CancellationTokenSource();
            CancellationToken token = running.Token;
            ShowState();
            answer.Clear();
            string name = addon == null ? "" : Path.GetFileName(addon), file = null, problem = null;
            RunResult result = null;
            try
            {
                await Task.Run(() =>
                {
                    if (get) NoGame.GetCode(SayLater, token);
                    if (addon == null) return;
                    SayLater("Getting " + name + " ready. The first test takes longer.");
                    result = NoGameRun.Test(addon, addOns, text => SayLater(name + ". " + text), token);
                    file = NoGameReport.Save(result);
                });
            }
            catch (OperationCanceledException) { problem = ""; }
            catch (Exception e) { problem = e.Message; }
            running.Dispose();
            running = null;
            if (IsDisposed) return;
            if (file != null) reportFile = file;
            ShowState();
            if (problem == "") Status("Stopped.", look.Sub);
            else if (problem != null) Failed(problem);
            else if (result == null) Status("The game's code is on this PC. Pick an addon and test it.", look.Good);
            else Tell(result);
        }

        void Failed(string problem)
        {
            Status("The test could not run.", look.Warn);
            Say(problem, look.Text);
            ToolLog.Add("No-game test: " + problem.Split('\n')[0]);
        }

        // ---- the answer ----

        void Tell(RunResult r)
        {
            ToolLog.Add("No-game test: " + r.Addon + ". " + r.Summary);
            Status(r.Addon + ": " + r.Summary, r.Sure > 0 ? look.Bad : r.ToLookAt > 0 || !r.Whole ? look.Warn : look.Good);
            if (r.LostFiles.Count > 0) Say("Its manifest names files that aren't there, which the game skips without a word: " + string.Join(", ", r.LostFiles) + ".\n", look.Sub);
            foreach (StepResult s in r.Steps) Tell(s);
            Say(NoGameReport.Meaning, look.Muted);
            answer.Select(0, 0);
            answer.ScrollToCaret();
        }

        void Tell(StepResult s)
        {
            Say(s.Step.Title, look.Blue, look.Bold);
            if (s.Skipped != null) Say("Skipped. " + s.Skipped, look.Sub);
            else if (s.Stopped != null) Say(s.Stopped, look.Warn);
            else if (s.Found.Count == 0) Say(s.NotTested.Count == 0 ? "Clean: " + s.Step.What + "." : "Nothing found, but not everything could be tested.", s.NotTested.Count == 0 ? look.Good : look.Sub);
            foreach (Finding f in s.Found)
            {
                FindingKind kind = NoGameRun.KindOf(f);
                Say(kind.Tag + (f.Times > 1 ? " x" + f.Times : "") + (f.Where == "" ? "" : "  " + f.Where), kind.Sure ? look.Bad : look.Warn, look.Bold);
                Say(Cut(f.Text, 900), look.Text);
            }
            foreach (string did in s.Did) Say("Did: " + did, look.Muted);
            foreach (string gap in s.NotTested) Say("Not fully tested, and not the addon's fault: " + Cut(gap, 300), look.Muted);
            if (s.Along.Count > 0) Say("Not counted: " + s.Along.Count + " in addons that were only loaded with it. The report has them.", look.Muted);
            Say("", look.Text);
        }

        static string Cut(string text, int most) { return text.Length > most ? text.Substring(0, most) + " ..." : text; }

        void Say(string text, Color color, Font font = null)
        {
            answer.SelectionStart = answer.TextLength;
            answer.SelectionColor = color;
            answer.SelectionFont = font ?? look.Body;
            answer.AppendText(text + "\n");
        }

        void Status(string text, Color color)
        {
            status.Text = text;
            status.ForeColor = color;
        }

        void SayLater(string text)
        {
            try { BeginInvoke(new Action(() => Status(text, look.Blue))); }
            catch (InvalidOperationException) { }   // the window closed just now
        }

        bool Ask(string text) { return MessageBox.Show(this, text, Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) == DialogResult.OK; }

        void Guard(Action work)
        {
            try { work(); }
            catch (Exception e) { MessageBox.Show(this, e.Message, Title, MessageBoxButtons.OK, MessageBoxIcon.Information); }
        }
    }
}
