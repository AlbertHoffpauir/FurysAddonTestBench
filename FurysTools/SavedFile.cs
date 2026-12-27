// Reads and writes the game's saved files (SavedVariables). A file is only used when writing it back unchanged gives
// exactly the same bytes, so nothing the game or an addon wrote is lost on the way.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace FurysTools
{
    // One value: a table (keys in order) or a plain value kept exactly as written.
    sealed class Node
    {
        public string Raw;            // plain values
        public List<string> Keys;     // tables: the key as written, "\"@Name\"" or "12"
        public List<Node> Values;

        public bool IsTable { get { return Keys != null; } }

        public static Node NewTable() { return new Node { Keys = new List<string>(), Values = new List<Node>() }; }

        public Node Get(string key)
        {
            int i = IsTable ? Keys.IndexOf(key) : -1;
            return i < 0 ? null : Values[i];
        }

        // The table under a key, or null when it isn't there or isn't a table.
        public Node Table(string key)
        {
            Node n = Get(key);
            return n != null && n.IsTable ? n : null;
        }

        public void Set(string key, Node value)
        {
            int i = Keys.IndexOf(key);
            if (i >= 0)
            {
                Values[i] = value;
                return;
            }
            Keys.Add(key);
            Values.Add(value);
        }

        public void Remove(string key)
        {
            int i = Keys.IndexOf(key);
            if (i < 0) return;
            Keys.RemoveAt(i);
            Values.RemoveAt(i);
        }

        public Node Clone()
        {
            if (!IsTable) return new Node { Raw = Raw };
            return new Node { Keys = new List<string>(Keys), Values = Values.Select(v => v.Clone()).ToList() };
        }

        // The same content in the same order.
        public static bool Same(Node a, Node b)
        {
            if (a == null || b == null) return a == b;
            if (a.IsTable != b.IsTable) return false;
            if (!a.IsTable) return a.Raw == b.Raw;
            return a.Keys.SequenceEqual(b.Keys) && a.Values.Zip(b.Values, Same).All(same => same);
        }
    }

    // A whole file: one or more "Name =" parts.
    sealed class SavedFile
    {
        // One byte is one character, so text in any language survives untouched.
        public static readonly Encoding Bytes = Encoding.GetEncoding(28591);

        // A name from a saved file with its accents, for the screen.
        public static string Shown(string name) { return Encoding.UTF8.GetString(Bytes.GetBytes(name)); }

        public string Path, Name, Text = "";
        public string Error;                                  // set when the file is left alone
        public readonly List<string> Names = new List<string>();
        public readonly List<Node> Roots = new List<Node>();

        string newline = "\n";
        bool compact;                                         // newer game versions write no spaces or line breaks at all
        string between = "", tail = "";                       // compact files: what stands between and after the parts

        public bool Ok { get { return Error == null; } }

        public Node Root(string name)
        {
            int i = Names.IndexOf(name);
            return i < 0 ? null : Roots[i];
        }

        public static string ReadText(string path) { return Bytes.GetString(File.ReadAllBytes(path)); }

        // All files at once, one per processor core, in the order of the paths.
        public static SavedFile[] ReadAll(string[] paths)
        {
            var all = new SavedFile[paths.Length];
            Parallel.For(0, paths.Length, i => all[i] = Read(paths[i]));
            return all;
        }

        static SavedFile Read(string path)
        {
            string text = "";
            SavedFile f;
            try
            {
                text = ReadText(path);
                f = Parse(text);
                if (f.Write() != text) f.Error = "its layout is unusual, so it is left alone";
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is FormatException)
            {
                f = new SavedFile { Error = "it can't be read (" + e.Message + ")" };
            }
            f.Path = path;
            f.Name = System.IO.Path.GetFileName(path);
            f.Text = text;
            return f;
        }

        public static SavedFile Parse(string text)
        {
            var r = new Reader(text);
            var f = new SavedFile();
            if (text.Contains("\r\n")) f.newline = "\r\n";
            int end = -1;
            while (!r.AtEnd())
            {
                if (f.Names.Count == 1) f.between = text.Substring(end, r.At - end);
                string name = r.Word();
                if (f.Names.Count == 0) f.compact = string.CompareOrdinal(text, r.At, "={", 0, 2) == 0;
                r.Expect('=');
                f.Names.Add(name);
                f.Roots.Add(r.Value());
                end = r.At;
            }
            if (end >= 0) f.tail = text.Substring(end);
            return f;
        }

        // The file's text in the layout it was read in.
        public string Write()
        {
            var sb = new StringBuilder(Text.Length);
            for (int i = 0; i < Names.Count; i++)
            {
                if (compact)
                {
                    sb.Append(i > 0 ? between : "").Append(Names[i]).Append('=');
                    WriteCompact(sb, Roots[i]);
                }
                else
                {
                    sb.Append(Names[i]).Append(" =");
                    WriteSpaced(sb, Roots[i], 0);
                    sb.Append(newline);
                }
            }
            return compact ? sb.Append(tail).ToString() : sb.ToString();
        }

        void WriteSpaced(StringBuilder sb, Node n, int indent)
        {
            if (!n.IsTable)
            {
                sb.Append(n.Raw);
                return;
            }
            sb.Append(newline).Append(' ', indent).Append('{');
            for (int i = 0; i < n.Keys.Count; i++)
            {
                sb.Append(newline).Append(' ', indent + 4).Append('[').Append(n.Keys[i]).Append("] = ");
                WriteSpaced(sb, n.Values[i], indent + 4);
                sb.Append(',');
            }
            sb.Append(newline).Append(' ', indent).Append('}');
        }

        static void WriteCompact(StringBuilder sb, Node n)
        {
            if (!n.IsTable)
            {
                sb.Append(n.Raw);
                return;
            }
            sb.Append('{');
            for (int i = 0; i < n.Keys.Count; i++)
            {
                sb.Append('[').Append(n.Keys[i]).Append("]=");
                WriteCompact(sb, n.Values[i]);
                sb.Append(',');
            }
            sb.Append('}');
        }

        sealed class Reader
        {
            const string Blank = " \t\r\n", EndsValue = ",}] \t\r\n";

            readonly string text;
            public int At;

            public Reader(string text) { this.text = text; }

            public bool AtEnd()
            {
                while (At < text.Length && Blank.IndexOf(text[At]) >= 0) At++;
                return At >= text.Length;
            }

            char Next()
            {
                if (AtEnd()) throw Fail("unexpected end of file");
                return text[At];
            }

            public void Expect(char c)
            {
                if (Next() != c) throw Fail("expected '" + c + "'");
                At++;
            }

            FormatException Fail(string what)
            {
                return new FormatException(what + " on line " + (1 + text.Take(At).Count(c => c == '\n')));
            }

            string Take(int start, string wanted)
            {
                if (At == start) throw Fail("expected " + wanted);
                return text.Substring(start, At - start);
            }

            public string Word()
            {
                int start = At;
                while (At < text.Length && (char.IsLetterOrDigit(text[At]) || text[At] == '_')) At++;
                return Take(start, "a name");
            }

            // A quoted text or a plain value, as written.
            string Plain()
            {
                bool quoted = Next() == '"';
                int start = At;
                if (!quoted)
                {
                    while (At < text.Length && EndsValue.IndexOf(text[At]) < 0) At++;
                    return Take(start, "a value");
                }
                At++;
                while (At < text.Length && text[At] != '"') At += text[At] == '\\' ? 2 : 1;
                if (At >= text.Length) throw Fail("unterminated string");
                At++;
                return Take(start, "a string");
            }

            public Node Value()
            {
                if (Next() != '{') return new Node { Raw = Plain() };
                At++;
                Node t = Node.NewTable();
                while (Next() != '}')
                {
                    Expect('[');
                    t.Keys.Add(Plain());
                    Expect(']');
                    Expect('=');
                    t.Values.Add(Value());
                    if (Next() == ',') At++;
                }
                At++;
                return t;
            }
        }
    }
}
