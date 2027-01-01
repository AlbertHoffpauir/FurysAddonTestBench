// The choices for Chat and events: what goes in the file, hidden tells, the weekly copy. The first Turn on shows it,
// so nothing is read before the player has seen what will be.
using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class ChatSettingsWindow : Form
    {
        const int Side = 20, PageWidth = 640, Wide = PageWidth - 2 * Side, Indent = 22;

        readonly Look look = Look.For(Helper.FindAddOns());
        readonly ChatChoices choices = ChatChoices.Read();
        readonly CheckBox oldLog, oldAddon, leaveOut, hideTells, weeklyCopy;
        int top = 66;

        public ChatSettingsWindow() : this(false) { }

        public ChatSettingsWindow(bool turningOn)
        {
            Text = Chat.ToolName + ": settings";
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.None;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            MinimizeBox = false;
            BackColor = look.Panel;
            ForeColor = look.Text;
            Font = look.Body;

            Controls.Add(look.MakeLabel(Chat.ToolName, new Rectangle(Side, 10, Wide, 40), look.Text, look.Title));
            Controls.Add(new Panel { Bounds = new Rectangle(Side, 54, Wide, 2), BackColor = look.Violet });
            Controls.Add(look.MakeLabel("Chat comes from the game's own chat log. Loot, runs and whose chat it was come from Quality of Life, when Keep a chat log is on there.",
                new Rectangle(Side, top, Wide, 40), look.Sub, look.Body));
            top += 44;
            Heading("What goes in the file");
            oldLog = Tick("Bring in the game's old chat log", choices.OldLog, OldLogLine());
            bool history = ChatSync.Servers.Any(s => File.Exists(ChatSync.OldAddonFile(s)));
            oldAddon = Tick("Bring in the history my old chat addon saved", choices.OldAddon && history, history
                ? "Yours is " + OldAddon.Name + ". Read once, it fills in guild names for the days it still has."
                : "No history of an older chat addon was found on this PC.");
            oldAddon.Enabled = history;
            leaveOut = Tick("Leave out accounts marked in Quality of Life", choices.LeaveOut,
                "Their chat never reaches the file. Turning this off doesn't bring back what was left out.");
            Heading("On the page");
            hideTells = Tick("Hide tells until I click them", choices.HideTells, "For when you stream or share your screen. Search says only how many tells match.");
            Heading("Backup");
            weeklyCopy = Tick("Keep a copy each week", choices.WeeklyCopy, "The newest four, in the Backups folder.");
            top += 12;
            Button ok = look.MakeButton(turningOn ? "Turn on" : "Save", new Rectangle(PageWidth - Side - 250, top, 120, 34), look.Main);
            Button cancel = look.MakeButton("Cancel", new Rectangle(PageWidth - Side - 120, top, 120, 34), look.Normal);
            ok.Click += (s, e) => Save();
            cancel.Click += (s, e) => Close();
            Controls.Add(ok);
            Controls.Add(cancel);
            AcceptButton = ok;
            CancelButton = cancel;
            DialogResult = DialogResult.Cancel;
            ClientSize = new Size(PageWidth, top + 34 + Side);
        }

        static string OldLogLine()
        {
            DateTime? first = ChatSync.Servers.Select(ChatSync.LogFile).Select(GameLog.FirstDay).Where(d => d != null).OrderBy(d => d).FirstOrDefault();
            return first == null ? "The game has no chat log on this PC yet. Quality of Life turns it on with Keep a chat log."
                : "Yours starts " + first.Value.ToString("MMMM d, yyyy") + ". Those lines have guild numbers, no guild names.";
        }

        void Heading(string text)
        {
            top += 8;
            Controls.Add(look.MakeLabel(text, new Rectangle(Side, top, Wide, 24), look.Blue, look.Bold));
            top += 28;
        }

        CheckBox Tick(string text, bool on, string about)
        {
            var box = new CheckBox { Text = text, Checked = on, Bounds = new Rectangle(Side, top, Wide, 24), ForeColor = look.Text, Font = look.Body };
            Controls.Add(box);
            Controls.Add(look.MakeLabel(about, new Rectangle(Side + Indent, top + 24, Wide - Indent, 22), look.Sub, look.Body));
            top += 54;
            return box;
        }

        void Save()
        {
            choices.OldLog = oldLog.Checked;
            if (oldAddon.Enabled) choices.OldAddon = oldAddon.Checked;
            choices.LeaveOut = leaveOut.Checked;
            choices.HideTells = hideTells.Checked;
            choices.WeeklyCopy = weeklyCopy.Checked;
            choices.Save();
            DialogResult = DialogResult.OK;
            Close();
        }
    }
}
