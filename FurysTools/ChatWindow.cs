// The Chat and events page: search, account and month on top, the tick boxes on the left, the lines by day, and
// what is shown as text for the clipboard or a file. It only reads the combined file and looks every few seconds
// whether lines were added.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed partial class ChatWindow : Form
    {
        const int Side = 12, BarHeight = 58, BoxesWidth = 280, FootHeight = 46, LookEvery = 3000, TypingPause = 350;
        const string AllAccounts = "All accounts", NoAccount = "No account noted", AllMonths = "All months";
        const AnchorStyles TopLeft = AnchorStyles.Top | AnchorStyles.Left, TopRight = AnchorStyles.Top | AnchorStyles.Right;
        const AnchorStyles BottomLeft = AnchorStyles.Bottom | AnchorStyles.Left;

        readonly Look look = Look.For(Helper.FindAddOns());
        readonly ToolTip tip;
        readonly ChatChoices choices = ChatChoices.Read();
        readonly ChatIndex index = new ChatIndex(ChatSync.FilePath);
        readonly ChatList list;
        readonly TextBox search;
        readonly ComboBox accounts, months;
        readonly Panel boxes;
        readonly Label count, since, newest;
        readonly System.Windows.Forms.Timer keepUp = new System.Windows.Forms.Timer { Interval = LookEvery };
        readonly System.Windows.Forms.Timer typing = new System.Windows.Forms.Timer { Interval = TypingPause };
        CancellationTokenSource building = new CancellationTokenSource();
        ChatView view = new ChatView();
        ISet<string> leftOut = new HashSet<string>();
        bool filling, ticksChanged;

        public ChatWindow()
        {
            tip = look.MakeTip();
            Text = Program.Title + ": " + Chat.ToolName;
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.None;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = look.Panel;
            ForeColor = look.Text;
            Font = look.Body;
            ClientSize = new Size(1180, 760);
            MinimumSize = new Size(900, 520);

            search = Place(new TextBox { Bounds = new Rectangle(Side, 14, 420, 28), BackColor = look.Deep, ForeColor = look.Text, BorderStyle = BorderStyle.FixedSingle, AccessibleName = "Search everything" },
                TopLeft | AnchorStyles.Right, "Looks through every year for names, words, items and guilds. The account and the tick boxes still count.");
            accounts = Place(Pick(444, 180, "Account"), TopRight, "Only the lines of one account.");
            months = Place(Pick(632, 170, "Month"), TopRight, "The month to show, newest first, or all months in one list. A search goes through all of them.");
            Button copy = Place(look.MakeButton("Copy what's shown", new Rectangle(810, 12, 180, 32), look.Main), TopRight,
                "Copies exactly the lines the search and the tick boxes show. Tells that are still hidden are left out.");
            Button save = Place(look.MakeButton("Save as text", new Rectangle(998, 12, 170, 32), look.Main), TopRight,
                "Saves the same lines as a text file in your Exports folder.");
            Place(new Panel { Bounds = new Rectangle(0, BarHeight - 2, 1180, 2), BackColor = look.Violet }, TopLeft | AnchorStyles.Right, null);
            boxes = Place(new Panel { Bounds = new Rectangle(0, BarHeight, BoxesWidth, 760 - BarHeight - FootHeight), AutoScroll = true, BackColor = look.Panel },
                TopLeft | AnchorStyles.Bottom, null);
            list = Place(new ChatList(look, index) { Bounds = new Rectangle(BoxesWidth + 1, BarHeight, 1180 - BoxesWidth - 1, 760 - BarHeight - FootHeight), HideTells = choices.HideTells },
                TopLeft | AnchorStyles.Right | AnchorStyles.Bottom, null);
            Place(new Panel { Bounds = new Rectangle(BoxesWidth, BarHeight, 1, 760 - BarHeight - FootHeight), BackColor = look.Edge }, TopLeft | AnchorStyles.Bottom, null);
            Place(new Panel { Bounds = new Rectangle(0, 760 - FootHeight, 1180, 1), BackColor = look.Edge }, BottomLeft | AnchorStyles.Right, null);
            count = Foot(Side, 360);
            since = Foot(380, 230);
            newest = Foot(618, 330);
            Button folder = Place(look.MakeButton("Open the folder", new Rectangle(1018, 760 - FootHeight + 8, 150, 30), look.Normal), AnchorStyles.Bottom | AnchorStyles.Right,
                "Opens the folder with the one file: Documents\\Elder Scrolls Online\\Fury's Tools\\Chat and events.");

            search.TextChanged += (s, e) => { typing.Stop(); typing.Start(); };
            typing.Tick += (s, e) => { typing.Stop(); Guard(Refill); };
            accounts.SelectedIndexChanged += (s, e) => { if (!filling) Guard(Refill); };
            months.SelectedIndexChanged += (s, e) => { if (!filling) Guard(Refill); };
            copy.Click += (s, e) => Guard(Copy);
            save.Click += (s, e) => Guard(Save);
            folder.Click += (s, e) => Guard(() => Places.Open(Places.ChatAndEvents));
            keepUp.Tick += (s, e) => Guard(KeepUp);
            Shown += (s, e) => Guard(Open);
            FormClosed += (s, e) => Leaving();
            WindowPlace.Keep(this, "chat");   // last: the parts are placed for the usual size and follow from there
        }

        // ---- parts ----

        T Place<T>(T part, AnchorStyles anchor, string tipText) where T : Control
        {
            part.Anchor = anchor;
            if (tipText != null) tip.SetToolTip(part, Look.Wrap(tipText, 80));
            Controls.Add(part);
            return part;
        }

        ComboBox Pick(int x, int width, string name)
        {
            return new ComboBox
            {
                Bounds = new Rectangle(x, 14, width, 28), DropDownStyle = ComboBoxStyle.DropDownList, FlatStyle = FlatStyle.Flat,
                BackColor = look.Deep, ForeColor = look.Text, AccessibleName = name
            };
        }

        Label Foot(int x, int width)
        {
            return Place(look.MakeLabel("", new Rectangle(x, ClientSize.Height - FootHeight + 13, width, 22), look.Sub, look.Body), BottomLeft, null);
        }

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wide, string text);

        // The grey words in the empty search box. Windows only; elsewhere the box's tip says it.
        void SearchHint()
        {
            const int SetCueBanner = 0x1501;
            if (Environment.OSVersion.Platform == PlatformID.Win32NT) SendMessage(search.Handle, SetCueBanner, (IntPtr)1, "Search everything");
        }

        void Guard(Action work)
        {
            try { work(); }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is ExternalException)
            {
                count.Text = e.Message;
            }
        }

        // ---- opening and keeping up ----

        void Open()
        {
            SearchHint();
            if (choices.LeaveOut) leftOut = ChatSync.LeftOut();
            index.Update();
            FillPickers();
            FillBoxes();
            Refill();
            keepUp.Start();
        }

        // New lines went into the file: the page takes them in and stays where it was.
        void KeepUp()
        {
            int boxesBefore = index.Boxes.Count;
            if (!index.Update()) return;
            FillPickers();
            if (index.Boxes.Count != boxesBefore) FillBoxes();
            Refill();
        }

        void Leaving()
        {
            keepUp.Stop();
            building.Cancel();
            if (ticksChanged) choices.Save();   // the ticks are remembered for the next time
        }

        // The tick boxes that have lines to show. An account that is left out doesn't bring its guilds' names here.
        List<ChatKind> BoxesShown()
        {
            var hidden = new HashSet<int>(index.Accounts.Select((a, i) => leftOut.Contains(a) ? i : -1));
            return index.Rows.Where(r => !hidden.Contains(r.Account)).Select(r => r.Box).Distinct().Select(b => index.Boxes[b]).ToList();
        }

        // ---- account and month ----

        static void Fill(ComboBox box, List<string> names, string wanted)
        {
            if (box.Items.Cast<string>().SequenceEqual(names)) return;
            box.Items.Clear();
            box.Items.AddRange(names.ToArray());
            int at = names.IndexOf(wanted);
            if (names.Count > 0) box.SelectedIndex = Math.Max(0, at);
        }

        List<DateTime> monthList = new List<DateTime>();

        void FillPickers()
        {
            filling = true;
            var names = new List<string> { AllAccounts };
            names.AddRange(index.Accounts.Where(a => a != "" && !leftOut.Contains(a)).OrderBy(a => a, StringComparer.CurrentCultureIgnoreCase));
            if (index.Rows.Any(r => r.Account == 0)) names.Add(NoAccount);
            Fill(accounts, names, accounts.SelectedItem as string ?? AllAccounts);
            monthList = index.Rows.Select(r => r.Local).Select(d => new DateTime(d.Year, d.Month, 1)).Distinct().OrderByDescending(d => d).ToList();
            // All months comes first in the list; the page opens on the newest month.
            var monthNames = new List<string> { AllMonths };
            monthNames.AddRange(monthList.Select(MonthName));
            Fill(months, monthNames, months.SelectedItem as string ?? monthNames[Math.Min(1, monthNames.Count - 1)]);
            filling = false;
            if (index.Rows.Count == 0) return;
            DateTime first = index.Rows.Min(r => r.Local), last = index.Rows.Max(r => r.Local);
            since.Text = "One file since " + first.ToString("MMM d, yyyy");
            newest.Text = "Newest line " + (last.Date == DateTime.Today ? "today" : last.ToString(last.Year == DateTime.Now.Year ? "MMM d" : "MMM d, yyyy")) + ", " + last.ToString("t");
        }

        static string MonthName(DateTime month) { return month.ToString("MMMM yyyy"); }

        // The month the picker is on. No month: All months.
        DateTime? Month()
        {
            int at = months.SelectedIndex - 1;
            return at >= 0 && at < monthList.Count ? monthList[at] : (DateTime?)null;
        }

        // ---- what is shown ----

        ChatFilter Filter()
        {
            string account = accounts.SelectedItem as string;
            DateTime? month = Month();
            return new ChatFilter
            {
                Search = search.Text.Trim(), Account = account == null || account == AllAccounts ? null : account == NoAccount ? "" : account,
                Year = month.HasValue ? month.Value.Year : 0, Month = month.HasValue ? month.Value.Month : 0, Unticked = new HashSet<string>(choices.Unticked), LeftOut = leftOut
            };
        }

        // Picks the lines again, away from the window so typing stays smooth. Only the newest asking is shown.
        void Refill()
        {
            building.Cancel();
            building = new CancellationTokenSource();
            CancellationToken stop = building.Token;
            ChatFilter filter = Filter();
            months.Enabled = filter.Search == "";
            Task.Run(() => ChatView.Build(index, filter, stop), stop).ContinueWith(done =>
            {
                if (stop.IsCancellationRequested || IsDisposed) return;
                if (done.IsFaulted) count.Text = done.Exception.InnerException.Message;
                else Show(done.Result);
            }, TaskScheduler.FromCurrentSynchronizationContext());
        }

        void Show(ChatView next)
        {
            view = next;
            list.Empty = index.Rows.Count == 0
                ? "Nothing is in the file yet. New lines go in each time the game saves: at a logout, a /reloadui or when you quit."
                : next.Search == "" && Month().HasValue
                    ? "Nothing in " + MonthName(Month().Value) + " for what is ticked. Pick \"" + AllMonths + "\" on top to see every month in one list."
                    : "Nothing matches. Clear the search or tick more on the left.";
            list.Show(next);
            ShowCount();
        }

        void ShowCount()
        {
            int lines = view.Rows.Length, hidden = list.HiddenCount;
            count.Text = lines.ToString("N0") + (lines == 1 ? " line shown" : " lines shown") + (hidden > 0 && view.Search != "" ? ", " + hidden.ToString("N0") + " of them hidden tells" : "");
        }

        // ---- copy and save ----

        string AsText() { return view.AsText(index, list.IsHidden); }

        void Copy()
        {
            string text = AsText();
            if (text == "") return;
            Clipboard.SetText(text);
            count.Text = "Copied.";
        }

        void Save()
        {
            string text = AsText();
            if (text == "") return;
            Directory.CreateDirectory(Places.ExportsFolder);
            using (var ask = new SaveFileDialog { InitialDirectory = Places.ExportsFolder, FileName = Chat.ToolName + " " + SavedRows.Stamp + ".txt", Filter = "Text file|*.txt", OverwritePrompt = true })
            {
                if (ask.ShowDialog(this) != DialogResult.OK) return;
                Helper.WriteFile(ask.FileName, text);
                count.Text = "Saved.";
            }
        }
    }
}
