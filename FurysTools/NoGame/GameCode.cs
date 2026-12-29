// The no-game test's folder on this PC, and the game's own interface code in it.
//
// That code is ZeniMax's. It is never part of this program: the player's PC gets it from its public home on GitHub
// after a yes, about 9 MB once. Only its Lua files, window files and lists are kept. They are text that the test's own
// Lua reads; Windows runs none of it.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace FurysTools
{
    // One file as the engine loads it: the name the game shows, and where it is.
    sealed class GameFile
    {
        public string Shown, Path;

        public bool Is(string ending) { return Path.EndsWith(ending, StringComparison.OrdinalIgnoreCase); }
    }

    static class NoGame
    {
        public const string Home = "https://github.com/esoui/esoui";
        const string Download = Home + "/archive/refs/heads/live.zip", Top = "esoui-live/", Documentation = "ESOUIDocumentation.txt";
        const int Timeout = 60000;
        const long MaxDownload = 100L << 20, MaxUnpacked = 400L << 20;
        static readonly string[] Kept = { ".lua", ".xml", ".txt", ".addon" };

        // Not the shared folder: Documents is often in OneDrive, and these are thousands of small files.
        public static string Folder { get { return Path.Combine(Calendar.DataRoot, Program.Title + " no-game test"); } }
        public static string Code { get { return Path.Combine(Folder, "game-code"); } }
        public static string Bench { get { return Path.Combine(Folder, "bench"); } }
        public static string Work { get { return Path.Combine(Folder, "run"); } }
        static string CommitFile { get { return Path.Combine(Code, "commit.txt"); } }   // written last

        public static bool HasCode { get { return File.Exists(CommitFile); } }
        public static string Commit { get { return File.ReadAllText(CommitFile).Trim(); } }
        public static DateTime CodeDate { get { return File.GetLastWriteTime(CommitFile); } }

        public static string Read(string path)
        {
            return File.ReadAllText(path, Encoding.UTF8).Replace("\r\n", "\n").Replace('\r', '\n');
        }

        public static string FromProgram(string name)
        {
            using (var r = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream(name), Encoding.UTF8)) return r.ReadToEnd();
        }

        // ---- the test's own files ----

        // Writes the bench out of this program where it is missing or from another version. Returns the Lua to run it with.
        public static string Unpack()
        {
            Assembly program = Assembly.GetExecutingAssembly();
            foreach (string name in program.GetManifestResourceNames().Where(n => n.StartsWith("bench/", StringComparison.Ordinal)))
            {
                var data = new MemoryStream();
                using (Stream s = program.GetManifestResourceStream(name)) s.CopyTo(data);
                byte[] want = data.ToArray();
                string file = Path.Combine(Folder, name.Replace('/', Path.DirectorySeparatorChar));
                if (File.Exists(file) && File.ReadAllBytes(file).SequenceEqual(want)) continue;
                Directory.CreateDirectory(Path.GetDirectoryName(file));
                File.WriteAllBytes(file, want);
            }
            string own = Environment.GetEnvironmentVariable("FURYS_TOOLS_LUA");   // the tests' own, on other systems
            if (!string.IsNullOrEmpty(own)) return own;
#if STORE
            return Path.Combine(Path.GetDirectoryName(program.Location), "lua.exe");   // part of the package
#else
            return Path.Combine(Bench, "lua.exe");
#endif
        }

        // ---- the game's code ----

        public static void GetCode(Action<string> say, CancellationToken stop)
        {
            Directory.CreateDirectory(Folder);
            string zip = Path.Combine(Folder, "game-code.zip");
            try
            {
                Fetch(zip, say, stop);
                say("Unpacking the game's interface code.");
                if (Directory.Exists(Code)) Directory.Delete(Code, true);
                Unzip(zip, stop);
            }
            catch (InvalidDataException e) { throw new ToolProblem("The download from github.com was not a whole zip file. Try again.\n\n" + e.Message); }
            finally { File.Delete(zip); }
        }

        static void Fetch(string zip, Action<string> say, CancellationToken stop)
        {
            var request = (HttpWebRequest)WebRequest.Create(Download);
            request.Timeout = request.ReadWriteTimeout = Timeout;
            request.UserAgent = "FurysTools";
            try
            {
                using (stop.Register(request.Abort))
                using (WebResponse answer = request.GetResponse())
                using (Stream from = answer.GetResponseStream())
                using (FileStream to = File.Create(zip))
                {
                    if (answer.ResponseUri.Scheme != Uri.UriSchemeHttps) throw new ToolProblem("github.com sent the download to an address that isn't secure, so it was stopped.");
                    var part = new byte[65536];
                    long shown = 0;
                    int n;
                    while ((n = from.Read(part, 0, part.Length)) > 0)
                    {
                        stop.ThrowIfCancellationRequested();
                        to.Write(part, 0, n);
                        if (to.Length > MaxDownload) throw new ToolProblem("The download from github.com is far bigger than it should be, so it was stopped.");
                        if (to.Length - shown < 1 << 20) continue;
                        shown = to.Length;
                        say("Getting the game's interface code: " + (shown >> 20) + " MB.");
                    }
                }
            }
            catch (Exception e) when (e is WebException || e is IOException)
            {
                stop.ThrowIfCancellationRequested();
                throw new ToolProblem("The game's interface code couldn't be downloaded from github.com. Check the connection and try again.\n\n" + e.Message);
            }
        }

        static void Unzip(string zip, CancellationToken stop)
        {
            string root = Path.GetFullPath(Code) + Path.DirectorySeparatorChar;
            long left = MaxUnpacked;
            using (ZipArchive z = ZipFile.OpenRead(zip))
            {
                foreach (ZipArchiveEntry entry in z.Entries)
                {
                    stop.ThrowIfCancellationRequested();
                    if (!entry.FullName.StartsWith(Top, StringComparison.Ordinal)) continue;
                    string name = entry.FullName.Substring(Top.Length);
                    if (name != Documentation && !(name.StartsWith("esoui/", StringComparison.Ordinal) && Kept.Contains(Path.GetExtension(name)))) continue;
                    string to = Path.GetFullPath(Path.Combine(root, name));
                    left -= entry.Length;
                    if (!to.StartsWith(root, StringComparison.Ordinal) || left < 0) throw new InvalidDataException(name);
                    Directory.CreateDirectory(Path.GetDirectoryName(to));
                    entry.ExtractToFile(to, true);
                }
            }
            if (!File.Exists(Path.Combine(Code, Documentation))) throw new InvalidDataException(Documentation + " is missing.");
            File.WriteAllText(CommitFile, CommitOf(zip));
        }

        // GitHub writes the commit's number as the zip's comment, at its very end.
        static string CommitOf(string zip)
        {
            var end = new byte[40];
            using (FileStream f = File.OpenRead(zip))
            {
                if (f.Length < end.Length) return "unknown";
                f.Seek(-end.Length, SeekOrigin.End);
                f.Read(end, 0, end.Length);
            }
            string commit = Encoding.ASCII.GetString(end);
            return Regex.IsMatch(commit, "^[0-9a-f]{40}$") ? commit.Substring(0, 7) : "unknown";
        }

        public static void DeleteData()
        {
            if (Directory.Exists(Folder)) Directory.Delete(Folder, true);
        }
    }
}
