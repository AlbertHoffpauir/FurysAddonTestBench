// What the page shows right now: the lines that the search, the account, the month and the tick boxes leave,
// newest first. Also the same lines as plain text, for Copy what's shown and Save as text.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Threading;

namespace FurysTools
{
    sealed class ChatFilter
    {
        public string Search = "";
        public string Account;                 // null: every account
        public int Year, Month;                // year 0: all months. Not looked at while searching: a search goes through every year
        public HashSet<string> Unticked = new HashSet<string>();
        // Accounts marked to be left out after some of their lines were already in the file: the page passes those over.
        public ISet<string> LeftOut = new HashSet<string>();
    }

    sealed class ChatView
    {
        public ChatIndex.Row[] Rows = new ChatIndex.Row[0];
        public string Search = "";

        public static ChatView Build(ChatIndex index, ChatFilter f, CancellationToken stop)
        {
            List<ChatIndex.Row> rows;
            lock (index.Rows)
            {
                bool[] ticked = index.Boxes.Select(b => !f.Unticked.Contains(b.Key)).ToArray();
                int account = f.Account == null ? -1 : index.Accounts.IndexOf(f.Account);
                rows = index.Rows.Where(r => ticked[r.Box] && (account < 0 || r.Account == account) && (f.Search != "" || InMonth(r, f))).ToList();
            }
            if (f.Search != "" || f.LeftOut.Count > 0) rows = Matching(index, rows, f, stop);
            rows.Sort((a, b) => a.Time != b.Time ? b.Time.CompareTo(a.Time) : b.Id.CompareTo(a.Id));
            return new ChatView { Rows = rows.ToArray(), Search = f.Search };
        }

        static bool InMonth(ChatIndex.Row r, ChatFilter f)
        {
            DateTime local = r.Local;
            return f.Year == 0 || local.Year == f.Year && local.Month == f.Month;
        }

        // Everything a line shows counts: its label, the name and the words.
        public static string Shown(ChatLine l)
        {
            string who = ChatWords.Who(l);
            return who == "" ? ChatWords.Text(l) : who + ": " + ChatWords.Text(l);
        }

        // The lines that have the searched words, without the ones of an account that is left out.
        static List<ChatIndex.Row> Matching(ChatIndex index, List<ChatIndex.Row> rows, ChatFilter f, CancellationToken stop)
        {
            string search = f.Search;
            var found = new List<ChatIndex.Row>();
            CompareInfo compare = CultureInfo.CurrentCulture.CompareInfo;
            using (ChatIndex.Reader reader = index.Read())
            {
                foreach (ChatIndex.Row r in rows)
                {
                    if (stop.IsCancellationRequested) break;
                    ChatLine l = reader.Line(r);
                    if (ChatSync.Mentions(l, f.LeftOut)) continue;
                    string all = ChatWords.Kind(l.Kind, l.Where).Label + " " + Shown(l);
                    if (search == "" || compare.IndexOf(all, search, CompareOptions.IgnoreCase) >= 0) found.Add(r);
                }
            }
            return found;
        }

        public static string Day(DateTime day)
        {
            return day.ToString(day.Year == DateTime.Now.Year ? "dddd, MMMM d" : "dddd, MMMM d, yyyy");
        }

        // The lines as text, a heading for each day. A tell that is still hidden is left out.
        public string AsText(ChatIndex index, Func<ChatIndex.Row, bool> hidden)
        {
            var sb = new StringBuilder();
            DateTime day = DateTime.MinValue;
            using (ChatIndex.Reader reader = index.Read())
            {
                foreach (ChatIndex.Row r in Rows.Where(r => !hidden(r)))
                {
                    ChatLine l = reader.Line(r);
                    if (l.Local.Date != day) sb.Append(sb.Length > 0 ? "\r\n" : "").Append(Day(day = l.Local.Date)).Append("\r\n");
                    sb.Append(l.Local.ToString("t")).Append("  ").Append(ChatWords.Kind(l.Kind, l.Where).Label).Append("  ").Append(Shown(l)).Append("\r\n");
                }
            }
            return sb.ToString();
        }
    }
}
