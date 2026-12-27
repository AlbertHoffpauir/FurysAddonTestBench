// Account Sync: copies one account's addon settings and the game's window positions to your other accounts on this
// PC. It shows what will change first, backs up before it writes, and can put any backup back. It never goes online.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class SyncWindow : Form
    {
        public const string LogFile = "account-sync-log.txt";
        const string Title = "Fury's Account Sync";
        const int Side = 20, PageWidth = 1000, PageHeight = 780;

        // On the very first start only these well-known addons are ticked. More can be ticked a few at a time.
        const string Starters = "BanditsUserInterface FancyActionBar+ CombatMetrics HodorReflexes CrutchAlerts RaidNotifier " +
            "PerfectPixel AdvancedFilters AutoCategory OdySupportIcons CombatMetronome PersonalAssistant PersonalAssistantBanking " +
            "PersonalAssistantConsume PersonalAssistantIntegration PersonalAssistantJunk PersonalAssistantLoot " +
            "PersonalAssistantRepair PersonalAssistantWorker";

        const string HowTo =
            "1. Play on your main account until everything looks right, then close the game completely.\n" +
            "2. 'Copy from' at the top is your main account. Its addon settings are never changed. The 'Chat, meters, quest " +
            "tracker, HUD' box, if ticked, also sets the main account's other characters.\n" +
            "3. Tick the accounts to copy to, on the left.\n" +
            "4. Look over the addon list. On the first start only a small set of well-known addons is ticked. Tick more a few " +
            "at a time and check them in game. White rows are settings and are copied. Grey rows are data (inventories, history " +
            "and the like) and are never copied. Yellow rows are addons this tool doesn't know: tick one only if you know it " +
            "holds settings.\n" +
            "5. Press Preview. It shows what would change. Nothing is written.\n\n" +
            "WARNING: copying addon settings can break an addon. Some addons keep things that belong to one account or one " +
            "character in with their settings. Untick anything you are unsure about, check your addons in game afterwards, and " +
            "use 'Restore a backup...' if one misbehaves.\n\n" +
            "6. Press Apply. The whole SavedVariables folder is backed up first.\n" +
            "7. Log in on each account.\n\n" +
            "To undo, press 'Restore a backup...' and pick the backup from before.\n\n" +
            "Game settings, keybinds and chat colors are copied in game, by the Fury's Account Sync addon (/fas).";

        readonly Look look = Look.For(Helper.FindAddOns());
        readonly ToolTip tip;
        readonly Timer gameTimer = new Timer { Interval = 3000 };
        readonly List<GameServer> servers = GameServer.Find();
        GameServer server;
        SyncFolder folder;
        SyncChoices choices;
        List<FileChange> plan;     // what Apply will write; null until Preview has run
        bool loading;

        Label gameLabel;
        ComboBox mainBox, characterBox, serverBox;
        CheckedListBox others;
        CheckBox layoutBox;
        ListView addons;
        TextBox logBox;

        public SyncWindow()
        {
            tip = look.MakeTip();
            BuildWindow();
            gameTimer.Tick += (s, e) => ShowGame();
            Shown += (s, e) => Guard(Open);
            FormClosed += (s, e) => gameTimer.Dispose();
        }

        // ---- the window ----

        T Place<T>(T part, string tipText = null) where T : Control
        {
            if (tipText != null) tip.SetToolTip(part, Look.Wrap(tipText, 80));
            Controls.Add(part);
            return part;
        }

        Label Words(string text, int x, int y, int width, Color color, Font font = null, int height = 24)
        {
            return Place(look.MakeLabel(text, new Rectangle(x, y, width, height), color, font ?? look.Body));
        }

        Button Push(string text, int x, int y, int width, string tipText, Action work, ButtonLook style = null)
        {
            Button b = Place(look.MakeButton(text, new Rectangle(x, y, width, 34), style ?? look.Normal), tipText);
            b.Click += (s, e) => Guard(work);
            return b;
        }

        ComboBox Pick(int x, int y, int width, string tipText)
        {
            return Place(new ComboBox
            {
                Bounds = new Rectangle(x, y, width, 26), DropDownStyle = ComboBoxStyle.DropDownList, FlatStyle = FlatStyle.Flat,
                BackColor = look.Deep, ForeColor = look.Text
            }, tipText);
        }

        void BuildWindow()
        {
            Text = Title;
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.None;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            BackColor = look.Panel;
            ForeColor = look.Text;
            Font = look.Body;
            ClientSize = new Size(PageWidth, PageHeight);
            // A screen shorter than the window (a 1366 x 768 laptop): the window takes the screen's height and scrolls.
            int screen = Screen.PrimaryScreen.WorkingArea.Height;
            if (Height > screen)
            {
                AutoScroll = true;
                ClientSize = new Size(PageWidth + SystemInformation.VerticalScrollBarWidth, screen - 40);
            }
            Words(Title, Side, 10, 480, look.Text, look.Title, 40);
            Place(new Panel { Bounds = new Rectangle(Side, 54, 960, 2), BackColor = look.Violet });
            gameLabel = Words("", 560, 20, 420, look.Sub, look.Bold);
            gameLabel.TextAlign = ContentAlignment.MiddleRight;
            BuildAccounts();
            BuildAddons();
            BuildButtons();
        }

        void BuildAccounts()
        {
            Words("Copy from (your main account):", Side, 70, 230, look.Sub);
            mainBox = Pick(250, 67, 220, "The account the others should look like. Its addon settings are never changed.");
            mainBox.SelectedIndexChanged += (s, e) => Changed(FillOthers);
            if (servers.Count > 1)
            {
                Words("Server:", 500, 70, 60, look.Sub);
                serverBox = Pick(560, 67, 70, "The megaserver whose saved files this window works on. Each server has its own accounts, backups and remembered choices.");
                serverBox.Items.AddRange(servers.Select(s => (object)s.Name).ToArray());
                serverBox.SelectedIndex = 0;
                serverBox.SelectedIndexChanged += (s, e) => Guard(() => UseServer(servers[serverBox.SelectedIndex]));
            }
            Words("Copy to these accounts:", Side, 108, 260, look.Blue, look.Bold);
            others = Place(look.MakeTickList(new Rectangle(Side, 134, 260, 212)),
                "Tick the accounts that should copy the main. Accounts that have never logged in with an addon still get its settings.");
            others.ItemCheck += (s, e) => Changed(null);
            Push("Tick all", Side, 352, 126, "Ticks every account in the list above.", () => TickOthers(true));
            Push("Tick none", 154, 352, 126, "Unticks every account in the list above.", () => TickOthers(false));

            Words("Base game:", Side, 400, 260, look.Blue, look.Bold);
            layoutBox = Place(new CheckBox { Text = "Chat, meters, quest tracker, HUD", Bounds = new Rectangle(Side, 426, 260, 24), ForeColor = look.Text },
                "Copies the place and size of the chat window, and the place of the quest tracker and the frame rate and ping meters, " +
                "from one of your main's characters to every character on the ticked accounts and to the main account's other characters. " +
                "Also copies where the HUD windows sit that the main moved in the game's own HUD editor (kept once per account).");
            layoutBox.CheckedChanged += (s, e) => Changed(null);
            Words("from this character:", 38, 454, 240, look.Sub);
            characterBox = Pick(38, 478, 242, "The main's character whose chat window, meters and quest tracker positions the others get, the main " +
                "account's other characters included. HUD positions come from the main account whichever character you pick.");
            characterBox.FormattingEnabled = true;
            characterBox.Format += (s, e) => e.Value = SavedFile.Shown((string)e.ListItem);
            characterBox.SelectedIndexChanged += (s, e) => Changed(null);
            Words("Game settings, keybinds and chat colors are copied in game by the Fury's Account Sync addon. Graphics and sound are " +
                "already shared by every account on this PC.", Side, 516, 260, look.Muted, null, 100);
        }

        void BuildAddons()
        {
            Words("Addons:", 300, 108, 70, look.Blue, look.Bold);
            Words("Warning: copying addon settings can break an addon. Tick with care and keep the backup.", 372, 108, 608, look.Bad, look.Bold);
            addons = Place(new ListView
            {
                Bounds = new Rectangle(300, 134, 680, 440), View = View.Details, CheckBoxes = true, FullRowSelect = true, HideSelection = false,
                BackColor = look.Deep, ForeColor = look.Text, BorderStyle = BorderStyle.FixedSingle
            }, "Ticked addons copy their settings from the main. Data (inventories, knowledge, guild history and the like) is never copied.");
            addons.Columns.Add("Saved file", 220);
            addons.Columns.Add("What happens", 336);
            addons.Columns.Add("Will change", 100);
            addons.ItemCheck += (s, e) =>
            {
                if (loading) return;
                if (!FileOf(addons.Items[e.Index]).CanTick) e.NewValue = CheckState.Unchecked;
                else ForgetPlan();
            };
            Push("Tick all settings", 300, 582, 160, "Ticks every addon whose settings can be copied.", () => TickAddons(f => f.IsSettings, true));
            Push("Tick none", 468, 582, 110, "Unticks every addon.", () => TickAddons(f => true, false));
            Push("Restore the selected addon from a backup...", 586, 582, 394,
                "Click an addon in the list so its row is highlighted, then press this. It puts only that addon's saved file back from a " +
                "backup you pick. Every other addon stays as it is.", RestoreOne);
        }

        void BuildButtons()
        {
            Push("Preview", Side, 630, 140, "Works out exactly what would change. Nothing is written.", Preview);
            Push("Apply", 168, 630, 140, "Backs up the whole SavedVariables folder, then writes the changes shown in the preview. Press Preview first.",
                Apply, look.Main);
            Push("Restore a backup...", 316, 630, 190, "Puts every saved file back the way it was in a backup. Your current files are backed up first.", RestoreAll);
            Push("Open backups folder", 514, 630, 190, "Opens the folder that holds the backups.", OpenBackups);
            Push("How it works", 712, 630, 268, "Shows the steps in order: pick the main, tick accounts, Preview, Apply.", ShowHowTo);
            logBox = Place(new TextBox
            {
                Bounds = new Rectangle(Side, 674, 960, 94), Multiline = true, ScrollBars = ScrollBars.Vertical, ReadOnly = true,
                BackColor = look.Deep, ForeColor = look.Sub, BorderStyle = BorderStyle.FixedSingle
            });
        }

        // ---- reading the folder ----

        void Open()
        {
            if (servers.Count == 0)
            {
                Info("There are no saved addon files on this PC yet. Start the game once, log in, close it and try again.");
                Close();
                return;
            }
            ShowGame();
            gameTimer.Start();
            UseServer(servers[0]);
            Say("Tick the accounts to copy to and the addons to copy, then press Preview.");
            if (choices == null) ShowHowTo();
        }

        void UseServer(GameServer picked)
        {
            server = picked;
            choices = SyncChoices.Read(server.ChoicesFile);
            Load();
        }

        // Fills the whole window from the files as they are now and the remembered choices.
        new void Load()
        {
            Busy(() =>
            {
                ForgetPlan();
                folder = SyncFolder.Read(server.SavedVariables);
                loading = true;
                try
                {
                    Fill(mainBox, folder.Accounts, choices == null || choices.Main == null ? folder.MainFromAddon() : choices.Main);
                    FillOthers();
                    layoutBox.Checked = choices != null && choices.Layout;
                    FillAddons();
                }
                finally { loading = false; }
            });
            Say("Found " + folder.Files.Count + " saved files and " + folder.Accounts.Count + " accounts.");
        }

        static void Fill(ComboBox box, List<string> names, string wanted)
        {
            box.Items.Clear();
            box.Items.AddRange(names.Cast<object>().ToArray());
            if (names.Count > 0) box.SelectedIndex = Math.Max(0, names.IndexOf(wanted ?? ""));
        }

        string Main { get { return mainBox.SelectedItem as string; } }

        void FillOthers()
        {
            others.Items.Clear();
            foreach (string a in folder.Accounts.Where(a => a != Main)) others.Items.Add(a, choices != null && choices.Others.Contains(a));
            Fill(characterBox, Main == null ? new List<string>() : folder.Characters(Main), choices == null ? null : choices.LayoutFrom);
        }

        void FillAddons()
        {
            addons.BeginUpdate();
            addons.Items.Clear();
            foreach (SyncFile f in folder.Files)
            {
                addons.Items.Add(new ListViewItem(new[] { f.Name, f.KindText, "" })
                {
                    Tag = f, Checked = StartsTicked(f), BackColor = addons.Items.Count % 2 == 1 ? look.Stripe : look.Deep,
                    ForeColor = f.IsSettings ? look.Text : f.CanTick ? look.Warn : look.Muted
                });
            }
            addons.EndUpdate();
        }

        bool StartsTicked(SyncFile f)
        {
            if (f.Kind == FileKind.Unknown) return choices != null && choices.TickedUnknown.Contains(f.Name);
            if (!f.IsSettings) return false;
            return choices == null ? Starters.Split(' ').Contains(Path.GetFileNameWithoutExtension(f.Name)) : !choices.Unticked.Contains(f.Name);
        }

        static SyncFile FileOf(ListViewItem row) { return (SyncFile)row.Tag; }

        IEnumerable<ListViewItem> Rows { get { return addons.Items.Cast<ListViewItem>(); } }

        void TickOthers(bool on) { for (int i = 0; i < others.Items.Count; i++) others.SetItemChecked(i, on); }

        void TickAddons(Func<SyncFile, bool> which, bool on)
        {
            foreach (ListViewItem row in Rows.Where(r => which(FileOf(r)))) row.Checked = on;
        }

        // Any change to what is picked needs a new preview.
        void Changed(Action also)
        {
            if (loading) return;
            Guard(() =>
            {
                if (also != null) also();
                ForgetPlan();
            });
        }

        void ForgetPlan()
        {
            if (plan == null) return;
            plan = null;
            foreach (ListViewItem row in Rows) row.SubItems[2].Text = "";
        }

        void SaveChoices()
        {
            choices = new SyncChoices
            {
                Main = Main, Layout = layoutBox.Checked, LayoutFrom = characterBox.SelectedItem as string,
                Others = others.CheckedItems.Cast<string>().ToList(),
                Unticked = Rows.Where(r => FileOf(r).IsSettings && !r.Checked).Select(r => r.Text).ToList(),
                TickedUnknown = Rows.Where(r => FileOf(r).Kind == FileKind.Unknown && r.Checked).Select(r => r.Text).ToList()
            };
            choices.Save(server.ChoicesFile);
        }

        // ---- Preview and Apply ----

        void Preview()
        {
            var order = new SyncOrder
            {
                Main = Main, Others = others.CheckedItems.Cast<string>().ToList(), Files = addons.CheckedItems.Cast<ListViewItem>().Select(r => r.Text).ToList(),
                LayoutFrom = layoutBox.Checked ? characterBox.SelectedItem as string : null
            };
            if (order.Main == null) throw new ToolProblem("There is no account to copy from yet. Log in once with your main account.");
            if (order.Others.Count == 0) throw new ToolProblem("Tick at least one account under 'Copy to these accounts' first.");
            if (order.Files.Count == 0 && order.LayoutFrom == null) throw new ToolProblem("Tick at least one addon, or the chat, meters, quest tracker and HUD box.");
            // The folder is read again, so the preview matches the files as they are right now.
            Busy(() =>
            {
                ForgetPlan();
                folder = SyncFolder.Read(server.SavedVariables);
                plan = SyncPlan.Make(folder, order);
            });
            SaveChoices();
            foreach (ListViewItem row in Rows)
            {
                FileChange c = plan.FirstOrDefault(p => p.Name == row.Text);
                row.SubItems[2].Text = c != null ? Count(c.Notes.Count, "change") : row.Checked ? "matches" : "";
            }
            if (plan.Count == 0)
            {
                plan = null;
                Tell("Everything you ticked already matches " + order.Main + ". There is nothing to copy.");
                return;
            }
            ShowPreview(order);
        }

        void ShowPreview(SyncOrder order)
        {
            Say("Preview: " + Count(plan.Count, "file") + " would change for " + string.Join(", ", order.Others) + ":");
            foreach (FileChange c in plan) Say("   " + c.Name + ": " + SavedFile.Shown(Shorten(c.Notes, 12, "; ")));
            Info(Count(plan.Count, "saved file") + " would change for " + Count(order.Others.Count, "account") + ".\n\n" +
                "Nothing has been changed yet. Press Apply to copy, with a backup first.\n\n" +
                Shorten(plan.Select(c => "    " + c.Name + ": " + Count(c.Notes.Count, "change")).ToList(), 18, "\n") +
                "\n\nThe Will change column shows every file, and the box at the bottom lists the details.");
        }

        static string Count(int n, string what) { return n + " " + what + (n == 1 ? "" : "s"); }

        static string Shorten(List<string> all, int most, string between)
        {
            return string.Join(between, all.Take(most)) + (all.Count > most ? between + "and " + (all.Count - most) + " more" : "");
        }

        void Apply()
        {
            if (plan == null)
            {
                throw new ToolProblem("Press Preview first. It works out what would change, and Apply then writes exactly that. " +
                    "Ticking or unticking anything after a preview needs a new preview.");
            }
            NeedGameClosed();
            if (!Ask("Change " + Count(plan.Count, "saved file") + " for " + string.Join(", ", choices.Others) + "?\n\n" +
                "WARNING: copying addon settings can break an addon. Check your addons in game afterwards.\n\n" +
                "The whole SavedVariables folder is backed up first, and Restore a backup puts it back.")) return;
            NeedGameClosed();   // it may have been started while the question was open
            string backup = null;
            try { Busy(() => backup = SyncWork.Apply(server, plan, Say)); }
            finally { ForgetPlan(); }
            Tell("Done. Log in on each account to see it.\n\nBackup: " + Path.GetFileName(backup));
            Load();
        }

        // ---- backups ----

        void RestoreAll()
        {
            string zip = PickBackup("Pick the backup to put back");
            if (zip == null || !Ask("Put every saved file back the way it was in:\n" + Path.GetFileName(zip) +
                "\n\nYour files as they are now are backed up first.")) return;
            Restore(zip, null);
            Tell("Restored " + Path.GetFileName(zip) + ".");
            Load();
        }

        void RestoreOne()
        {
            if (addons.SelectedItems.Count == 0) throw new ToolProblem("Click the addon in the list first, so its row is highlighted. Then press this button again.");
            string name = addons.SelectedItems[0].Text, zip = PickBackup("Pick the backup to take " + name + " from");
            if (zip == null || !Ask("Put " + name + " back the way it was in:\n" + Path.GetFileName(zip) + "\n\nThis is that addon's whole saved " +
                "file, for every account, settings and data. Anything it saved after that backup is lost. Every other addon stays as it is. " +
                "Your files as they are now are backed up first.")) return;
            if (Restore(zip, name) == 0) throw new ToolProblem("That backup doesn't hold " + name + ". Nothing was changed.");
            Tell(name + " is back the way it was in that backup. Untick it before the next Apply if it should stay that way.");
            Load();
        }

        string PickBackup(string title)
        {
            NeedGameClosed();
            if (!SyncBackup.Any(server)) throw new ToolProblem("There are no backups yet. A backup is made every time you press Apply.");
            using (var dlg = new OpenFileDialog { InitialDirectory = server.Backups, Filter = "Backups (*.zip)|*.zip", Title = title })
            {
                return dlg.ShowDialog(this) == DialogResult.OK ? dlg.FileName : null;
            }
        }

        // The files as they are now are backed up first, and put back if the picked backup turns out to be broken.
        int Restore(string zip, string only)
        {
            NeedGameClosed();
            int count = 0;
            Busy(() =>
            {
                ForgetPlan();
                string now = SyncBackup.Make(server, " before restore");
                Say("Backed up the current files to " + now);
                try { count = SyncBackup.Restore(server, zip, only); }
                catch (Exception e)
                {
                    Say("That backup couldn't be put back: " + e.Message + " Putting your files back the way they were.");
                    SyncBackup.Restore(server, now);
                    throw new ToolProblem("That backup couldn't be put back, so nothing was changed. " + e.Message);
                }
            });
            return count;
        }

        void OpenBackups()
        {
            Directory.CreateDirectory(server.Backups);
            Places.Open(server.Backups);
        }

        // ---- the game, messages, log ----

        bool ShowGame()
        {
            bool running = SyncWork.GameRunning;
            gameLabel.Text = running ? "The game is running: close it before applying" : "Game closed: ready";
            gameLabel.ForeColor = running ? look.Bad : look.Blue;
            return running;
        }

        // The game writes its saved files when it closes, so anything changed before that would be lost.
        void NeedGameClosed()
        {
            if (ShowGame()) throw new ToolProblem("The game is running. Close it completely first, then try again.");
        }

        // This log names accounts, so it is a file of its own and never part of Copy details for help.
        void Say(string text)
        {
            logBox.AppendText(DateTime.Now.ToString("HH:mm:ss") + "  " + text + "\r\n");
            ToolLog.AddTo(LogFile, text);
        }

        void Info(string text) { MessageBox.Show(this, text, Title, MessageBoxButtons.OK, MessageBoxIcon.Information); }

        void Tell(string text)
        {
            Say(text.Replace("\n\n", " "));
            Info(text);
        }

        bool Ask(string text)
        {
            return MessageBox.Show(this, text, Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Warning) == DialogResult.OK;
        }

        void ShowHowTo() { Info(HowTo); }

        void Busy(Action work)
        {
            Cursor = Cursors.WaitCursor;
            try { work(); }
            finally { Cursor = Cursors.Default; }
        }

        void Guard(Action work)
        {
            try { work(); }
            catch (ToolProblem e) { Tell(e.Message); }
            catch (Exception e) { Tell("Something went wrong: " + e.Message); }
        }
    }
}
