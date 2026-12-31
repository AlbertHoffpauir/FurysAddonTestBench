// The folders everything lives in, the choices, and the log.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using FurysAddonChecker;

namespace FurysTools
{
    // Where the tools write. The self test sends all of it to its own folder.
    sealed class Places
    {
        public string Exports;

        public static Places Default() { return new Places { Exports = ExportsFolder }; }

        // The full path of a file a tool makes.
        public string Export(string name)
        {
            Directory.CreateDirectory(Exports);
            return Path.Combine(Exports, name);
        }

        // Documents\Elder Scrolls Online, also when Documents sits in OneDrive.
        // The tests put their own folder in the FURYS_TOOLS_ESO variable.
        public static string Eso
        {
            get
            {
                string own = Environment.GetEnvironmentVariable("FURYS_TOOLS_ESO");
                if (!string.IsNullOrEmpty(own)) return own;
                string addOns = Helper.FindAddOns();
                if (addOns != "") return Path.GetDirectoryName(Path.GetDirectoryName(addOns));
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "Elder Scrolls Online");
            }
        }

        // The shared folder: everything the tools keep for you, in the same place for everyone. It stays when the
        // program is removed and can be copied to another PC. Every program built from this source uses this name.
        public const string FolderName = "Fury's Tools";
        public static string Shared { get { return Path.Combine(Eso, FolderName); } }
        public static string Settings { get { return Path.Combine(Shared, "Settings"); } }
        public static string ExportsFolder { get { return Path.Combine(Shared, "Exports"); } }
        public static string Backups { get { return Path.Combine(Shared, "Backups"); } }
        public static string ChatAndEvents { get { return Path.Combine(Shared, "Chat and events"); } }

        public static void MakeFolders()
        {
            foreach (string folder in new[] { Settings, ExportsFolder, Backups, ChatAndEvents }) Directory.CreateDirectory(folder);
        }

        // The program itself: where Windows keeps a user's own programs, %LOCALAPPDATA%\Programs. No administrator is
        // needed there. The tests put their own folder in the FURYS_TOOLS_PROGRAM variable.
        public static string ProgramFolder
        {
            get
            {
                string own = Environment.GetEnvironmentVariable("FURYS_TOOLS_PROGRAM");
                if (!string.IsNullOrEmpty(own)) return own;
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", Program.Title);
            }
        }

        public static string InstalledProgram { get { return Path.Combine(ProgramFolder, Program.FileName); } }

        // Until 2026.12.31 the program sat in Documents, in a folder under its own name, with its files beside it.
        public static string OldFolder { get { return Path.Combine(Eso, Program.Title); } }
        public static string OldProgram { get { return Path.Combine(OldFolder, Program.FileName); } }

        public static bool Same(string file, string other)
        {
            return string.Equals(Path.GetFullPath(file), Path.GetFullPath(other), StringComparison.OrdinalIgnoreCase);
        }

        // The program's own working files, which go when it is removed: what runs by itself, and when it last looked
        // for an update. (The Calendar Helper and the no-game test have folders of their own beside it.)
        public static string Own { get { return Path.Combine(Calendar.DataRoot, Program.Title); } }

        static readonly string[] Servers = { "live", "liveeu" };

        // An addon's saved data in the NA and the EU game folder.
        public static List<string> SavedData(string addon)
        {
            return Servers.Select(s => Path.Combine(Eso, s, "SavedVariables", addon + ".lua")).ToList();
        }

        public static bool HasAddon(string addon)
        {
            return Servers.Concat(new[] { "pts" }).Any(s => Directory.Exists(Path.Combine(Eso, s, "AddOns", addon)));
        }

        // The game folder that has the addon.
        public static string GameFolder(string addon)
        {
            return Servers.Select(s => Path.Combine(Eso, s)).FirstOrDefault(f => Directory.Exists(Path.Combine(f, "AddOns", addon))) ?? Path.Combine(Eso, "live");
        }

        // Opens a file, folder or web page the way Windows does when you double-click it.
        public static void Open(string target)
        {
            using (Process.Start(new ProcessStartInfo(target) { UseShellExecute = true })) { }
        }
    }

    // What the player turned on. Nothing is on until they click.
    sealed class Choices
    {
        public readonly HashSet<string> On = new HashSet<string>();
        public bool SetUpAsked, StartMenuDone, UpdateByItself;

        public const string FileName = "choices.json";

        static string FilePath { get { return Path.Combine(Places.Settings, FileName); } }

        // Missing or broken = nothing turned on.
        public static Choices Read()
        {
            var c = new Choices();
            try
            {
                if (!File.Exists(FilePath)) return c;
                var d = Json.Parse(File.ReadAllText(FilePath, Encoding.UTF8)) as Dictionary<string, object>;
                if (d == null) return c;
                foreach (string id in Json.List(d, "on").OfType<string>()) c.On.Add(id);
                c.SetUpAsked = Flag(d, "setUpAsked");
                c.StartMenuDone = Flag(d, "startMenuDone");
                c.UpdateByItself = Flag(d, "updateByItself");
            }
            catch (Exception) { return new Choices(); }
            return c;
        }

        static bool Flag(Dictionary<string, object> d, string key)
        {
            object value;
            return d.TryGetValue(key, out value) && value is bool && (bool)value;
        }

        static string Line(string key, bool value) { return ",\r\n  " + Json.Quote(key) + ": " + (value ? "true" : "false"); }

        public void Save()
        {
            string on = string.Join(", ", On.OrderBy(id => id, StringComparer.Ordinal).Select(Json.Quote));
            Helper.WriteFile(FilePath, "{\r\n  \"on\": [" + on + "]" + Line("setUpAsked", SetUpAsked) + Line("startMenuDone", StartMenuDone) +
                Line("updateByItself", UpdateByItself) + "\r\n}\r\n");
        }
    }

    // log.txt in the shared folder, beside its four folders: what ran and what went wrong. It keeps its newest 500 lines once it passes 200 KB.
    static class ToolLog
    {
        public const string Own = "log.txt";
        const int MaxBytes = 204800, KeepLines = 500;

        static string FilePath { get { return Path.Combine(Places.Shared, Own); } }

        public static void Add(string text) { AddTo(Own, text); }

        // Adds a line to a log in the shared folder.
        public static void AddTo(string name, string text)
        {
            string file = Path.Combine(Places.Shared, name);
            try
            {
                Directory.CreateDirectory(Places.Shared);
                if (File.Exists(file) && new FileInfo(file).Length > MaxBytes)
                {
                    string[] old = File.ReadAllLines(file);
                    File.WriteAllLines(file, old.Skip(Math.Max(0, old.Length - KeepLines)));
                }
                File.AppendAllText(file, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss  ") + text + "\r\n", Helper.Utf8);
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        public static IEnumerable<string> Newest(int lines)
        {
            try
            {
                if (!File.Exists(FilePath)) return new string[0];
                string[] all = File.ReadAllLines(FilePath);
                return all.Skip(Math.Max(0, all.Length - lines));
            }
            catch (IOException) { return new[] { "(log.txt is in use)" }; }
        }
    }
}
