// The list of the Chat and events page: time, label, then the name and the words, wrapped to the width. A heading
// starts each day and the day of the top line stays on top. It scrolls by lines, so only what is on screen is read.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Globalization;
using System.Linq;
using System.Windows.Forms;
using FurysAddonChecker;

namespace FurysTools
{
    sealed class ChatList : Control
    {
        const int Side = 16, TimeWidth = 76, LabelWidth = 160, Gap = 8, HeadingHeight = 34, Pad = 3, TellHeight = 28, MostHits = 30, Wheel = 3;
        const string HiddenTell = "Tell hidden. Click to show it";

        sealed class Shown
        {
            public Rectangle Place;
            public ChatIndex.Row Row;
            public string Text;
        }

        public string Empty = "";          // what to say when there are no lines
        public bool HideTells;
        public readonly HashSet<int> Revealed = new HashSet<int>();   // tells the player clicked; forgotten when the window closes

        readonly Look look;
        readonly ChatIndex index;
        readonly VScrollBar bar = new VScrollBar { Dock = DockStyle.Right, LargeChange = 10 };
        readonly Dictionary<int, ChatLine> lines = new Dictionary<int, ChatLine>();
        readonly List<Shown> shown = new List<Shown>();
        readonly StringFormat wrap = new StringFormat(StringFormat.GenericTypographic) { FormatFlags = StringFormatFlags.MeasureTrailingSpaces };
        readonly StringFormat cut = new StringFormat(StringFormat.GenericTypographic) { FormatFlags = StringFormatFlags.NoWrap, Trimming = StringTrimming.EllipsisCharacter };
        ChatView view = new ChatView();
        int top;
        Point clicked;   // where the right mouse button went down

        public ChatList(Look look, ChatIndex index)
        {
            this.look = look;
            this.index = index;
            SetStyle(ControlStyles.OptimizedDoubleBuffer | ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.ResizeRedraw | ControlStyles.Selectable, true);
            BackColor = look.Panel;
            Font = look.Body;
            TabStop = true;
            AccessibleName = "Lines";
            Controls.Add(bar);
            bar.ValueChanged += (s, e) => MoveTo(bar.Value);
            var menu = new ContextMenuStrip();
            menu.Items.Add("Copy this line", null, (s, e) => CopyLine(clicked));
            ContextMenuStrip = menu;
        }

        public bool IsHidden(ChatIndex.Row row) { return HideTells && row.Tell && !Revealed.Contains(row.Id); }

        public int HiddenCount { get { return view.Rows.Count(IsHidden); } }

        // Shows other lines. When the top line is still among them it stays on top, otherwise the newest is.
        public void Show(ChatView next)
        {
            int keep = top > 0 && top < view.Rows.Length ? view.Rows[top].Id : -1;
            view = next;
            lines.Clear();
            top = keep < 0 ? 0 : Math.Max(0, Array.FindIndex(view.Rows, r => r.Id == keep));
            bar.Maximum = Math.Max(0, view.Rows.Length - 1) + bar.LargeChange - 1;
            bar.Value = top;
            Invalidate();
        }

        void MoveTo(int row)
        {
            row = Math.Max(0, Math.Min(row, view.Rows.Length - 1));
            if (row == top) return;
            top = row;
            if (bar.Value != top) bar.Value = top;
            Invalidate();
        }

        // ---- drawing ----

        ChatLine Line(ChatIndex.Reader reader, ChatIndex.Row row)
        {
            ChatLine l;
            if (lines.TryGetValue(row.Id, out l)) return l;
            if (lines.Count > 4000) lines.Clear();
            return lines[row.Id] = reader.Line(row);
        }

        int TextLeft { get { return Side + TimeWidth + Gap + LabelWidth + Gap; } }
        int TextWidth { get { return Math.Max(120, ClientSize.Width - bar.Width - Side - TextLeft); } }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;
            g.Clear(look.Panel);
            shown.Clear();
            if (view.Rows.Length == 0)
            {
                using (var dim = new SolidBrush(look.Sub)) g.DrawString(Empty, Font, dim, new RectangleF(Side, Side, ClientSize.Width - bar.Width - 2 * Side, 80), wrap);
                return;
            }
            try
            {
                using (ChatIndex.Reader reader = index.Read()) DrawLines(g, reader);
            }
            catch (System.IO.IOException) { }   // the file is being written this moment: the next look draws it
            Heading(g, view.Rows[top].Local.Date, 0);   // the day of the top line stays on top
        }

        void DrawLines(Graphics g, ChatIndex.Reader reader)
        {
            int y = HeadingHeight;
            DateTime day = view.Rows[top].Local.Date;
            for (int i = top; i < view.Rows.Length && y < ClientSize.Height; i++)
            {
                ChatIndex.Row row = view.Rows[i];
                if (row.Local.Date != day) y += Heading(g, day = row.Local.Date, y);
                y += Draw(g, row, Line(reader, row), y);
            }
        }

        int Heading(Graphics g, DateTime day, int y)
        {
            int width = ClientSize.Width - bar.Width;
            using (var back = new SolidBrush(look.Panel)) g.FillRectangle(back, 0, y, width, HeadingHeight);
            using (var ink = new SolidBrush(look.Blue)) g.DrawString(ChatView.Day(day), look.Bold, ink, Side, y + 8, cut);
            using (var edge = new Pen(look.Edge)) g.DrawLine(edge, Side, y + HeadingHeight - 4, width - Side, y + HeadingHeight - 4);
            return HeadingHeight;
        }

