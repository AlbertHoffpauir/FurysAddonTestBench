// Account Sync's folders, remembered choices, backups, and the writing. The same folders, file names and choices file
// as the script version, so backups made with either one can be put back with the other.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    // A megaserver with saved files on this PC. Each has its own accounts, backups and choices.
    sealed class GameServer
    {
        public readonly string Name, SavedVariables, Backups, ChoicesFile;

        GameServer(string name, string folder, string tag)
        {
            Name = name;
            SavedVariables = Path.Combine(Places.Eso, folder, "SavedVariables");
            Backups = Path.Combine(Places.Eso, "Fury's Account Sync Backups" + tag);
            ChoicesFile = Path.Combine(Places.Eso, "Fury's Account Sync choices" + tag + ".json");
        }

        // The ones that are there, the one played last first.
        public static List<GameServer> Find()
        {
            var all = new[] { new GameServer("NA", "live", ""), new GameServer("EU", "liveeu", " EU") };
            return all.Where(s => Directory.Exists(s.SavedVariables)).OrderByDescending(s => s.LastPlayed).ToList();
        }

        DateTime LastPlayed
        {
            get { return Directory.GetFiles(SavedVariables, "*.lua").Select(File.GetLastWriteTimeUtc).DefaultIfEmpty(DateTime.MinValue).Max(); }
        }
    }

    // What was picked last time. Null when there is none yet or it can't be read.
    sealed class SyncChoices
    {
        public string Main, LayoutFrom;
        public bool Layout;
        public List<string> Others = new List<string>(), Unticked = new List<string>(), TickedUnknown = new List<string>();

        public static SyncChoices Read(string file)
        {
            try
            {
                if (!File.Exists(file)) return null;
                var d = Json.Parse(File.ReadAllText(file, Encoding.UTF8)) as Dictionary<string, object>;
                if (d == null) return null;
                object layout;
                return new SyncChoices
                {
                    Main = Json.Text(d, "main", null), LayoutFrom = Json.Text(d, "baseFrom", null),
                    Layout = d.TryGetValue("baseGame", out layout) && layout is bool && (bool)layout,
                    Others = List(d, "alts"), Unticked = List(d, "unticked"), TickedUnknown = List(d, "tickedUnknown")
                };
            }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is FormatException) { return null; }
        }

        static List<string> List(Dictionary<string, object> d, string key) { return Json.List(d, key).OfType<string>().ToList(); }

        public void Save(string file)
        {
            var lines = new[]
            {
                Line("main", Text(Main)), Line("alts", Text(Others)), Line("unticked", Text(Unticked)),
                Line("tickedUnknown", Text(TickedUnknown)), Line("baseGame", Layout ? "true" : "false"), Line("baseFrom", Text(LayoutFrom))
            };
            // The mark at the start (BOM) lets the script version read names with accents right.
            File.WriteAllText(file, "{\r\n" + string.Join(",\r\n", lines) + "\r\n}\r\n", new UTF8Encoding(true));
        }

        static string Line(string key, string value) { return "  " + Json.Quote(key) + ": " + value; }
        static string Text(string value) { return value == null ? "null" : Json.Quote(value); }
        static string Text(IEnumerable<string> values) { return "[" + string.Join(", ", values.Select(Json.Quote)) + "]"; }
    }

    // A reason for the player, not a fault in the program.
    sealed class SyncProblem : Exception
    {
        public SyncProblem(string text) : base(text) { }
    }

    static class SyncBackup
    {
        const string Pattern = "SavedVariables *.zip";
        const int KeepNewest = 10;

        public static bool Any(GameServer server) { return Directory.Exists(server.Backups) && Directory.GetFiles(server.Backups, Pattern).Length > 0; }

        // Zips the whole SavedVariables folder and returns the zip's path.
        public static string Make(GameServer server, string label = "")
        {
            Directory.CreateDirectory(server.Backups);
            string zip = Path.Combine(server.Backups, "SavedVariables " + DateTime.Now.ToString("yyyy-MM-dd HHmmss") + label + ".zip");
            string part = zip + ".part";   // never listed as a backup while it is half done
            try
            {
                ZipFile.CreateFromDirectory(server.SavedVariables, part, CompressionLevel.Optimal, false);
                File.Move(part, zip);
            }
            finally { File.Delete(part); }
            return zip;
        }

        // Keeps the newest ten and, always, the oldest: the only copy from before this tool changed anything.
        public static void Prune(GameServer server)
        {
            var old = new DirectoryInfo(server.Backups).GetFiles(Pattern).OrderByDescending(f => f.LastWriteTimeUtc).Skip(KeepNewest).ToList();
            foreach (FileInfo f in old.Take(old.Count - 1)) f.Delete();
        }

        // Puts files back from a backup: all of them, or only one. Returns how many it put back.
        public static int Restore(GameServer server, string zip, string only = null)
        {
            int count = 0;
            string root = Path.GetFullPath(server.SavedVariables) + Path.DirectorySeparatorChar;
            using (ZipArchive archive = ZipFile.OpenRead(zip))
            {
                foreach (ZipArchiveEntry entry in archive.Entries.Where(e => e.Name != "" && (only == null || SyncFolder.Same(e.FullName, only))))
                {
                    string target = Path.GetFullPath(Path.Combine(root, entry.FullName));
                    if (!target.StartsWith(root, StringComparison.OrdinalIgnoreCase)) throw new SyncProblem("That zip isn't a backup made by Account Sync.");
                    Directory.CreateDirectory(Path.GetDirectoryName(target));
                    entry.ExtractToFile(target, true);
                    count++;
                }
            }
            return count;
        }
    }

    static class SyncWork
    {
        public static bool GameRunning
        {
            get
            {
                Process[] found = Process.GetProcessesByName("eso64").Concat(Process.GetProcessesByName("eso")).ToArray();
                foreach (Process p in found) p.Dispose();
                return found.Length > 0;
            }
        }

        // Writes the planned changes, with a backup first. Any failure puts every file back.
        public static string Apply(GameServer server, List<FileChange> plan, Action<string> say)
        {
            foreach (FileChange c in plan)
            {
                if (SavedFile.ReadText(c.Path) != c.OldText) throw new SyncProblem(c.Name + " changed since the preview. Press Preview again.");
            }
            string backup = SyncBackup.Make(server);
            say("Backed up the SavedVariables folder to " + backup);
            try
            {
                foreach (FileChange c in plan)
                {
                    WriteChecked(c);
                    say("Wrote " + c.Name);
                }
            }
            catch (Exception e)
            {
                say("Problem: " + e.Message + " Putting every file back from the backup.");
                SyncBackup.Restore(server, backup);
                throw new SyncProblem("Nothing was changed: " + e.Message + " Everything was put back from the backup.");
            }
            SyncBackup.Prune(server);
            return backup;
        }

        // The new text goes into a file of its own next to the old one, which it then replaces in one step.
        static void WriteChecked(FileChange c)
        {
            if (SavedFile.Parse(c.NewText).Write() != c.NewText) throw new IOException(c.Name + " didn't check out before writing.");
            string fresh = c.Path + "." + Guid.NewGuid().ToString("N") + ".fas-new";
            try
            {
                File.WriteAllBytes(fresh, SavedFile.Bytes.GetBytes(c.NewText));
                File.Replace(fresh, c.Path, null);
            }
            finally { File.Delete(fresh); }
            if (SavedFile.ReadText(c.Path) != c.NewText) throw new IOException(c.Name + " didn't read back the same after writing.");
        }
    }
}
