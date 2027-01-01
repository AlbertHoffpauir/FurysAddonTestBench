// The Chat and events page's tick boxes on the left: channels, guilds and events, each group with All and None,
// and All and None for everything on top. Only what the file has lines for is listed. Above them the one button
// that shows or hides every tell.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed partial class ChatWindow
    {
        const int BoxLeft = 14, BoxHeight = 26, SmallWidth = 58, SmallHeight = 26;

        void FillBoxes()
        {
            int scrolled = -boxes.AutoScrollPosition.Y, inner = BoxesWidth - SystemInformation.VerticalScrollBarWidth - BoxLeft - 6, y = 12;
            boxes.SuspendLayout();
            foreach (Control old in boxes.Controls.Cast<Control>().ToList()) old.Dispose();
            boxes.AutoScrollPosition = Point.Empty;
            y += AllTells(y, inner);
            Small("All", BoxLeft, y, inner / 2 - 3, null, true);
            Small("None", BoxLeft + inner / 2 + 3, y, inner / 2 - 3, null, false);
            y += SmallHeight + 10;
            List<ChatKind> all = BoxesShown();
            foreach (string group in ChatWords.Groups)
            {
                List<ChatKind> kinds = all.Where(b => b.Group == group).OrderBy(b => b.Box, StringComparer.CurrentCultureIgnoreCase).ToList();
                if (kinds.Count == 0) continue;
                boxes.Controls.Add(look.MakeLabel(group, new Rectangle(BoxLeft, y + 2, inner - 2 * SmallWidth - 10, 22), look.Blue, look.Bold));
                Small("All", BoxLeft + inner - 2 * SmallWidth - 4, y, SmallWidth, group, true);
                Small("None", BoxLeft + inner - SmallWidth, y, SmallWidth, group, false);
                y += SmallHeight + 6;
                foreach (ChatKind kind in kinds) y += Tick(kind, y, inner);
                y += 10;
            }
            boxes.Controls.Add(new Panel { Bounds = new Rectangle(0, y, 1, 8) });   // room under the last box
            boxes.ResumeLayout(true);
            boxes.AutoScrollPosition = new Point(0, scrolled);
        }

        // One button for every tell on the page: it shows them all, and pressed again hides them all, also the
        // ones that were clicked. Its word says what a press does. How the page opens is the choice in Settings.
        int AllTells(int y, int inner)
        {
            Button b = null;
            b = SmallButton(TellsWord, BoxLeft, y, inner, () =>
            {
                list.HideTells = !list.HideTells;
                if (list.HideTells) list.Revealed.Clear();
                b.AccessibleName = TellsWord;
                b.Invalidate();
                list.Invalidate();
                ShowCount();
            }, "Shows every hidden tell on the page at once, or hides them all again, also the ones you clicked. " +
                "Copy and Save as text take the tells that show.");
            return SmallHeight + 16;
        }

        string TellsWord { get { return list.HideTells ? "Show tells" : "Hide tells"; } }

        int Tick(ChatKind kind, int y, int width)
        {
            var box = new CheckBox
            {
                Text = kind.Box, Checked = !choices.Unticked.Contains(kind.Key), Bounds = new Rectangle(BoxLeft, y, width, BoxHeight - 2),
                ForeColor = look.Text, Font = look.Body, Tag = kind, AutoEllipsis = true
            };
            box.CheckedChanged += (s, e) =>
            {
                if (filling) return;
                Set(kind, box.Checked);
                Guard(Refill);
            };
            boxes.Controls.Add(box);
            return BoxHeight;
        }

        void Set(ChatKind kind, bool on)
        {
            if (on) choices.Unticked.Remove(kind.Key);
            else choices.Unticked.Add(kind.Key);
            ticksChanged = true;
        }

        // All or None, for one group or (group null) for everything.
        void Small(string text, int x, int y, int width, string group, bool on)
        {
            SmallButton(text, x, y, width, () =>
            {
                filling = true;
                foreach (CheckBox box in boxes.Controls.OfType<CheckBox>().Where(c => group == null || ((ChatKind)c.Tag).Group == group))
                {
                    box.Checked = on;
                    Set((ChatKind)box.Tag, on);
                }
                filling = false;
                Refill();
            }, null);
        }

        Button SmallButton(string text, int x, int y, int width, Action work, string tipText)
        {
            // The page writes the word itself: a button this small cuts its own text off and sets it too low.
            Button b = look.MakeButton("", new Rectangle(x, y, width, SmallHeight), look.Normal);
            b.AccessibleName = text;
            b.Paint += (s, e) => TextRenderer.DrawText(e.Graphics, b.AccessibleName, b.Font, b.ClientRectangle, b.ForeColor,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPadding);
            if (tipText != null) tip.SetToolTip(b, Look.Wrap(tipText, 80));
            b.Click += (s, e) => Guard(work);
            boxes.Controls.Add(b);
            return b;
        }
    }
}
