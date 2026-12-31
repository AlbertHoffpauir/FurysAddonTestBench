// The Calendar Helper's window: read sesh now, sign in for the sign-ups, and let it run by itself.
using System;
using System.Drawing;
using System.IO;
using System.Net;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class CalendarWindow : Form
    {
        const string Title = "Guild Toolset Calendar Helper";
        const int Side = 20, PageWidth = 760, Wide = PageWidth - 2 * Side;

        readonly Look look = Look.For(Helper.FindAddOns());
        readonly ToolTip tip;
        readonly CancellationTokenSource closing = new CancellationTokenSource();
        readonly Label lastRead, signIn, byItself;
        readonly Button readButton, signInButton, signOutButton, byItselfButton;
        readonly TextBox logBox;

        public CalendarWindow()
        {
            tip = look.MakeTip();
            Text = Title;
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            AutoScaleMode = AutoScaleMode.None;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            BackColor = look.Panel;
            ForeColor = look.Text;
            Font = look.Body;
            ClientSize = new Size(PageWidth, 440);

            Words(Title, Side, 10, Wide, look.Text, look.Title, 40);
            Controls.Add(new Panel { Bounds = new Rectangle(Side, 54, Wide, 2), BackColor = look.Violet });
            lastRead = Line("Last read:", 70);
            signIn = Line("Sign-ups:", 98);
            byItself = Line("By itself:", 126);
            readButton = Push("Read now", Side, 130, look.Main,
                "Reads your guilds' sesh calendars and every sign-up now. The game shows them at your next login or /reloadui.", ReadNow);
            signInButton = Push("Sign in to sesh", 158, 170, look.Normal,
                "Only needed to see who signed up. Opens the sesh website in a small window: log in with Discord, then click your guild's server. " +
                "It lasts 7 days. The sign-in stays on this PC, readable by your Windows user only.", SignIn);
            signOutButton = Push("Forget the sign-in", 336, 170, look.Normal,
                "Deletes the sesh sign-in and the sign-in window's Discord login from this PC. Sign-ups are no longer read.", SignOut);
            byItselfButton = Push("", 514, 226, look.Normal,
                "Reads sesh every 15 minutes without a window, while Fury's Tools waits by the clock.", SwitchByItself);
            logBox = new TextBox
            {
                Bounds = new Rectangle(Side, 212, Wide, 208), Multiline = true, ScrollBars = ScrollBars.Vertical, ReadOnly = true,
                BackColor = look.Deep, ForeColor = look.Sub, BorderStyle = BorderStyle.FixedSingle
            };
            Controls.Add(logBox);
            Shown += (s, e) => Guard(ShowState);
            FormClosed += (s, e) => closing.Cancel();
        }

        // ---- parts ----

        Label Words(string text, int x, int y, int width, Color color, Font font, int height = 24)
        {
            Label l = look.MakeLabel(text, new Rectangle(x, y, width, height), color, font);
            Controls.Add(l);
            return l;
        }

        Label Line(string name, int y)
        {
            Words(name, Side, y, 100, look.Blue, look.Bold);
            return Words("", Side + 100, y, Wide - 100, look.Text, look.Body);
        }

        Button Push(string text, int x, int width, ButtonLook style, string tipText, Action work)
        {
            Button b = look.MakeButton(text, new Rectangle(x, 164, width, 34), style);
            tip.SetToolTip(b, Look.Wrap(tipText, 80));
            b.Click += (s, e) => Guard(work);
            Controls.Add(b);
            return b;
        }

        void ShowState()
        {
            string events = Places.HasAddon(Calendar.Addon) ? CalendarFile.Summary(Calendar.EventsFile) : null;
            lastRead.Text = events ?? "Not yet.";
            SeshSignIn s = SeshSignIn.Read();
            bool over = s != null && s.Expires <= DateTime.UtcNow;
            signIn.Text = s == null ? "Not signed in, so only the events are read." : over ? "Your sesh sign-in has run out. Sign in again."
                : s.Expires == null ? "Signed in." : "Signed in until " + Calendar.Show(s.Expires.Value) + ".";
            signIn.ForeColor = over ? look.Warn : look.Text;
            signInButton.Text = s == null ? "Sign in to sesh" : "Sign in again";
            signOutButton.Enabled = s != null;
            bool on = Calendar.IsOn;
            byItself.Text = on ? "On. Reads sesh every 15 minutes" + (ByItself.Always ? "." : ByItself.OnceOpened + ".") : Calendar.OlderIsOn ? Calendar.Older + " does this now." : "Off. Click Read now when you want it.";
            byItselfButton.Text = on ? "Stop running by itself" : "Run by itself";
        }

        // ---- the buttons ----

        void ReadNow() { Work(() => Calendar.Read(true, SayLater)); }

        void SignIn()
        {
            Say("A sesh window opens. Log in with Discord (click Authorize), then click your guild's server. The window closes by itself.");
            Work(() =>
            {
                SeshSignIn found = SeshWindow.SignIn(closing.Token);
                if (closing.IsCancellationRequested) return;
                if (found == null)
                {
                    SayLater("No sign-in was read: the window was closed, or 5 minutes went by. Click Sign in to sesh to try again.");
                    return;
                }
                Calendar.Keep(found);
                SayLater("Signed in to sesh. Reading the sign-ups now.");
                Calendar.Read(true, SayLater);
            });
        }

        void SignOut()
        {
            string ask = "Forget the sesh sign-in on this PC?" + (Calendar.OlderSharesSignIn ? " " + Calendar.Older + " uses the same one." : "");
            if (!Ask(ask)) return;
            Work(() =>
            {
                Calendar.SignOut();
                SayLater("The sesh sign-in is gone from this PC.");
            });
        }

        void SwitchByItself()
        {
            bool on = !Calendar.IsOn;
            if (on && Calendar.OlderIsOn && !Ask(Calendar.Older + " runs every 15 minutes now. Put this one in its place?\n\n" +
                (Calendar.OlderIsFurysTools ? "To go back, open the Calendar Helper there and click Run by itself."
                    : "The older one's files stay. To go back, open its Calendar helper.cmd and pick 1."))) return;
            Calendar.RunByItself(on);
            Say(on ? "It reads sesh by itself from now on, every 15 minutes." : "It no longer runs by itself.");
            ShowState();
        }

        // Runs a longer job beside the window, one at a time.
        async void Work(Action job)
        {
            Enable(false);
            string problem = null;
            try { await Task.Run(job); }
            catch (Exception e) { problem = e.Message; }
            if (IsDisposed) return;
            Enable(true);
            Guard(ShowState);
            if (problem == null) return;
            Say(problem);
            MessageBox.Show(this, problem, Title, MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        void Enable(bool on)
        {
            foreach (Button b in new[] { readButton, signInButton, signOutButton, byItselfButton }) b.Enabled = on;
        }

        bool Ask(string text)
        {
            return MessageBox.Show(this, text, Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Question) == DialogResult.OK;
        }

        // ---- messages ----

        void Say(string text)
        {
            logBox.AppendText(DateTime.Now.ToString("HH:mm:ss") + "  " + text + "\r\n");
            ToolLog.AddTo(Calendar.LogFile, text);
        }

        void SayLater(string text)
        {
            if (closing.IsCancellationRequested) return;
            try { BeginInvoke(new Action(() => Say(text))); }
            catch (InvalidOperationException) { }   // the window closed just now
        }

        void Guard(Action work)
        {
            try { work(); }
            catch (Exception e)
            {
                Say(e.Message);
                MessageBox.Show(this, e.Message, Title, MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
        }
    }
}