        // One line. The height it took.
        int Draw(Graphics g, ChatIndex.Row row, ChatLine line, int y)
        {
            ChatKind kind = ChatWords.Kind(line.Kind, line.Where);
            bool hidden = IsHidden(row);
            string who = ChatWords.Who(line), text = hidden ? HiddenTell : ChatView.Shown(line);
            int lineHeight = Font.Height, textHeight = hidden ? TellHeight : Math.Max(lineHeight, (int)Math.Ceiling(g.MeasureString(text, Font, TextWidth, wrap).Height));
            int height = textHeight + 2 * Pad, width = ClientSize.Width - bar.Width;
            var place = new Rectangle(TextLeft, y + Pad, TextWidth, textHeight);
            Color back = kind.Event ? look.Stripe : look.Panel;
            if (kind.Event) using (var shade = new SolidBrush(back)) g.FillRectangle(shade, Side - 6, y + 1, width - 2 * Side + 12, height - 2);
            using (var dim = new SolidBrush(look.Sub)) g.DrawString(line.Local.ToString("t"), Font, dim, new RectangleF(Side, y + Pad, TimeWidth, lineHeight), cut);
            using (var ink = new SolidBrush(kind.Color)) g.DrawString(kind.Label, Font, ink, new RectangleF(Side + TimeWidth + Gap, y + Pad, LabelWidth, lineHeight), cut);
            if (hidden) DrawHidden(g, place);
            else DrawWords(g, text, who == "" ? 0 : who.Length + 1, kind.Color, back, place);
            shown.Add(new Shown { Place = new Rectangle(0, y, width, height), Row = row, Text = hidden ? null : line.Local.ToString("t") + "  " + kind.Label + "  " + text });
            return height + (kind.Event ? 2 : 0);
        }

        void DrawHidden(Graphics g, Rectangle place)
        {
            int width = (int)g.MeasureString(HiddenTell, Font, 1000, cut).Width + 24;
            var box = new Rectangle(place.Left, place.Top, width, TellHeight - 2);
            using (var edge = new Pen(ChatWords.TellEdge) { DashStyle = DashStyle.Dash }) g.DrawRectangle(edge, box);
            using (var ink = new SolidBrush(ChatWords.Tell)) g.DrawString(HiddenTell, Font, ink, box.Left + 12, box.Top + (box.Height - Font.Height) / 2, cut);
        }

        // The words, the name in its label's color, and what the search found marked.
        void DrawWords(Graphics g, string text, int nameLength, Color nameColor, Color back, Rectangle place)
        {
            using (var ink = new SolidBrush(look.Text)) g.DrawString(text, Font, ink, place, wrap);
            if (nameLength > 0) Over(g, text, new[] { new CharacterRange(0, nameLength) }, back, nameColor, place);
            CharacterRange[] hits = Hits(text).ToArray();
            if (hits.Length > 0) Over(g, text, hits, ChatWords.Happened, look.Deep, place);
        }

        IEnumerable<CharacterRange> Hits(string text)
        {
            string search = view.Search;
            if (search == "") yield break;
            CompareInfo compare = CultureInfo.CurrentCulture.CompareInfo;
            int at = 0, found = 0;
            while (found++ < MostHits && at < text.Length && (at = compare.IndexOf(text, search, at, CompareOptions.IgnoreCase)) >= 0)
            {
                yield return new CharacterRange(at, search.Length);
                at += search.Length;
            }
        }

        // Draws parts of a text again on another background, in another color.
        void Over(Graphics g, string text, CharacterRange[] parts, Color back, Color ink, Rectangle place)
        {
            wrap.SetMeasurableCharacterRanges(parts);
            Region[] regions = g.MeasureCharacterRanges(text, Font, place, wrap);
            using (var fill = new SolidBrush(back))
            using (var pen = new SolidBrush(ink))
            {
                foreach (Region region in regions)
                {
                    g.SetClip(region, CombineMode.Replace);
                    g.FillRegion(fill, region);
                    g.DrawString(text, Font, pen, place, wrap);
                    region.Dispose();
                }
            }
            g.ResetClip();
        }

        // ---- mouse and keys ----

        Shown At(Point p) { return shown.FirstOrDefault(s => s.Place.Contains(p)); }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            Focus();
            clicked = e.Location;
            Shown hit = At(e.Location);
            if (e.Button == MouseButtons.Left && hit != null && hit.Text == null && e.X >= TextLeft)
            {
                Revealed.Add(hit.Row.Id);
                lines.Remove(hit.Row.Id);
                Invalidate();
            }
            base.OnMouseDown(e);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            Shown hit = At(e.Location);
            Cursor = hit != null && hit.Text == null && e.X >= TextLeft ? Cursors.Hand : Cursors.Default;
            base.OnMouseMove(e);
        }

        protected override void OnMouseWheel(MouseEventArgs e)
        {
            MoveTo(top - Math.Sign(e.Delta) * Wheel);
            base.OnMouseWheel(e);
        }

        void CopyLine(Point p)
        {
            Shown hit = At(p);
            if (hit != null && hit.Text != null) Clipboard.SetText(hit.Text);
        }

        protected override bool IsInputKey(Keys key)
        {
            return key == Keys.Up || key == Keys.Down || key == Keys.PageUp || key == Keys.PageDown || key == Keys.Home || key == Keys.End || base.IsInputKey(key);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            int page = Math.Max(1, shown.Count - 1);
            switch (e.KeyCode)
            {
                case Keys.Up: MoveTo(top - 1); break;
                case Keys.Down: MoveTo(top + 1); break;
                case Keys.PageUp: MoveTo(top - page); break;
                case Keys.PageDown: MoveTo(top + page); break;
                case Keys.Home: MoveTo(0); break;
                case Keys.End: MoveTo(view.Rows.Length - 1); break;
            }
            base.OnKeyDown(e);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                wrap.Dispose();
                cut.Dispose();
            }
            base.Dispose(disposing);
        }
    }
}
