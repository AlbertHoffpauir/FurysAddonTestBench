// The combined file as the page knows it: for every line its time, its place in the file, its account and its tick
// box. The words stay in the file until a line is shown or searched, so a file of many years opens quickly.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace FurysTools
{
    sealed class ChatIndex
    {
        public struct Row
        {
            public long Time, At;          // seconds since 1970 UTC, and where the line starts in the file
            public int Length, Id;         // the line's bytes, and its number in the file
            public short Offset;           // minutes the PC's clock was ahead of UTC
            public ushort Box, Account;    // places in Boxes and Accounts
            public bool Tell;

            public DateTime Local { get { return ChatLine.Clock(Time, Offset); } }
        }

        public readonly List<Row> Rows = new List<Row>();
        public readonly List<ChatKind> Boxes = new List<ChatKind>();            // every tick box the file has lines for
        public readonly List<string> Accounts = new List<string> { "" };
        readonly Dictionary<string, ushort> boxOf = new Dictionary<string, ushort>(), accountOf = new Dictionary<string, ushort> { { "", 0 } };
        readonly Dictionary<string, ushort> kindBox = new Dictionary<string, ushort>();
        readonly string path;
        long readTo;

        public ChatIndex(string path) { this.path = path; }

        public static FileStream Open(string path) { return new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 16); }

        public static long NewestTime(string path)
        {
            var index = new ChatIndex(path);
            index.Update();
            return index.Rows.Count == 0 ? 0 : index.Rows.Max(r => r.Time);
        }

        // Takes in what was added to the file since the last time. True when there was something.
        public bool Update()
        {
            if (!File.Exists(path)) return false;
            int before = Rows.Count;
            using (FileStream file = Open(path))
            {
                if (file.Length <= readTo) return false;
                file.Position = readTo;
                var buffer = new byte[1 << 20];
                int kept = 0, n;
                while ((n = file.Read(buffer, kept, buffer.Length - kept)) > 0)
                {
                    int end = kept + n, start = 0;
                    for (int i = kept; i < end; i++)
                    {
                        if (buffer[i] != (byte)'\n') continue;
                        Add(buffer, start, i - start, readTo + start);
                        start = i + 1;
                    }
                    readTo += start;
                    kept = end - start;   // a line that isn't finished yet waits
                    Buffer.BlockCopy(buffer, start, buffer, 0, kept);
                    if (kept == buffer.Length) Array.Resize(ref buffer, buffer.Length * 2);
                }
            }
            return Rows.Count > before;
        }

        void Add(byte[] buffer, int start, int length, long at)
        {
            int tabs = 0, end = start;
            while (end < start + length && tabs < 4) if (buffer[end++] == (byte)ChatLine.Tab) tabs++;
            if (tabs < 4) return;   // a remark
            string[] p = Encoding.UTF8.GetString(buffer, start, end - start).Split(ChatLine.Tab);
            var row = new Row { At = at, Length = length };
            int offset;
            if (!ChatLine.ReadTime(p[0], out row.Time, out offset)) return;
            row.Offset = (short)offset;
            row.Tell = p[2] == "tell-in" || p[2] == "tell-out";
            lock (Rows)   // the page looks at the lists from another thread while it searches
            {
                row.Id = Rows.Count;
                row.Account = Place(accountOf, p[1], () => Accounts.Add(p[1]), Accounts.Count);
                row.Box = BoxOf(p[2], p[3]);
                Rows.Add(row);
            }
        }

        static ushort Place(Dictionary<string, ushort> known, string key, Action add, int next)
        {
            ushort at;
            if (known.TryGetValue(key, out at)) return at;
            add();
            return known[key] = (ushort)next;
        }

        ushort BoxOf(string kind, string where)
        {
            ushort at;
            string both = kind + ChatLine.Tab + where;
            if (kindBox.TryGetValue(both, out at)) return at;
            ChatKind k = ChatWords.Kind(kind, where);
            return kindBox[both] = Place(boxOf, k.Key, () => Boxes.Add(k), Boxes.Count);
        }

        // ---- the words ----

        // Reads lines while it is open.
        public sealed class Reader : IDisposable
        {
            readonly FileStream file;
            byte[] buffer = new byte[4096];

            public Reader(string path) { file = Open(path); }

            public ChatLine Line(Row row)
            {
                if (buffer.Length < row.Length) buffer = new byte[row.Length * 2];
                file.Position = row.At;
                int got = 0, n;
                while (got < row.Length && (n = file.Read(buffer, got, row.Length - got)) > 0) got += n;
                return ChatLine.Read(Encoding.UTF8.GetString(buffer, 0, got).TrimEnd('\r', '\n')) ?? new ChatLine { Time = row.Time, Offset = row.Offset };
            }

            public void Dispose() { file.Dispose(); }
        }

        public Reader Read() { return new Reader(path); }
    }
}
